extends Node
## Drives the real scene. Run: godot --headless --fixed-fps 60 --path . res://tests/test_game.tscn [-- group]
var w: Node
var pl: Player
var fails := 0
var checks := 0
func ok(c: bool, what: String, info = "") -> void:
	checks += 1
	if not c: fails += 1
	print("%s %s %s" % ["PASS" if c else "FAIL", what, "" if c else str(info)])
func tick(n: int) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	Game.save_path = "user://test_save_%d.json" % OS.get_process_id()
	Game.adaptive = false
	seed(5)
	await _boot()
	var only := OS.get_cmdline_user_args()
	for m in ["rules", "climb", "glide", "swim", "fight", "party", "hazard", "loot", "touch", "paths", "create", "save"]:
		if only.is_empty() or m in only: await call("t_" + m)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))
	print("RESULT %d checks, %d failed" % [checks, fails])
	get_tree().quit(1 if fails else 0)
func _boot() -> void:
	w = load("res://scenes/main.tscn").instantiate(); w.autopilot = true; add_child(w); pl = w.player
	await tick(3); w.start(true); w.hud._show("play"); await tick(5)
func go(p: Vector2, look := 0.0, dy := .1) -> void:
	pl.teleport(w.ground(p, dy)); w.cam_yaw = look; pl.yaw = look + PI; pl.stamina = pl.stamina_max; pl._exhausted = false; pl.in_move = Vector2.ZERO; pl.in_sprint = false
	await tick(20)

func t_rules() -> void:
	var E := Elements
	ok(E.react(0, E.EMBER).aura == E.EMBER, "aura applied")
	ok(E.react(E.EMBER, E.TIDE).reaction == "Steamburst" and E.react(E.TIDE, E.EMBER).reaction == "Steamburst", "Ember and Tide react both ways")
	ok(E.react(E.STORM, E.EMBER).reaction == "Overblast", "Ember and Storm react")
	ok(E.react(E.TIDE, E.STORM).reaction == "Chainshock" and E.react(E.TIDE, E.STORM).aura == E.TIDE, "Tide and Storm react and stay wet")
	ok(E.react(E.TIDE, 0).aura == E.TIDE and E.react(E.TIDE, 0).mult == 1.0, "physical keeps aura")
	ok(E.damage(100, 1, 100) == 50, "defence halves at 100")

func t_climb() -> void:
	# approach the plateau from several sides
	for q in [[Vector2(30, -20), .25], [Vector2(-10, -18), 0.0], [Vector2(-42, -50), -PI / 2], [Vector2(20, -94), PI]]:
		await go(q[0], q[1])
		var y0 := pl.global_position.y; var climbed := false
		pl.in_move = Vector2(0, 1); pl.stamina_max = 400; pl.stamina = 400
		for i in 1100:
			await tick(1)
			if pl.state == Player.S.CLIMB: climbed = true
			if climbed and pl.state == Player.S.GROUND and pl.global_position.y > 17: break
		ok(climbed and pl.global_position.y > 17, "climb plateau from %s" % q[0], "climbed=%s y0=%.1f pos=%s state=%d" % [climbed, y0, pl.global_position, pl.state])
	pl.stamina_max = 100
	await go(Vector2(-10, -18)); pl.stamina = 3; pl.in_move = Vector2(0, 1)
	var fell := false; var was := false
	for i in 500:
		await tick(1)
		if pl.state == Player.S.CLIMB: was = true; pl.stamina = minf(pl.stamina, 3)
		elif was and pl._exhausted: fell = true; break
	ok(fell, "climbing without stamina lets go")
	pl.in_move = Vector2.ZERO

func t_glide() -> void:
	await go(Vector2(0, 40), PI, 10); pl.in_move = Vector2(0, 1); await tick(5)
	pl.press_jump(); await tick(30)
	ok(pl.state == Player.S.GLIDE, "second jump opens the glider", pl.state)
	var a := pl.global_position; await tick(60)
	ok(a.y - pl.global_position.y < 2.6 and a.distance_to(pl.global_position) > 5, "gliding is slow to fall and quick forward", a - pl.global_position)
	var hp: float = pl.hero().hp
	for i in 900:
		await tick(1)
		if pl.state == Player.S.GROUND: break
	ok(pl.state == Player.S.GROUND and pl.hero().hp == hp, "glide landing is safe")
	var u: Vector2 = Layout.UPDRAFTS[0]
	await go(u, 0, 5); pl.in_move = Vector2.ZERO; pl.press_jump(); var y := pl.global_position.y; await tick(70)
	ok(pl.global_position.y > y + 4, "updraft lifts the glider", pl.global_position.y - y)
	await go(Vector2(0, 40), 0, 30); hp = pl.hero().hp; await tick(150)
	ok(pl.hero().hp < hp, "long falls hurt"); pl.heal_all(); await tick(40)

func t_swim() -> void:
	await go(Vector2(8, 10), 0); pl.in_move = Vector2(0, 1); var swam := false
	for i in 200:
		await tick(1)
		if pl.state == Player.S.SWIM: swam = true; break
	await tick(60)
	ok(swam and pl.global_position.y > -1.3 and pl.global_position.y < -.4, "swims at the surface", pl.global_position)
	pl.in_move = Vector2(0, -1)
	for i in 500:
		await tick(1)
		if pl.state == Player.S.GROUND and pl.global_position.y > 1: break
	ok(pl.global_position.y > .6, "walks back out of the lake", pl.global_position)
	await go(Vector2(8, 20), 0); pl.in_move = Vector2(0, 1); await tick(230); ok(pl.state == Player.S.SWIM, "walks into the lake"); pl.stamina = 1; await tick(60)
	ok(pl.state != Player.S.SWIM and pl.hero().hp > 0 and pl.global_position.y > 0, "exhausted swimmer washes ashore", pl.global_position)
	pl.in_move = Vector2.ZERO; pl.heal_all()

func camp_go(k: int) -> void:
	await go(Layout.CAMPS[k][0] + Vector2(0, 6), 0); w._scan = 0; await tick(3)

func t_fight() -> void:
	await camp_go(0)
	var xp := pl.xp + pl.level * 1000; pl.in_attack = true
	for i in 1500:
		await tick(1); pl.hero().hp = pl.max_hp()
		var t: Enemy = pl._target(30)
		if t:
			var v := t.global_position - pl.global_position; w.cam_yaw = atan2(-v.x, -v.z); pl.in_move = Vector2(0, 1) if v.length() > 2 else Vector2.ZERO
		if w.camps[0].cleared: break
	pl.in_attack = false; pl.in_move = Vector2.ZERO
	ok(w.camps[0].cleared, "sword combo clears the first camp", w.camps[0].list.map(func(e): return [e.hp, e.global_position, e.state]))
	ok(pl.xp + pl.level * 1000 > xp and pl.hero().energy > 0, "fighting gives XP and energy")
	await camp_go(1)
	for k in 3: pl.party[k].energy = 60.0
	w.reactions.clear()
	pl.press_skill(); await tick(50); pl.switch_to(1); await tick(5)
	ok(pl.active == 1 and pl._puppets[1].visible and not pl._puppets[0].visible, "party switch swaps the model")
	pl.press_burst(); await tick(60); pl.switch_to(2); await tick(5); pl.press_burst(); await tick(150)
	ok(w.reactions.size() >= 2, "skills chain into reactions", w.reactions)
	ok(pl.hero().energy < 60 and pl.party[0].cd > 0, "burst spends energy, skill has a cooldown")
	pl._switch_cd = 0; pl.switch_to(1); await tick(50)
	var e: Enemy = null
	for x in w.camps[2].list: e = x; break
	await camp_go(2); pl.press_attack(); await tick(60)
	ok(w.camps[2].list.any(func(x): return x.hp < x.d.hp), "ranged attack homes in on a target")
	# elite must be beatable and must hurt
	pl.heal_all(); await camp_go(3); var hit := false; var hp: float = pl.hero().hp
	for i in 400:
		await tick(1); if pl.hero().hp < hp: hit = true; break
	ok(hit, "enemies attack an idle player")

func t_party() -> void:
	await go(Layout.SPAWN); pl.heal_all(); pl._switch_cd = 0; pl.switch_to(0); await tick(60)
	pl._iframes = 0; pl._hurt_cd = 0; pl.take_hit(99999, pl.global_position + Vector3(1, 0, 0)); await tick(5)
	ok(pl.active != 0 and pl.hero().hp > 0, "next hero steps in when one falls")
	pl._switch_cd = 0; pl.switch_to(0); ok(pl.active != 0, "a fallen hero cannot be picked")
	for i in 2: pl._iframes = 0; pl._hurt_cd = 0; pl.take_hit(99999, pl.global_position + Vector3(1, 0, 0))
	ok(pl.is_down(), "party can fall")
	await tick(170)
	ok(not pl.is_down() and pl.party.all(func(p): return p.hp > 0), "party revives at the waypoint")
	var lv := pl.level; var mh := pl.max_hp(); pl.gain_xp(Heroes.xp_needed(lv)); ok(pl.level == lv + 1 and pl.max_hp() > mh, "level up raises stats")
	var st := pl.stamina; pl.press_dash(); ok(pl.stamina < st, "dash costs stamina"); await tick(4); var hp: float = pl.hero().hp; pl.take_hit(10, Vector3.ZERO); ok(pl.hero().hp == hp, "dash avoids damage"); await tick(40)

func t_hazard() -> void:
	await go(Layout.VOLCANO + Vector2(0, 12)); pl.heal_all(); var hp: float = pl.hero().hp
	pl.teleport(Vector3(Layout.VOLCANO.x, 20, Layout.VOLCANO.y)); await tick(60)
	ok(pl.hero().hp < hp, "lava burns")
	var out := false
	for i in 600:
		await tick(1); pl.heal_all()
		var v := Vector3(0, 0, 0) - pl.global_position; w.cam_yaw = atan2(-v.x, -v.z); pl.in_move = Vector2(0, 1); pl.stamina = 100
		if Vector2(pl.global_position.x, pl.global_position.z).distance_to(Layout.VOLCANO) > 14: out = true; break
	ok(out, "can escape the crater", pl.global_position); pl.in_move = Vector2.ZERO

func t_loot() -> void:
	var k := 2
	var p: Vector3 = w.chests[k].pos; pl.heal_all(); await go(Vector2(p.x + 1.3, p.z)); w._scan = 0; await tick(2); w.interact()
	ok(not w.chests[k].opened, "camp chest stays sealed")
	w.camps[k].cleared = true; w._scan = 0; await tick(2); w.interact()
	ok(w.chests[k].opened, "cleared camp chest opens", w.near)
	for i in w.chests.size():
		p = w.chests[i].pos
		ok(w.height(p.x, p.z) > .8 and WorldData.slope(w.data.heights, p.x, p.z) > .7, "chest %d sits on dry, level ground" % i, [p, WorldData.slope(w.data.heights, p.x, p.z)])
	for i in w.waypoints.size():
		p = w.waypoints[i].pos; await go(Vector2(p.x, p.z + 2.2)); w._scan = 0; await tick(2); w.interact()
		ok(w.waypoints[i].on, "waypoint %d attunes" % i)
	w.travel(0); await tick(5); ok(pl.global_position.distance_to(w.waypoints[0].pos) < 4, "map travel")
	var n: int = w.shard_count(); pl.teleport(w.shards[0].pos - Vector3(0, .8, 0)); await tick(3)
	ok(w.shard_count() == n + 1 and pl.stamina_max > 100, "shard raises stamina")

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; w.hud._input(e)
func drag(i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = r; w.hud._input(e)
func t_touch() -> void:
	await go(Layout.SPAWN); pl.heal_all(); w.autopilot = false; var h: Hud = w.hud; h._layout()
	touch(0, Vector2(150, 550), true); drag(0, Vector2(150, 480), Vector2(0, -70)); var a := pl.global_position; await tick(40)
	ok(a.z - pl.global_position.z > 1.5, "stick up walks forward", a - pl.global_position)
	var y: float = w.cam_yaw; touch(1, Vector2(700, 300), true); drag(1, Vector2(760, 300), Vector2(60, 0)); ok(absf(w.cam_yaw - y) > .1, "right side drag turns the camera")
	touch(2, h._btns.jump[0], true); await tick(6); ok(pl.global_position.y > a.y + .3 or pl.velocity.y > 0, "jump button works with stick held"); touch(2, h._btns.jump[0], false)
	touch(0, Vector2.ZERO, false); touch(1, Vector2.ZERO, false); await tick(70)
	ok(pl.in_move == Vector2.ZERO, "releasing the stick stops")
	touch(3, h._btns.attack[0], true); await tick(8); ok(pl.busy(), "attack button attacks"); touch(3, h._btns.attack[0], false); await tick(50)
	touch(4, h._btns.hero2[0], true); touch(4, h._btns.hero2[0], false); ok(pl.active == 2, "portrait switches hero")
	touch(5, h._btns.pause[0], true); ok(get_tree().paused, "pause button pauses"); h._show("play"); w.autopilot = true
	for n in h._btns:
		for m in h._btns:
			if n < m and not (n == "interact" or m == "interact"): if h._btns[n][0].distance_to(h._btns[m][0]) < h._btns[n][1] + h._btns[m][1] - 2: ok(false, "buttons %s and %s overlap" % [n, m])

func t_paths() -> void:
	for i in Layout.PATHS.size():
		var line: Array = Layout.PATHS[i]; await go(line[0]); var stuck := ""
		for q in line.slice(1):
			var t := 0
			while Vector2(pl.global_position.x, pl.global_position.z).distance_to(q) > 2.2 and t < 700:
				var v: Vector2 = q - Vector2(pl.global_position.x, pl.global_position.z); w.cam_yaw = atan2(-v.x, -v.y); pl.in_move = Vector2(0, 1); pl.heal_all(); await tick(1); t += 1
				if t == 700 - 1: stuck = "near %s going to %s" % [pl.global_position, q]
			if stuck != "": break
		pl.in_move = Vector2.ZERO
		ok(stuck == "", "path %d can be walked" % i, stuck)

func t_create() -> void:
	var h: Hud = w.hud
	var blank := Game.save_path; Game.save_path = "user://none.json"; h._show("title"); await tick(2)
	var first: Button = h._menu.find_children("*", "Button", true, false)[0]
	first.pressed.emit(); await tick(3); Game.save_path = blank
	ok(h._screen == "create" and is_instance_valid(h._preview), "Begin opens the creation screen", h._screen)
	ok(not w.get_tree().paused and h._menu.find_children("*", "LineEdit", true, false).size() == 1, "creation screen has a name field")
	h._set_part("hair_col", 6); h._set_part("hair", 4); h._set_part("build", 1); h._set_part("outfit", 2); await tick(2)
	var c := Palette.color(Pal.i("mc_hair1")); var want := Color(Avatar.HAIR[6])
	ok(absf(c.r - want.r) + absf(c.g - want.g) + absf(c.b - want.b) < .02, "hair colour reaches the palette", c)
	ok(h._preview.hair.mesh.resource_path.ends_with("mc_hair_4.res") and h._preview.mesh.mesh.resource_path.ends_with("mc_body_b.res"), "preview swaps hairstyle and build")
	h._draft.name = "  Aria  "; h._create_done(); await tick(5)
	ok(w.playing and h._screen == "play" and Game.avatar.name == "Aria" and Game.avatar.hair == 4 and Game.avatar.outfit == 2, "journey starts with the chosen hero", Game.avatar)
	ok(pl._puppets[0].hair.mesh.resource_path.ends_with("mc_hair_4.res") and Heroes.label(pl.party[0].def) == "Aria", "the hero in the world matches")
	var safe := Avatar.clean({hair = 99, skin = -4, name = "   ", build = "x", eyes = 2.0})
	ok(safe.hair == Avatar.HAIRS.size() - 1 and safe.skin == 0 and safe.name == "Rook" and safe.build == 0 and safe.eyes == 2, "odd saved values are made safe", safe)
	ok(Avatar.clean(null) == Avatar.default(), "a save without a hero gets the default one")
	h._show("create"); await tick(2); h._set_part("skin", 5); h.back(); await tick(2)
	ok(h._screen == "title" and Game.avatar.skin != 5, "Back leaves the hero unchanged"); h._show("play")

func t_save() -> void:
	await go(Vector2(28, 30)); pl.heal_all(); w.shards[3].taken = true; w.camps[1].cleared = true; pl.level = 4; pl.xp = 12; await tick(40); Palette.hour = 15.5; Game.avatar = Avatar.clean({name = "Mira", hair = 3, eyes = 5}); w.save(); Game.avatar = Avatar.default()
	w.queue_free(); await tick(3)
	w = load("res://scenes/main.tscn").instantiate(); w.autopilot = true; add_child(w); pl = w.player; await tick(3)
	ok(Game.has_save(), "save exists"); w.start(false); w.hud._show("play"); await tick(20)
	ok(pl.level == 4 and pl.xp == 12 and w.shards[3].taken and w.camps[1].cleared, "progress restored")
	ok(Game.avatar.name == "Mira" and Game.avatar.hair == 3 and Game.avatar.eyes == 5 and pl._puppets[0].hair.mesh.resource_path.ends_with("mc_hair_3.res"), "the hero's look is restored", Game.avatar)
	ok(Vector2(pl.global_position.x, pl.global_position.z).distance_to(Vector2(28, 30)) < 2, "position restored", pl.global_position)
	var f := FileAccess.open(Game.save_path, FileAccess.WRITE); f.store_string("{broken"); f.close()
	ok(Game.read_save().is_empty(), "a damaged save is ignored")
