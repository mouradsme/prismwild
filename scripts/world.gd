extends Node3D
## Main scene: owns the island, camera, player, enemies and pickups.

const CHESTS := [Vector2(-34, 41), Vector2(58, 69), Vector2(90, -36), Vector2(2, -42), Vector2(-20, -66), Vector2(-60, -24), Vector2(72, 76)]
const RESPAWN := 180.0

var data: WorldData
var player: Player
var hud: Hud
var cam: Camera3D
var light: DirectionalLight3D
var sky: MeshInstance3D
var enemies := []
var active_enemies := []
var reactions := {}

var cam_yaw := PI
var cam_pitch := -.22
var cam_dist := 5.4
var playing := false
var autopilot := false

var camps := []     # {pos, list, cleared, timer}
var shards := []    # {pos, node, taken}
var chests := []    # {pos, node, lid, opened, camp}
var waypoints := [] # {pos, core, on}
var last_wp := 0
var near := {}      # interactable in reach: {type, k}

var _scan := 0.0
var _t := 0.0
var _pivot := Vector3.ZERO
var _cur_dist := 5.4
var _down_t := 0.0
var _save_t := 0.0
var _cover := []
var _terrain := []
var _props := []
var _flames := []

func _ready() -> void:
	data = load("res://assets/world/data.res")
	add_child(load("res://assets/world/world.scn").instantiate())
	sky = MeshInstance3D.new(); sky.mesh = load("res://assets/models/sky.res"); sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.custom_aabb = AABB(Vector3.ONE * -2, Vector3.ONE * 4)
	add_child(sky)
	light = DirectionalLight3D.new(); light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; light.directional_shadow_max_distance = 45
	light.shadow_bias = .06; light.shadow_normal_bias = 1.2; add_child(light)
	add_child(Fx.new())
	player = Player.new(); add_child(player); player.setup(self)
	player.downed.connect(_on_downed)
	cam = Camera3D.new(); cam.fov = 62; cam.near = .12; add_child(cam); cam.make_current()
	_cover = get_tree().get_nodes_in_group("cover")
	var isle := get_node("World")
	for n in isle.get_node("Terrain").get_children(): if n is MeshInstance3D: _terrain.append(n)
	for n in isle.get_node("Scatter").get_children() + isle.get_node("Landmarks").get_children():
		if not n in _cover: n.set_meta("range", n.visibility_range_end); _props.append(n)
	_spawn_camps(); _spawn_pickups()
	Game.settings_changed.connect(_apply_quality)
	_apply_quality()
	player.teleport(ground(Layout.SPAWN, .1))
	var ui := CanvasLayer.new(); add_child(ui)
	Avatar.apply(Game.avatar)
	hud = Hud.new(); hud.world = self; ui.add_child(hud)
	_warm_up()
	get_tree().set_auto_accept_quit(false)

func height(x: float, z: float) -> float: return data.at(x, z)
func ground(p: Vector2, dy := 0.0) -> Vector3: return Vector3(p.x, height(p.x, p.y) + dy, p.y)

func in_lava(p: Vector3) -> bool:
	var v := Vector2(p.x, p.z)
	if v.distance_to(Layout.VOLCANO) < 9.0: return p.y < 18.9
	return Layout.seg_dist(v, Layout.LAVA) < 1.0 and p.y < height(p.x, p.z) + .5 and p.y > .3

func _apply_quality() -> void:
	var p := Game.preset()
	light.visible = p.lit; light.shadow_enabled = p.lit
	cam.far = p.far
	for c in _cover:
		c.multimesh.visible_instance_count = int(c.multimesh.instance_count * p.cover)
		c.visibility_range_end = p.cover_range
	for t in _terrain:
		if String(t.name).ends_with("L0"): t.visibility_range_end = p.lod
		else: t.visibility_range_begin = p.lod
	for m in _props: m.visibility_range_end = minf(m.get_meta("range"), p.prop_range)

## Draws one tiny copy of everything that first appears in combat, so its shader compiles
## behind the title screen and not in the first fight.
func _warm_up() -> void:
	var box := Node3D.new(); cam.add_child(box); box.position = Vector3(0, 0, -1); box.scale = Vector3.ONE * .002
	var mats := ["fx_flame", "orb_flame", "flash", "blob", "updraft"]
	for m in mats:
		var mi := MeshInstance3D.new(); mi.mesh = load("res://assets/models/fx_ring.res"); mi.material_override = load("res://assets/materials/%s.tres" % m); box.add_child(mi)
	for id in ["mc_body_a", "mc_hair_0", "husk", "puffling", "wisp", "glider", "shard", "fx_arc", "fx_bolt", "fx_burst", "fx_disc", "fx_column", "orb"]:
		var mi := MeshInstance3D.new(); mi.mesh = load("res://assets/models/%s.res" % id); box.add_child(mi)
	var pu := Puppet.new(); box.add_child(pu); pu.setup("vesk")
	var hu := MeshInstance3D.new(); hu.mesh = load("res://assets/models/husk.res"); hu.material_override = load("res://assets/materials/flash.tres")
	var sk := Rig.build(Rig.HUSK); box.add_child(sk); hu.skin = Rig.skin(Rig.HUSK); sk.add_child(hu); hu.skeleton = NodePath("..")
	var l := Label3D.new(); l.text = "0123456789!-+SteamburstOverblastChainshockLevel"; l.no_depth_test = true; l.fixed_size = true; l.outline_size = 14; l.font_size = 64; box.add_child(l)
	for i in 6: await get_tree().process_frame
	if is_instance_valid(box): box.queue_free()

# ------------------------------------------------------------ setup

func _spawn_camps() -> void:
	for k in Layout.CAMPS.size():
		var c: Array = Layout.CAMPS[k]
		camps.append({pos = c[0], list = [], cleared = false, timer = 0.0})
		_fill_camp(k)

func _fill_camp(k: int) -> void:
	var c: Array = Layout.CAMPS[k]
	for i in (c[1] as String).length():
		var a := TAU * i / (c[1] as String).length() + .6
		var e := Enemy.new(); add_child(e)
		e.setup(self, c[1][i], ground(c[0] + Vector2(sin(a), cos(a)) * 3.6, .1))
		e.set_meta("camp", k)
		camps[k].list.append(e); enemies.append(e)

func _mesh(name: String, pos: Vector3, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = load("res://assets/models/%s.res" % name); m.position = pos; parent.add_child(m)
	return m

func _spawn_pickups() -> void:
	for s in Layout.SHARDS:
		var n := _mesh("shard", ground(Vector2(s.x, s.z), s.y)); n.visibility_range_end = 90; n.scale = Vector3.ONE * 1.5
		n.position.y = maxf(n.position.y, s.y)
		shards.append({pos = n.position, node = n, taken = false})
	for k in CHESTS.size():
		var n := Node3D.new(); n.position = ground(CHESTS[k]); n.rotation.y = k * 1.3; add_child(n)
		_mesh("chest_base", Vector3.ZERO, n)
		var lid := _mesh("chest_lid", Vector3(0, .48, -.32), n)
		chests.append({pos = n.position, node = n, lid = lid, opened = false, camp = k if k < Layout.CAMPS.size() else -1})
	for p in Layout.WAYPOINTS:
		var n := _mesh("waypoint", ground(p))
		var core := _mesh("waypoint_core", ground(p, 2.45))
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = .4; cy.height = 3; cs.shape = cy; sb.add_child(cs); sb.position = n.position; add_child(sb)
		waypoints.append({pos = n.position, core = core, on = false})
	waypoints[0].on = true
	for p in Layout.UPDRAFTS:
		var m := _mesh("fx_column", ground(p)); m.position.y = maxf(m.position.y, 0); m.scale = Vector3(2.3, 24, 2.3); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 120; m.material_override = load("res://assets/materials/updraft.tres")
		_flames.append(m)

# ------------------------------------------------------------ game flow

func start(fresh: bool) -> void:
	if not fresh: _load_game()
	Avatar.apply(Game.avatar)
	player.refresh_avatar()
	if hud: hud.refresh_portrait()
	playing = true
	cam_yaw = wrapf(player.yaw + PI, -PI, PI)
	_pivot = player.global_position + Vector3(0, 1.4, 0)
	player.party_changed.emit()

func notice(s: String) -> void:
	if hud: hud.notice(s)

func alert(e: Enemy) -> void:
	for o in camps[e.get_meta("camp")].list:
		if o != e and o.alive() and o.state == Enemy.IDLE: o._set_state(Enemy.CHASE)

func enemy_down(e: Enemy) -> void:
	player.gain_xp(e.d.xp); player.gain_energy(10)
	var c: Dictionary = camps[e.get_meta("camp")]
	for o in c.list: if o.alive(): return
	c.timer = RESPAWN
	if not c.cleared:
		c.cleared = true
		notice("Camp cleared. The chest is unsealed.")
		Sfx.play("level", -4)
		save()

func _on_downed() -> void:
	_down_t = 2.2
	notice("The party has fallen")

func _physics_process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0:
		_scan = .25
		_scan_world()
	player.cam_yaw = cam_yaw
	for e in active_enemies: e.tick(dt)
	if _down_t > 0:
		_down_t -= dt
		if _down_t <= 0: revive()

func revive() -> void:
	player.heal_all(); player.stamina = player.stamina_max
	player.teleport(ground(Vector2(waypoints[last_wp].pos.x, waypoints[last_wp].pos.z) + Vector2(0, 2.4), .1))
	for e in enemies:
		if e.alive(): e.position = e.home; e.hp = e.d.hp; e._set_state(Enemy.IDLE)

func _scan_world() -> void:
	var p := player.global_position
	active_enemies.clear()
	for e in enemies.duplicate():
		var close: bool = e.position.distance_squared_to(p) < Enemy.WAKE * Enemy.WAKE
		if e.state == Enemy.DEAD and e._st > .5:
			enemies.erase(e); camps[e.get_meta("camp")].list.erase(e); e.queue_free()
			continue
		e.visible = close
		if close: active_enemies.append(e)
	for k in camps.size():
		var c: Dictionary = camps[k]
		if c.timer > 0:
			c.timer -= .25
			if c.timer <= 0:
				if Vector2(p.x, p.z).distance_to(c.pos) > 60: _fill_camp(k)
				else: c.timer = 10
	near = {}
	for k in waypoints.size():
		if p.distance_to(waypoints[k].pos) < 3.0: near = {type = "waypoint", k = k, label = "Rest" if waypoints[k].on else "Attune"}
	for k in chests.size():
		if not chests[k].opened and p.distance_to(chests[k].pos) < 2.2:
			var sealed: bool = chests[k].camp >= 0 and not camps[chests[k].camp].cleared
			near = {type = "chest", k = k, label = "Sealed" if sealed else "Open", sealed = sealed}

func interact() -> void:
	if near.is_empty() or player.is_down(): return
	match near.type:
		"waypoint":
			var w: Dictionary = waypoints[near.k]
			last_wp = near.k
			if not w.on:
				w.on = true
				notice("Waypoint attuned. Open the map to travel here.")
				player.gain_xp(25)
			else: notice("The party is rested")
			player.heal_all(); player.stamina = player.stamina_max
			Fx.spawn("ring", "rune", w.pos + Vector3(0, .5, 0), .5, 4.0, .9)
			Fx.spawn("column", "rune", w.pos, Vector3(1.2, .5, 1.2), Vector3(1.5, 6, 1.5), 1.2, 0, 0, Vector3.ZERO, 3)
			Sfx.play("waypoint"); save()
		"chest":
			var c: Dictionary = chests[near.k]
			if near.sealed:
				notice("Defeat the camp to unseal this chest"); Sfx.play("ui", -6); return
			c.opened = true
			create_tween().tween_property(c.lid, "rotation:x", -1.9, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Fx.spawn("column", "prism", c.pos, Vector3(.4, .3, .4), Vector3(.9, 3, .9), 1.0, 0, 0, Vector3.ZERO, 4)
			Sfx.play("chest")
			player.gain_xp(60); player.gain_energy(20)
			notice("Chest opened: +60 XP")
			near = {}; save()

func travel(k: int) -> void:
	if not waypoints[k].on: return
	last_wp = k
	player.teleport(ground(Vector2(waypoints[k].pos.x, waypoints[k].pos.z) + Vector2(0, 2.4), .1))
	_pivot = player.global_position + Vector3(0, 1.4, 0)
	Fx.spawn("column", "rune", player.global_position, Vector3(1, .5, 1), Vector3(1.4, 5, 1.4), 1.0, 0, 0, Vector3.ZERO, 3)
	Sfx.play("waypoint")
	_scan = 0

func _process(dt: float) -> void:
	_t += dt
	for s in shards:
		if s.taken: continue
		s.node.rotation.y = _t * 1.6
		s.node.position.y = s.pos.y + sin(_t * 2 + s.pos.x) * .15
		if playing and player.global_position.distance_to(s.pos - Vector3(0, .8, 0)) < 1.7: _take_shard(s)
	for w in waypoints:
		w.core.rotation.y = _t * (1.4 if w.on else .2)
		w.core.position.y = w.pos.y + 2.45 + sin(_t * 1.7) * .1
		w.core.scale = Vector3.ONE * (1.0 if w.on else .6)
	for f in _flames: f.rotation.y = -_t * .8
	player.lift = 0.0
	for p in Layout.UPDRAFTS:
		if Vector2(player.global_position.x, player.global_position.z).distance_to(p) < 2.5 and player.global_position.y < maxf(height(p.x, p.y), 0) + 23: player.lift = 26.0
	_camera(dt)
	sky.position = cam.global_position
	sky.scale = Vector3.ONE * cam.far * .9
	if light.visible: light.look_at_from_position(Vector3.ZERO, -Palette.sun_dir)
	if playing:
		_save_t += dt
		if _save_t > 30: _save_t = 0; save()

func _take_shard(s: Dictionary) -> void:
	s.taken = true; s.node.visible = false
	player.stamina_max = 100 + 5 * shard_count(); player.stamina = player.stamina_max
	Fx.spawn("burst", "prism", s.pos, .4, 2.2, .5); Fx.spawn("ring", "prism", s.pos, .3, 2.4, .6)
	Sfx.play("pickup"); player.gain_xp(20)
	notice("Prism shard %d/%d: maximum stamina up" % [shard_count(), shards.size()])
	save()

func shard_count() -> int: return shards.reduce(func(a, s): return a + int(s.taken), 0)
func camp_count() -> int: return camps.reduce(func(a, c): return a + int(c.cleared), 0)
func chest_count() -> int: return chests.reduce(func(a, c): return a + int(c.opened), 0)

func look(d: Vector2) -> void:
	cam_yaw = wrapf(cam_yaw - d.x * Game.sensitivity, -PI, PI)
	cam_pitch = clampf(cam_pitch - d.y * Game.sensitivity, -1.25, .75)

func _camera(dt: float) -> void:
	if not playing:
		# title: slow orbit over the lake
		var a := _t * .05 + 2.4
		var c := Vector3(8, 9, -14)
		cam.look_at_from_position(c + Vector3(sin(a) * 62, 27, cos(a) * 62), c)
		return
	var want := player.global_position + Vector3(0, 1.45 if player.state != Player.S.SWIM else 1.2, 0)
	if _pivot.distance_to(want) > 12: _pivot = want
	_pivot.x = lerpf(_pivot.x, want.x, 1 - exp(-20 * dt)); _pivot.z = lerpf(_pivot.z, want.z, 1 - exp(-20 * dt))
	_pivot.y = lerpf(_pivot.y, want.y, 1 - exp(-11 * dt))
	# cam_yaw is the direction the camera looks: forward input moves along it
	var b := Basis.from_euler(Vector3(cam_pitch, cam_yaw, 0))
	var back := b * Vector3(0, 0, 1)
	var dist := cam_dist + (1.6 if player.state == Player.S.GLIDE else 0.0)
	var q := PhysicsRayQueryParameters3D.create(_pivot, _pivot + back * (dist + .3), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty(): dist = maxf(.9, _pivot.distance_to(hit.position) - .3)
	_cur_dist = dist if dist < _cur_dist else lerpf(_cur_dist, dist, 1 - exp(-4 * dt))
	var pos := _pivot + back * _cur_dist
	pos.y = maxf(pos.y, maxf(height(pos.x, pos.z), 0) + .3)
	var sh := Fx.me.shake
	pos += Vector3(sin(_t * 61), sin(_t * 53), sin(_t * 47)) * sh * .16
	cam.global_transform = Transform3D(b, pos)
	player.puppet().visible = _cur_dist > 1.0

# ------------------------------------------------------------ save

func save() -> void:
	if not playing or player.is_down(): return
	Game.write_save({v = 1, level = player.level, xp = player.xp, hp = player.party.map(func(p): return p.hp), active = player.active,
		pos = [player._safe.x, player._safe.y, player._safe.z], hour = Palette.hour, wp = last_wp,
		shards = shards.map(func(s): return s.taken), chests = chests.map(func(c): return c.opened),
		camps = camps.map(func(c): return c.cleared), waypoints = waypoints.map(func(w): return w.on), avatar = Game.avatar})

func _load_game() -> void:
	var d := Game.read_save()
	if d.is_empty(): return
	Game.avatar = Avatar.clean(d.get("avatar"))
	player.level = maxi(1, int(d.get("level", 1))); player.xp = int(d.get("xp", 0))
	var flags := func(key: String, list: Array, field: String) -> void:
		var a: Array = d.get(key, [])
		for k in mini(a.size(), list.size()): list[k][field] = bool(a[k])
	flags.call("shards", shards, "taken"); flags.call("chests", chests, "opened"); flags.call("camps", camps, "cleared"); flags.call("waypoints", waypoints, "on")
	for s in shards: s.node.visible = not s.taken
	for c in chests: if c.opened: c.lid.rotation.x = -1.9
	player.stamina_max = 100 + 5 * shard_count(); player.stamina = player.stamina_max
	var hp: Array = d.get("hp", [])
	for k in player.party.size(): player.party[k].hp = clampf(hp[k] if k < hp.size() else 1e9, 0, player.max_hp(k))
	if player.party.all(func(p): return p.hp <= 0): player.heal_all()
	var act := int(d.get("active", 0))
	for o in player.party.size():
		var k := (act + o) % player.party.size()
		if player.party[k].hp > 0: player.switch_to(k); break
	last_wp = clampi(int(d.get("wp", 0)), 0, waypoints.size() - 1)
	Palette.hour = clampf(d.get("hour", 9.0), 0, 24)
	var p: Array = d.get("pos", [])
	if p.size() == 3: player.teleport(Vector3(p[0], maxf(p[1], height(p[0], p[2])) + .1, p[2]))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save(); get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED and playing: save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and hud: hud.back()
