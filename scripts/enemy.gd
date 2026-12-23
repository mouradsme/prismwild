class_name Enemy extends CharacterBody3D
## Puffling (hops), Husk (slow, heavy slam), Wisp (ranged). "e" is an elite Husk.

const KINDS := {
	"p": {model = "puffling", name = "Puffling", hp = 150.0, atk = 34.0, def = 10.0, speed = 3.0, reach = 1.7, windup = .45, cd = 1.7, radius = .5, height = .9, xp = 14, scale = 1.0},
	"h": {model = "husk", name = "Husk", hp = 480.0, atk = 78.0, def = 45.0, speed = 2.1, reach = 2.7, windup = .95, cd = 2.6, radius = .75, height = 1.8, xp = 38, scale = 1.0},
	"w": {model = "wisp", name = "Wisp", hp = 190.0, atk = 42.0, def = 5.0, speed = 2.6, reach = 11.0, windup = .8, cd = 2.8, radius = .5, height = 1.3, xp = 22, scale = 1.0},
	"e": {model = "husk", name = "Elder Husk", hp = 1900.0, atk = 120.0, def = 60.0, speed = 2.3, reach = 4.0, windup = 1.05, cd = 2.8, radius = 1.2, height = 3.0, xp = 160, scale = 1.75},
}
const WAKE := 48.0
const SIGHT := 14.0
const LEASH := 24.0

enum { IDLE, CHASE, WINDUP, RECOVER, RETURN, DEAD }

var kind := "p"
var d: Dictionary
var world: Node
var home := Vector3.ZERO
var hp := 1.0
var aura := 0
var aura_t := 0.0
var stun := 0.0
var state := IDLE
var radius := .5
var shown := 0.0 # seconds the health bar stays up

var _t := 0.0
var _st := 0.0
var _cd := 1.0
var _yaw := 0.0
var _knock := Vector3.ZERO
var _model: Node3D
var _mesh: MeshInstance3D
var _skel: Skeleton3D
var _blob: MeshInstance3D
var _flash := 0.0
var _flash_mat: Material
var _wander := Vector3.ZERO
var _squash := 1.0
var _hop := 0.0
var _aura_mark: MeshInstance3D

func setup(w: Node, k: String, pos: Vector3) -> void:
	world = w; kind = k; d = KINDS[k]; home = pos
	hp = d.hp; radius = d.radius
	collision_layer = 4; collision_mask = 1 | 4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = radius * .8; cap.height = maxf(d.height, radius * 1.7)
	cs.shape = cap; cs.position.y = cap.height * .5
	add_child(cs)
	_model = Node3D.new(); add_child(_model)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = load("res://assets/models/%s.res" % d.model)
	if d.model == "husk":
		_skel = Rig.build(Rig.HUSK); _model.add_child(_skel)
		_mesh.skin = Rig.skin(Rig.HUSK); _skel.add_child(_mesh); _mesh.skeleton = NodePath("..")
	else: _model.add_child(_mesh)
	_model.scale = Vector3.ONE * d.scale
	_flash_mat = load("res://assets/materials/flash.tres")
	_blob = MeshInstance3D.new(); _blob.mesh = load("res://assets/models/blob.res"); _blob.scale = Vector3.ONE * radius * 3.0
	_blob.position.y = .06; add_child(_blob)
	_aura_mark = MeshInstance3D.new(); _aura_mark.mesh = load("res://assets/models/orb.res"); _aura_mark.scale = Vector3.ONE * .1
	_aura_mark.position.y = d.height + .55; _aura_mark.visible = false; add_child(_aura_mark)
	_yaw = randf() * TAU; _t = randf() * 9.0
	position = pos

func alive() -> bool: return state != DEAD
func center() -> Vector3: return global_position + Vector3(0, d.height * .55, 0)

func _set_state(s: int) -> void:
	state = s; _st = 0.0

func tick(dt: float) -> void:
	_t += dt; _st += dt; _cd -= dt
	shown = maxf(0, shown - dt)
	stun = maxf(0, stun - dt)
	if aura_t > 0:
		aura_t -= dt
		if aura_t <= 0: _set_aura(0)
	if _flash > 0:
		_flash -= dt
		if _flash <= 0: _mesh.material_override = null
	if state == DEAD:
		_model.scale = _model.scale.lerp(Vector3(1.3, .02, 1.3) * d.scale, 1 - exp(-9 * dt))
		if _st > .5: visible = false
		return
	var pl = world.player
	var to: Vector3 = pl.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	var want := Vector3.ZERO
	var fromhome := Vector2(global_position.x - home.x, global_position.z - home.z).length()
	match state:
		IDLE:
			if _st > 3.0:
				_st = 0.0
				_wander = home + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			var w := _wander - global_position; w.y = 0
			if _wander != Vector3.ZERO and w.length() > .6: want = w.normalized() * d.speed * .4
			if dist < SIGHT and absf(to.y) < 7.0 and not pl.is_down():
				_set_state(CHASE)
				Fx.text(global_position + Vector3(0, d.height + .4, 0), "!", Color("ffd34f"), 70)
				world.alert(self)
		CHASE:
			if fromhome > LEASH or dist > SIGHT * 1.9 or pl.is_down(): _set_state(RETURN)
			else:
				var hold: float = d.reach * (.8 if kind != "w" else .75)
				if dist > hold: want = flat.normalized() * d.speed
				elif kind == "w" and dist < 5.0: want = -flat.normalized() * d.speed
				_yaw = lerp_angle(_yaw, atan2(flat.x, flat.z), 1 - exp(-7 * dt))
				if dist < d.reach and absf(to.y) < 3.5 and _cd <= 0 and stun <= 0: _set_state(WINDUP)
		WINDUP:
			if _st < d.windup * .6: _yaw = lerp_angle(_yaw, atan2(flat.x, flat.z), 1 - exp(-6 * dt))
			if stun > 0: _set_state(CHASE)
			elif _st >= d.windup:
				_strike(dist, flat)
				_cd = d.cd * randf_range(.85, 1.2)
				_set_state(RECOVER)
		RECOVER:
			if _st > .55: _set_state(CHASE)
		RETURN:
			var w := home - global_position; w.y = 0
			want = w.normalized() * d.speed * 1.6
			hp = minf(d.hp, hp + d.hp * .25 * dt)
			if w.length() < 1.5: _set_state(IDLE)
	if stun > 0: want = Vector3.ZERO
	if want.length() > .1: _yaw = lerp_angle(_yaw, atan2(want.x, want.z), 1 - exp(-6 * dt)) if state != CHASE else _yaw
	_knock = _knock.lerp(Vector3.ZERO, 1 - exp(-6 * dt))
	# keep enemies out of water
	var nxt := global_position + want * .5
	if world.height(nxt.x, nxt.z) < .3: want = Vector3.ZERO
	velocity.x = want.x + _knock.x; velocity.z = want.z + _knock.z
	velocity.y = velocity.y - 20 * dt if not is_on_floor() else -1.0
	move_and_slide()
	_animate(dt, want.length())

func _strike(dist: float, flat: Vector3) -> void:
	var pl = world.player
	var fw := Vector3(sin(_yaw), 0, cos(_yaw))
	match kind:
		"p":
			_knock = fw * 9.0; _hop = 1.0
			if dist < d.reach + .5 and fw.dot(flat.normalized()) > .3: pl.take_hit(d.atk, global_position)
			Sfx.play("hop", -6)
		"h", "e":
			var r: float = d.reach + .3
			var at := global_position + fw * radius * 1.4
			Fx.spawn("ring", "flame", at + Vector3(0, .15, 0), .4, r, .45)
			Fx.bump(.25 if kind == "h" else .45)
			Sfx.play("slam", -2)
			if at.distance_to(pl.global_position) < r: pl.take_hit(d.atk, global_position, 1.0)
		"w":
			var from := center() + fw * .5
			Projectile.fire(world, from, pl.global_position + Vector3(0, .8, 0) - from, 11.0, Elements.EMBER, d.atk, false)
			Sfx.play("cast", -6)

func _animate(dt: float, spd: float) -> void:
	_model.rotation.y = _yaw + (sin(_t * 40) * .06 if stun > 0 else 0.0)
	var wind := clampf(_st / d.windup, 0, 1) if state == WINDUP else 0.0
	if kind == "p":
		_hop = maxf(0, _hop - dt * 2.0)
		var step := absf(sin(_t * 7.0)) if spd > .1 else 0.0
		_model.position.y = step * .28 + sin(_hop * PI) * .5
		var sq := 1.0 - wind * .35 + step * .12 - (1 - step) * (.1 if spd > .1 else 0.0) + sin(_t * 3) * .02
		_model.scale = Vector3(1 + (1 - sq) * .5, sq, 1 + (1 - sq) * .5)
	elif kind == "w":
		_model.position.y = .35 + sin(_t * 2.2) * .12
		_model.rotation.x = -wind * .4
		_model.scale = Vector3.ONE * (1.0 + wind * .15)
	else:
		var s := sin(_t * 5.5) * clampf(spd, 0, 1)
		var arm := -2.7 * smoothstep(0, .8, wind)
		if state == RECOVER: arm = lerpf(-.9, 0.0, clampf(_st / .5, 0, 1))
		var b := sin(_t * 1.8) * .03
		_skel.set_bone_pose_rotation(Rig.H_BODY, Quaternion.from_euler(Vector3(b - wind * .25 + (.35 if state == RECOVER and _st < .3 else 0.0), s * .1, s * .06)))
		_skel.set_bone_pose_rotation(Rig.H_ARM_L, Quaternion.from_euler(Vector3(arm + s * .4, 0, .08 + b)))
		_skel.set_bone_pose_rotation(Rig.H_ARM_R, Quaternion.from_euler(Vector3(arm - s * .4, 0, -.08 - b)))
		_skel.set_bone_pose_rotation(Rig.H_LEG_L, Quaternion.from_euler(Vector3(-s * .5, 0, 0)))
		_skel.set_bone_pose_rotation(Rig.H_LEG_R, Quaternion.from_euler(Vector3(s * .5, 0, 0)))
		_skel.set_bone_pose_rotation(Rig.H_HEAD, Quaternion.from_euler(Vector3(0, sin(_t * .7) * .25, 0)))

func _set_aura(e: int) -> void:
	aura = e
	aura_t = Elements.AURA_TIME if e != 0 else 0.0
	_aura_mark.visible = e != 0
	if e != 0: _aura_mark.material_override = load("res://assets/materials/orb_%s.tres" % Elements.FX[e])

## attack: attacker's power times the move's multiplier.
func take_hit(attack: float, element: int, from: Vector3, knock := 3.0, chained := false) -> int:
	if state == DEAD: return 0
	var r := Elements.react(aura, element)
	if element != 0: _set_aura(r.aura)
	var crit := randf() < .12
	var dmg := Elements.damage(attack * r.mult * (1.6 if crit else 1.0), 1.0, d.def)
	hp -= dmg
	shown = 5.0
	_flash = .08; _mesh.material_override = _flash_mat
	var dir := global_position - from; dir.y = 0
	_knock = dir.normalized() * knock * (1.0 if kind in ["p", "w"] else .3)
	Fx.text(center() + Vector3(0, d.height * .35, 0), str(dmg) + ("!" if crit else ""), Elements.COLORS[element], 58 if crit else 44)
	Fx.spawn("burst", Elements.FX[element], center(), .3, 1.1 * maxf(1, d.scale), .28, randf() * TAU)
	Sfx.play("hit", -4, randf_range(.9, 1.15))
	if r.reaction != "" and not chained: _reaction(r.reaction, attack)
	if state == IDLE or state == RETURN:
		_set_state(CHASE)
		world.alert(self)
	if hp <= 0: _die()
	return dmg

func _reaction(name: String, attack: float) -> void:
	Fx.text(center() + Vector3(0, d.height * .8, 0), name, Color("fff0b0"), 52)
	world.reactions[name] = world.reactions.get(name, 0) + 1
	match name:
		"Steamburst":
			Fx.spawn("ring", "tide", global_position + Vector3(0, .3, 0), .3, 2.6, .5)
			Fx.spawn("burst", "flame", center(), .5, 2.2, .4)
			Sfx.play("steam")
		"Overblast":
			Fx.spawn("ring", "flame", global_position + Vector3(0, .3, 0), .4, 4.2, .5)
			Fx.spawn("burst", "storm", center(), .6, 3.0, .45)
			Fx.bump(.35); Sfx.play("boom")
			for e in world.active_enemies.duplicate():
				if e.alive() and e.global_position.distance_to(global_position) < 4.2: e.take_hit(attack * .6, 0, global_position + Vector3(.01, 0, 0), 9.0, true)
		"Chainshock":
			Sfx.play("zap")
			stun = maxf(stun, 1.6)
			var n := 0
			for e in world.active_enemies.duplicate():
				if e != self and e.alive() and n < 3 and e.global_position.distance_to(global_position) < 7.0:
					var a: Vector3 = e.center() - center()
					Fx.spawn("bolt", "storm", center(), Vector3(2, a.length(), 2), Vector3(3, a.length(), 3), .25, atan2(a.x, a.z), PI / 2 - asin(clampf(a.normalized().y, -1, 1)))
					e.stun = maxf(e.stun, 1.2)
					e.take_hit(attack * .55, 0, global_position, 1.0, true)
					n += 1

func _die() -> void:
	_set_state(DEAD)
	collision_layer = 0; collision_mask = 0
	_aura_mark.visible = false; _blob.visible = false
	Fx.spawn("ring", "prism", global_position + Vector3(0, .2, 0), .3, 2.0, .6)
	Fx.spawn("burst", "prism", center(), .4, 2.0, .5)
	Sfx.play("defeat", -3)
	world.enemy_down(self)
