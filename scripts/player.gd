class_name Player extends CharacterBody3D
## Movement (run, sprint, dash, jump, climb, glide, swim), combat and party switching.
## Input arrives through the small set of fields below, so touch, keyboard, pad and tests share one path.

signal party_changed
signal downed

enum S { GROUND, AIR, GLIDE, CLIMB, SWIM }

const RUN := 5.4
const SPRINT := 8.6
const GRAVITY := 21.0
const JUMP := 8.6
const COST := {sprint = 11.0, dash = 14.0, glide = 5.0, climb = 9.0, leap = 16.0, swim = 4.0}
const WALKABLE := .64 # floor normal y; anything steeper can be climbed

# input
var in_move := Vector2.ZERO # x right, y forward, camera relative
var in_sprint := false
var in_attack := false
var _want_jump := 0.0
var cam_yaw := 0.0

var world: Node
var state: int = S.AIR
var stamina := 100.0
var stamina_max := 100.0
var party := []
var active := 0
var level := 1
var xp := 0
var yaw := PI

var _puppets := []
var _regen := 0.0
var _dash := 0.0
var _dash_dir := Vector3.ZERO
var _iframes := 0.0
var _coyote := 0.0
var _wall_t := 0.0
var _climb_n := Vector3.BACK
var _climb_cd := 0.0
var _climb_rot := 0.0 # keeps "toward the wall" meaning up until the stick is released
var _combo := 0
var _combo_t := 0.0
var _atk_t := 0.0
var _atk_hit := -1.0
var _atk: Array
var _atk_buffer := 0.0
var _switch_cd := 0.0
var _safe := Vector3.ZERO
var _safe_t := 0.0
var _fall_v := 0.0
var _step := 0.0
var _blob: MeshInstance3D
var _exhausted := false
var _hurt_cd := 0.0
var _zones := [] # timed areas left by skills
var lift := 0.0 # updraft strength, set by the world

func setup(w: Node) -> void:
	world = w
	collision_layer = 2; collision_mask = 1 | 4
	floor_max_angle = acos(WALKABLE); floor_snap_length = .35
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new()
	cap.radius = .3; cap.height = 1.5; cs.shape = cap; cs.position.y = .75; add_child(cs)
	for h in Heroes.LIST:
		party.append({hp = h.hp, energy = 0.0, cd = 0.0, def = h})
		var p := Puppet.new(); add_child(p); p.setup(h.id); p.visible = false
		_puppets.append(p)
	_puppets[0].visible = true
	_blob = MeshInstance3D.new(); _blob.mesh = load("res://assets/models/blob.res"); _blob.scale = Vector3.ONE * 1.1; _blob.top_level = true
	add_child(_blob)

func hero() -> Dictionary: return party[active]
func puppet() -> Puppet: return _puppets[active]
func refresh_avatar() -> void: _puppets[0].set_avatar(Game.avatar)
func max_hp(k := -1) -> float: return party[active if k < 0 else k].def.hp * Heroes.scale(level)
func attack_power() -> float: return hero().def.atk * Heroes.scale(level)
func is_down() -> bool: return hero().hp <= 0
func forward() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func busy() -> bool: return _atk_t > 0

func teleport(p: Vector3) -> void:
	global_position = p; velocity = Vector3.ZERO; state = S.AIR; _fall_v = 0; _safe = p

# ------------------------------------------------------------ input verbs

func press_jump() -> void: _want_jump = .14
func press_attack() -> void: _atk_buffer = .25

func press_dash() -> void:
	if state == S.CLIMB or state == S.SWIM or state == S.GLIDE or _dash > 0 or not _spend(COST.dash): return
	var m := _wish()
	_dash_dir = m.normalized() if m.length() > .1 else forward()
	yaw = atan2(_dash_dir.x, _dash_dir.z)
	_dash = .2; _iframes = .32; _atk_t = 0; _atk_hit = -1
	puppet().play("dash", .26)
	Fx.spawn("ring", "wind", global_position + Vector3(0, .1, 0), .3, 1.3, .35)
	Sfx.play("dash", -5)

func switch_to(k: int) -> void:
	if k == active or k < 0 or k >= party.size() or _switch_cd > 0 or party[k].hp <= 0: return
	_puppets[active].visible = false
	var st: String = _puppets[active].state
	active = k
	_puppets[k].visible = true; _puppets[k].state = st; _puppets[k].action = ""
	_switch_cd = .7; _atk_t = 0; _atk_hit = -1; _combo = 0
	Fx.spawn("ring", Elements.FX[hero().def.element], global_position + Vector3(0, .1, 0), .2, 1.6, .4)
	Fx.spawn("column", Elements.FX[hero().def.element], global_position, Vector3(.7, .2, .7), Vector3(.5, 2.4, .5), .45, 0, 0, Vector3.ZERO, 6)
	Sfx.play("switch", -4)
	party_changed.emit()

func press_skill() -> void:
	var h := hero()
	if h.cd > 0 or state == S.CLIMB or state == S.SWIM or state == S.GLIDE or is_down(): return
	h.cd = h.def.skill_cd
	_face_target(9.0)
	var fw := forward(); var o := global_position + Vector3(0, .8, 0); var a := attack_power()
	match h.def.id:
		"mc":
			puppet().play("slash_r", .5); _lock(.4)
			Fx.spawn("arc", "flame", o, 1.4, 4.6, .45, yaw)
			Fx.spawn("arc", "flame", o + Vector3(0, .35, 0), .8, 3.6, .5, yaw, .15)
			Sfx.play("fire")
			_hit_area(global_position, 4.8, .1, a * 2.3, Elements.EMBER, 6.0)
		"nerin":
			puppet().play("raise", .6); _lock(.45)
			var t := _target(10.0)
			var at := t.global_position if t else global_position + fw * 2.0
			at.y = maxf(world.height(at.x, at.z), at.y)
			Fx.spawn("disc", "tide", at + Vector3(0, .15, 0), .5, 3.6, 6.2)
			_zones.append({pos = at, r = 3.7, t = 6.0, tick = 0.0, every = 1.0, elem = Elements.TIDE, pow = a * .75, heal = .05, fx = "tide"})
			Sfx.play("water")
		"vesk":
			puppet().play("thrust", .4); _lock(.3)
			_dash_dir = fw; _dash = .24; _iframes = .4
			Fx.spawn("arc", "storm", o + fw * 2, 1.0, 2.6, .35, yaw)
			Fx.spawn("ring", "storm", global_position + Vector3(0, .2, 0), .4, 2.2, .4)
			Sfx.play("zap")
			_hit_line(6.5, 1.7, a * 2.1, Elements.STORM)
	party_changed.emit()

func press_burst() -> void:
	var h := hero()
	if h.energy < h.def.burst_cost or state == S.CLIMB or state == S.SWIM or state == S.GLIDE or is_down(): return
	h.energy = 0.0
	_iframes = 1.0
	_face_target(10.0)
	var a := attack_power()
	Fx.bump(.5)
	match h.def.id:
		"mc":
			puppet().play("overhead", .8); _lock(.6)
			var at := global_position + forward() * 2.0
			for r in [3.0, 5.0, 7.0]: Fx.spawn("ring", "flame", at + Vector3(0, .2, 0), .3, r, .5 + r * .06)
			Fx.spawn("column", "flame", at, Vector3(1, .5, 1), Vector3(3.2, 5, 3.2), .8, 0, 0, Vector3.ZERO, 5)
			Fx.spawn("disc", "flame", at + Vector3(0, .15, 0), 1, 5.0, 4.2)
			_hit_area(at, 7.0, -1.0, a * 5.0, Elements.EMBER, 8.0)
			_zones.append({pos = at, r = 5.0, t = 4.0, tick = .8, every = .8, elem = Elements.EMBER, pow = a * .7, heal = 0.0, fx = "flame"})
			Sfx.play("boom")
		"nerin":
			puppet().play("raise", .9); _lock(.6)
			for r in [4.0, 6.5, 9.0]: Fx.spawn("ring", "tide", global_position + Vector3(0, .25, 0), .3, r, .5 + r * .06)
			Fx.spawn("column", "tide", global_position, Vector3(1, .5, 1), Vector3(3, 5.5, 3), .9, 0, 0, Vector3.ZERO, 5)
			_hit_area(global_position, 9.0, -1.0, a * 3.2, Elements.TIDE, 4.0)
			for k in party.size():
				if party[k].hp > 0: party[k].hp = minf(max_hp(k), party[k].hp + max_hp(k) * .38)
			Sfx.play("water")
		"vesk":
			puppet().play("spin", .7); _lock(.5)
			Fx.spawn("disc", "storm", global_position + Vector3(0, .2, 0), 1, 8.0, 3.2)
			_zones.append({pos = global_position, r = 9.0, t = 3.2, tick = .15, every = .4, elem = Elements.STORM, pow = a * 1.15, heal = 0.0, fx = "bolt"})
			Sfx.play("zap")
	party_changed.emit()

# ------------------------------------------------------------ helpers

func _wish() -> Vector3:
	var b := Basis(Vector3.UP, cam_yaw)
	return b * Vector3(in_move.x, 0, -in_move.y)

func _lock(t: float) -> void:
	_atk_t = t; _atk_hit = -1; _combo = 0

func _spend(v: float) -> bool:
	if stamina < v * .5 or _exhausted: return false
	stamina = maxf(0, stamina - v); _regen = 0.0
	if stamina <= 0: _exhausted = true
	return true

func _drain(v: float) -> bool:
	stamina -= v; _regen = 0.0
	if stamina <= 0:
		stamina = 0; _exhausted = true
		return false
	return true

func _target(r: float) -> Enemy:
	var best: Enemy = null; var score := 1e9
	for e in world.active_enemies:
		if not e.alive(): continue
		var v: Vector3 = e.global_position - global_position
		if absf(v.y) > 5: continue
		v.y = 0
		var dist: float = v.length() - e.radius
		if dist > r: continue
		var s := dist * (1.5 - .5 * forward().dot(v.normalized()))
		if s < score: score = s; best = e
	return best

func _face_target(r: float) -> Enemy:
	var t := _target(r)
	if t:
		var v := t.global_position - global_position
		yaw = atan2(v.x, v.z)
	elif in_move.length() > .2:
		var m := _wish(); yaw = atan2(m.x, m.z)
	return t

func _hit_area(at: Vector3, r: float, min_dot: float, power: float, elem: int, knock: float) -> int:
	var n := 0
	for e in world.active_enemies.duplicate():
		if not e.alive(): continue
		var v: Vector3 = e.global_position - at
		if absf(v.y) > 4.0: continue
		v.y = 0
		if v.length() - e.radius > r: continue
		if min_dot > -1 and v.length() > .8 and forward().dot(v.normalized()) < min_dot: continue
		e.take_hit(power, elem, at, knock)
		n += 1
	if n > 0: gain_energy(4 + n * 2)
	return n

func _hit_line(length: float, width: float, power: float, elem: int) -> void:
	var fw := forward(); var n := 0
	for e in world.active_enemies.duplicate():
		var v: Vector3 = e.global_position - global_position
		var along := v.dot(fw)
		if not e.alive() or along < -1 or along > length + e.radius or absf(v.y) > 4: continue
		if (v - fw * along).length() < width + e.radius:
			e.take_hit(power, elem, global_position, 4.0); n += 1
	if n > 0: gain_energy(6 + n * 2)

func gain_energy(v: float) -> void:
	for k in party.size():
		party[k].energy = minf(party[k].def.burst_cost, party[k].energy + v * (1.0 if k == active else .6))

func gain_xp(v: int) -> void:
	xp += v
	while xp >= Heroes.xp_needed(level):
		xp -= Heroes.xp_needed(level)
		var before := Heroes.scale(level)
		level += 1
		for k in party.size():
			if party[k].hp > 0: party[k].hp = minf(max_hp(k), party[k].hp * Heroes.scale(level) / before + max_hp(k) * .3)
		Fx.spawn("column", "prism", global_position, Vector3(.6, .3, .6), Vector3(1.2, 3.4, 1.2), 1.1, 0, 0, Vector3.ZERO, 4, self)
		Fx.text(global_position + Vector3(0, 2, 0), "Level %d" % level, Color("ffe28a"), 70)
		Sfx.play("level")
	party_changed.emit()

func heal_all() -> void:
	for k in party.size(): party[k].hp = max_hp(k)
	party_changed.emit()

func take_hit(attack: float, from: Vector3, heavy := 0.0) -> void:
	if _iframes > 0 or is_down() or _hurt_cd > 0: return
	hero().hp -= attack
	_hurt_cd = .45
	Fx.text(global_position + Vector3(0, 1.7, 0), "-%d" % int(attack), Color("ff7d7d"), 46)
	Fx.bump(.2 + heavy * .3); Sfx.play("hurt", -3)
	if state == S.CLIMB or state == S.GLIDE: state = S.AIR
	if _atk_t <= 0 or heavy > 0: puppet().play("hurt", .3)
	var v := global_position - from; v.y = 0
	velocity += v.normalized() * (4 + heavy * 5)
	_check_down()
	party_changed.emit()

func _check_down() -> void:
	if hero().hp > 0: return
	hero().hp = 0.0
	for k in party.size():
		if party[k].hp > 0:
			_switch_cd = 0; switch_to(k); _iframes = 1.2
			return
	downed.emit()

# ------------------------------------------------------------ simulation

func _physics_process(dt: float) -> void:
	if world == null: return
	for k in party.size(): party[k].cd = maxf(0, party[k].cd - dt)
	_switch_cd = maxf(0, _switch_cd - dt); _iframes = maxf(0, _iframes - dt); _hurt_cd = maxf(0, _hurt_cd - dt)
	_want_jump -= dt; _climb_cd = maxf(0, _climb_cd - dt); _regen += dt; _atk_buffer -= dt
	_run_zones(dt)
	if is_down(): return
	var wish := _wish()
	if wish.length() > 1: wish = wish.normalized()
	if _want_jump > 0 and state != S.GLIDE: _jump()
	match state:
		S.GROUND, S.AIR: _walk(dt, wish)
		S.GLIDE: _glide(dt, wish)
		S.CLIMB: _climb(dt)
		S.SWIM: _swim(dt, wish)
	_attack(dt)
	if _regen > .7 and (state == S.GROUND or state == S.SWIM and in_move.length() < .1):
		stamina = minf(stamina_max, stamina + 26 * dt)
		if stamina > stamina_max * .25: _exhausted = false
	_hazards(dt)
	_present(dt, wish)

func _jump() -> void:
	match state:
		S.GROUND, S.AIR:
			if state == S.GROUND or _coyote > 0:
				velocity.y = JUMP; state = S.AIR; _coyote = 0; _want_jump = 0; _atk_t = 0; _atk_hit = -1
				Sfx.play("jump", -8)
			elif velocity.y < 3.0 and not _exhausted and stamina > 2 and global_position.y - maxf(0, world.height(global_position.x, global_position.z)) > 1.2:
				state = S.GLIDE; _want_jump = 0; _atk_t = 0; _atk_hit = -1
				Sfx.play("glide", -6)
		S.CLIMB:
			_want_jump = 0
			if climb_input().y < -.4: # push off
				velocity = _climb_n * 5.0 + Vector3.UP * 4.0
				yaw = atan2(_climb_n.x, _climb_n.z)
				state = S.AIR; _climb_cd = .5
			elif _spend(COST.leap):
				velocity = Vector3.UP * 8.0; _dash = .0
				_leap = .28
				Sfx.play("jump", -8)
		S.SWIM:
			_want_jump = 0

var _leap := 0.0

func _walk(dt: float, wish: Vector3) -> void:
	var on := is_on_floor()
	_coyote = .12 if on else _coyote - dt
	var target := RUN
	var sprinting := in_sprint and wish.length() > .2 and on and not _exhausted and _atk_t <= 0
	if sprinting:
		target = SPRINT
		if not _drain(COST.sprint * dt): sprinting = false
	var v := Vector3(velocity.x, 0, velocity.z)
	if _dash > 0:
		_dash -= dt
		v = _dash_dir * 15.0
	elif _atk_t > 0: v = v.lerp(Vector3.ZERO, 1 - exp(-9 * dt))
	else:
		v = v.lerp(wish * target, 1 - exp(-(13.0 if on else 3.5) * dt))
		if wish.length() > .15: yaw = lerp_angle(yaw, atan2(wish.x, wish.z), 1 - exp(-13 * dt))
	velocity.x = v.x; velocity.z = v.z
	if not on: velocity.y = maxf(velocity.y - GRAVITY * dt, -32)
	elif velocity.y < 0: velocity.y = -1.5
	if lift > 0 and not on: velocity.y = minf(velocity.y + (lift + GRAVITY) * dt, 7)
	_fall_v = minf(_fall_v, velocity.y) if not on else _fall_v
	move_and_slide()
	if is_on_floor():
		if state == S.AIR: _land()
		state = S.GROUND
	elif _coyote <= 0: state = S.AIR
	_try_climb(dt, wish)
	if global_position.y < -.75 and world.height(global_position.x, global_position.z) < -1.0:
		state = S.SWIM; velocity.y *= .2; _fall_v = 0
		Fx.spawn("ring", "tide", Vector3(global_position.x, .05, global_position.z), .3, 1.8, .5); Sfx.play("splash", -4)

func _land() -> void:
	if _fall_v < -19:
		var dmg := max_hp() * clampf((-_fall_v - 19) / 14.0, .05, .6)
		_iframes = 0; _hurt_cd = 0
		take_hit(dmg, global_position)
	if _fall_v < -6:
		Fx.spawn("ring", "wind", global_position + Vector3(0, .08, 0), .2, 1.1, .3); Sfx.play("land", -8)
	_fall_v = 0

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(q)

func _try_climb(dt: float, wish: Vector3) -> void:
	if _climb_cd > 0 or _exhausted or _atk_t > 0 or wish.length() < .4: _wall_t = 0; return
	var hit := {}
	for y in [.9, .4]: # the low ray finds banks that lean away
		hit = _ray(global_position + Vector3(0, y, 0), global_position + Vector3(0, y, 0) + wish.normalized() * (.85 if y > .5 else .7))
		if not hit.is_empty(): break
	if hit.is_empty() or hit.normal.y > WALKABLE or hit.normal.y < -.3 or wish.normalized().dot(-hit.normal) < .35: _wall_t = 0; return
	_wall_t += dt
	if _wall_t > (.16 if is_on_floor() else .04):
		_climb_rot = snappedf(in_move.angle_to(Vector2(0, 1)), PI / 2)
		state = S.CLIMB; _climb_n = hit.normal; velocity = Vector3.ZERO; _wall_t = 0; _fall_v = 0; _dash = 0; _leap = 0
		Sfx.play("grab", -8)

func _climb(dt: float) -> void:
	_leap = maxf(0, _leap - dt)
	var n := _climb_n
	var flat := Vector3(n.x, 0, n.z).normalized()
	var mid := global_position + Vector3(0, .85, 0)
	var hit := _ray(mid + n * .3, mid - n * 1.2)
	if hit.is_empty(): hit = _ray(mid + flat * .3, mid - flat * 1.3)
	if hit.is_empty() or hit.normal.y > WALKABLE + .06:
		# over the edge: hop up and forward onto the ledge
		velocity = Vector3.UP * 6.2 - flat * 3.4
		state = S.AIR; _climb_cd = .35; _fall_v = 0
		move_and_slide()
		return
	_climb_n = n.slerp(hit.normal, 1 - exp(-12 * dt)).normalized() if n.dot(hit.normal) > -.9 else hit.normal
	n = _climb_n
	var up := (Vector3.UP - n * n.y).normalized()
	var right := up.cross(n).normalized()
	var m := climb_input()
	var spd := 2.7
	if _leap > 0:
		m = Vector2(m.x * .6, 1); spd = 7.5
	var gap: float = (mid - hit.position).dot(n)
	velocity = (right * m.x + up * m.y) * spd - n * clampf((gap - .42) * 10.0, -3, 4)
	if m.length() > .1 and _leap <= 0:
		if not _drain(COST.climb * m.length() * dt): _drop()
	elif _leap <= 0: _regen = 0
	move_and_slide()
	yaw = lerp_angle(yaw, atan2(-n.x, -n.z), 1 - exp(-14 * dt))
	if m.y < -.2 and is_on_floor(): state = S.GROUND; _climb_cd = .3
	if m.y < -.2 and global_position.y < -.5: _drop()

func climb_input() -> Vector2:
	if in_move.length() < .2: _climb_rot = 0.0
	return in_move.rotated(_climb_rot)

func _drop() -> void:
	state = S.AIR; _climb_cd = .8; velocity = _climb_n * 1.5; _fall_v = 0

func _glide(dt: float, wish: Vector3) -> void:
	if _want_jump > 0:
		_want_jump = 0; state = S.AIR; return
	var fw := wish if wish.length() > .15 else forward() * .45
	if wish.length() > .15: yaw = lerp_angle(yaw, atan2(wish.x, wish.z), 1 - exp(-3.2 * dt))
	var v := Vector3(velocity.x, 0, velocity.z).lerp(fw * 8.2, 1 - exp(-1.9 * dt))
	velocity.x = v.x; velocity.z = v.z
	velocity.y = move_toward(velocity.y, 6.5 if lift > 0 else -1.9, (26.0 if velocity.y < -2 else 14.0) * dt)
	_fall_v = 0
	if lift <= 0 and not _drain(COST.glide * dt): state = S.AIR
	move_and_slide()
	if is_on_floor(): state = S.GROUND
	elif global_position.y < -.45: state = S.SWIM
	else: _try_climb(dt, wish)

func _swim(dt: float, wish: Vector3) -> void:
	var spd := 3.2
	if in_sprint and wish.length() > .2 and not _exhausted: spd = 5.0; _drain(COST.sprint * dt)
	var v := Vector3(velocity.x, 0, velocity.z).lerp(wish * spd, 1 - exp(-4 * dt))
	velocity = Vector3(v.x, clampf((-.6 - global_position.y) * 6.0, -4, 4), v.z)
	if wish.length() > .15:
		yaw = lerp_angle(yaw, atan2(wish.x, wish.z), 1 - exp(-7 * dt))
		if not _drain(COST.swim * dt):
			stamina = stamina_max * .5; _exhausted = false
			hero().hp = maxf(1, hero().hp - max_hp() * .15)
			teleport(_safe); world.notice("Washed ashore"); party_changed.emit()
			return
	move_and_slide()
	_try_climb(dt, wish)
	if world.height(global_position.x, global_position.z) > -.65: state = S.GROUND

func _attack(dt: float) -> void:
	_combo_t -= dt
	if _combo_t <= 0: _combo = 0
	if in_attack and _atk_t <= .05: _atk_buffer = maxf(_atk_buffer, .05)
	if _atk_t > 0:
		_atk_t -= dt
		if _atk_hit >= 0:
			_atk_hit -= dt
			if _atk_hit < 0: _strike()
	if _atk_buffer > 0 and _atk_t <= .06 and _dash <= 0:
		if state == S.GLIDE: state = S.AIR; _atk_buffer = 0; return
		if state != S.GROUND and state != S.AIR: return
		var def: Dictionary = hero().def
		_atk = def.combo[_combo % def.combo.size()]
		_atk_buffer = 0
		var t := _face_target(def.reach + (2.5 if not def.ranged else 1.0))
		_atk_t = _atk[1]; _atk_hit = _atk[2]
		puppet().play(_atk[0], _atk[1] + .1)
		_combo += 1; _combo_t = _atk[1] + .55
		if not def.ranged:
			var gap := 0.8
			if t: gap = clampf(global_position.distance_to(t.global_position) - t.radius - 1.1, 0, 2.6)
			velocity.x = forward().x * gap * 9; velocity.z = forward().z * gap * 9
		Sfx.play("swing" if not def.ranged else "cast", -7, randf_range(.92, 1.1))

func _strike() -> void:
	var def: Dictionary = hero().def
	var pw: float = attack_power() * _atk[3]
	if def.ranged:
		var t := _target(def.reach + 2)
		var from := global_position + Vector3(0, 1.05, 0) + forward() * .6
		Projectile.fire(world, from, (t.center() - from) if t else forward(), 19.0, def.element, pw, true, t)
		return
	var fxn: String = "wind" if def.element == Elements.NONE else Elements.FX[def.element]
	var y := Vector3(0, .85, 0)
	match _atk[0]:
		"slash_r": Fx.spawn("arc", fxn, global_position + y, 1.2, 2.3, .22, yaw, .15)
		"slash_l": Fx.spawn("arc", fxn, global_position + y, 1.2, 2.3, .22, yaw, -.15)
		"overhead":
			Fx.spawn("ring", fxn, global_position + forward() * 1.5 + Vector3(0, .12, 0), .3, 2.2, .35); Fx.bump(.15)
		"thrust": Fx.spawn("arc", fxn, global_position + y + forward() * 1.1, Vector3(.35, 1, 1.4), Vector3(.45, 1, 2.5), .18, yaw)
		"spin": Fx.spawn("ring", fxn, global_position + y, 1.2, 3.0, .35)
	# the last blow of a melee combo carries the hero's element
	var last: bool = _atk == def.combo[def.combo.size() - 1]
	var n := _hit_area(global_position, def.reach, -1.0 if _atk[0] == "spin" else .15, pw, def.element if last else Elements.NONE, 5.0 if last else 2.0)
	if n > 0: Fx.bump(.1)

func _run_zones(dt: float) -> void:
	for z in _zones.duplicate():
		z.t -= dt; z.tick -= dt
		if z.t <= 0: _zones.erase(z); continue
		if z.tick > 0: continue
		z.tick = z.every
		if z.fx == "bolt":
			var c := []
			for e in world.active_enemies:
				if e.alive() and e.global_position.distance_to(z.pos) < z.r: c.append(e)
			var at: Vector3 = z.pos + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			if c.size() > 0:
				var e: Enemy = c.pick_random()
				at = e.global_position
				e.take_hit(z.pow, z.elem, z.pos, 1.0)
			Fx.spawn("bolt", "storm", at, Vector3(2.5, 9, 2.5), Vector3(5, 9, 5), .22, randf() * TAU)
			Fx.spawn("ring", "storm", at + Vector3(0, .15, 0), .2, 1.6, .3); Sfx.play("zap", -8, randf_range(.9, 1.3))
			continue
		for e in world.active_enemies.duplicate():
			if e.alive() and e.global_position.distance_to(z.pos) < z.r + e.radius: e.take_hit(z.pow, z.elem, z.pos, 0.0)
		Fx.spawn("ring", z.fx, z.pos + Vector3(0, .2, 0), .5, z.r, .7)
		if z.heal > 0 and global_position.distance_to(z.pos) < z.r + .5 and hero().hp > 0:
			hero().hp = minf(max_hp(), hero().hp + max_hp() * z.heal)
			Fx.text(global_position + Vector3(0, 1.7, 0), "+%d" % int(max_hp() * z.heal), Color("9df0b0"), 40)
			party_changed.emit()

func _hazards(dt: float) -> void:
	_safe_t += dt
	if state == S.GROUND and _safe_t > .5 and is_on_floor() and get_floor_normal().y > .85 and not world.in_lava(global_position):
		_safe = global_position; _safe_t = 0
	if world.in_lava(global_position):
		_iframes = 0; _hurt_cd = 0
		take_hit(max_hp() * .15, global_position)
		Fx.spawn("burst", "flame", global_position + Vector3(0, .5, 0), .4, 1.8, .4)
		velocity = Vector3.UP * 11.0 + (_safe - global_position).normalized() * 4.0
		state = S.AIR; _fall_v = 0
	if global_position.y < -14: teleport(_safe)
	var p := Vector2(global_position.x, global_position.z)
	if p.length() > 150: # turn swimmers back at the edge of the map
		p = p.normalized() * 150; global_position.x = p.x; global_position.z = p.y; world.notice("The current is too strong")

func _present(dt: float, wish: Vector3) -> void:
	var p := puppet()
	var hs := Vector2(velocity.x, velocity.z).length()
	p.speed = hs
	match state:
		S.GROUND: p.state = "idle" if hs < .5 else ("sprint" if hs > RUN + 1 else "run")
		S.AIR: p.state = "air"
		S.GLIDE: p.state = "glide"
		S.CLIMB: p.state = "climb"; p.move = climb_input() if _leap <= 0 else Vector2(0, 1)
		S.SWIM: p.state = "swim"
	var turn := 0.0
	if wish.length() > .2 and state != S.CLIMB: turn = clampf(angle_difference(yaw, atan2(wish.x, wish.z)), -1, 1)
	p.lean = lerpf(p.lean, turn * .4, 1 - exp(-6 * dt))
	p.rotation.y = yaw
	# tilt with the wall while climbing
	var tilt := asin(clampf(_climb_n.y, -.5, .8)) if state == S.CLIMB else 0.0
	p.rotation.x = lerpf(p.rotation.x, tilt, 1 - exp(-10 * dt))
	var gy: float = world.height(global_position.x, global_position.z)
	if is_on_floor(): gy = global_position.y
	_blob.global_position = Vector3(global_position.x, maxf(gy, 0) + .07, global_position.z)
	_blob.visible = state != S.SWIM and state != S.CLIMB
	var hgt := clampf((global_position.y - gy) / 9.0, 0, 1)
	_blob.scale = Vector3.ONE * lerpf(1.1, .4, hgt)
	if state == S.GROUND and hs > 1:
		_step += dt * hs
		if _step > 2.3: _step = 0; Sfx.play("step", -17, randf_range(.85, 1.2))
