class_name Puppet extends Node3D
## Skinned mesh (two for the player's own hero: body and hair) plus procedural animation. Poses are Euler angles per bone, blended each frame.


var skel: Skeleton3D
var mesh: MeshInstance3D
var hair: MeshInstance3D # only on the player's own hero
var state := "idle"      # idle, run, sprint, air, glide, climb, swim
var speed := 0.0         # metres per second, drives the stride
var move := Vector2.ZERO # climb direction
var action := ""
var action_t := 0.0
var action_len := 1.0
var armed := 0.0         # seconds the weapon stays visible
var lean := 0.0

var _phase := 0.0
var _pose := []
var _hip := Vector3.ZERO
var _t := 0.0
var _blink := 2.0
var _weapon := 0.0
var _rest_hip := Vector3.ZERO
var _glider: MeshInstance3D

## Attack keyframes: [time 0..1, {bone: euler}]
static var ACTIONS := {
	"slash_r": [[0.0, {Rig.CHEST: Vector3(0, -.9, 0), Rig.ARM_R: Vector3(-1.2, 0, -1.5), Rig.FORE_R: Vector3(-.9, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(-.4, 0, .5)}],
		[.38, {Rig.CHEST: Vector3(.15, .8, 0), Rig.ARM_R: Vector3(-1.5, .9, .3), Rig.FORE_R: Vector3(-.1, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(.6, 0, .7)}],
		[.7, {Rig.CHEST: Vector3(.1, 1.0, 0), Rig.ARM_R: Vector3(-1.2, 1.2, .5), Rig.FORE_R: Vector3(-.2, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(.6, 0, .6)}]],
	"slash_l": [[0.0, {Rig.CHEST: Vector3(.1, .9, 0), Rig.ARM_R: Vector3(-1.3, 1.3, .4), Rig.FORE_R: Vector3(-.6, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0)}],
		[.38, {Rig.CHEST: Vector3(0, -.8, 0), Rig.ARM_R: Vector3(-1.5, -.6, -.6), Rig.FORE_R: Vector3(-.1, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(-.6, 0, .5)}],
		[.7, {Rig.CHEST: Vector3(0, -1.0, 0), Rig.ARM_R: Vector3(-1.2, -.9, -.9), Rig.FORE_R: Vector3(-.2, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(-.5, 0, .5)}]],
	"overhead": [[0.0, {Rig.CHEST: Vector3(-.35, -.2, 0), Rig.ARM_R: Vector3(-2.9, 0, -.1), Rig.FORE_R: Vector3(-.8, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(-2.7, 0, .1), Rig.FORE_L: Vector3(-.7, 0, 0)}],
		[.4, {Rig.CHEST: Vector3(.7, 0, 0), Rig.ARM_R: Vector3(-1.0, .2, .1), Rig.FORE_R: Vector3(0, 0, 0), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(-1.0, -.3, -.1), Rig.LEG_L: Vector3(-.9, 0, 0), Rig.SHIN_L: Vector3(.9, 0, 0), Rig.LEG_R: Vector3(.5, 0, 0)}],
		[.75, {Rig.CHEST: Vector3(.6, 0, 0), Rig.ARM_R: Vector3(-.8, .2, .1), Rig.WEAPON: Vector3(1.0, 0, 0), Rig.ARM_L: Vector3(-.8, -.3, -.1), Rig.LEG_L: Vector3(-.9, 0, 0), Rig.SHIN_L: Vector3(.9, 0, 0), Rig.LEG_R: Vector3(.5, 0, 0)}]],
	"thrust": [[0.0, {Rig.CHEST: Vector3(0, -.8, 0), Rig.ARM_R: Vector3(.6, 0, -.3), Rig.FORE_R: Vector3(-1.5, 0, 0), Rig.ARM_L: Vector3(-1.2, 0, .1)}],
		[.35, {Rig.CHEST: Vector3(.25, .7, 0), Rig.ARM_R: Vector3(-1.5, .1, 0), Rig.FORE_R: Vector3(-.05, 0, 0), Rig.ARM_L: Vector3(.5, 0, .4), Rig.WEAPON: Vector3(1.35, 0, 0), Rig.LEG_L: Vector3(-.7, 0, 0), Rig.SHIN_L: Vector3(.6, 0, 0), Rig.LEG_R: Vector3(.5, 0, 0)}],
		[.65, {Rig.CHEST: Vector3(.2, .6, 0), Rig.ARM_R: Vector3(-1.4, .1, 0), Rig.ARM_L: Vector3(.4, 0, .4), Rig.WEAPON: Vector3(1.3, 0, 0), Rig.LEG_L: Vector3(-.6, 0, 0), Rig.SHIN_L: Vector3(.5, 0, 0), Rig.LEG_R: Vector3(.4, 0, 0)}]],
	"spin": [[0.0, {Rig.HIPS: Vector3(0, -.6, 0), Rig.ARM_R: Vector3(-1.5, 0, -.8)}],
		[.6, {Rig.HIPS: Vector3(0, 5.8, 0), Rig.ARM_R: Vector3(-1.4, 0, -1.2), Rig.WEAPON: Vector3(1.2, 0, 0), Rig.ARM_L: Vector3(-.4, 0, 1.2)}],
		[.8, {Rig.HIPS: Vector3(0, TAU, 0), Rig.ARM_R: Vector3(-1.2, 0, -1.0), Rig.WEAPON: Vector3(1.1, 0, 0), Rig.ARM_L: Vector3(-.3, 0, .9)}]],
	"cast_r": [[0.0, {Rig.CHEST: Vector3(0, -.6, 0), Rig.ARM_R: Vector3(-.6, 0, -.7), Rig.FORE_R: Vector3(-1.4, 0, 0)}],
		[.35, {Rig.CHEST: Vector3(.1, .5, 0), Rig.ARM_R: Vector3(-1.6, .2, 0), Rig.FORE_R: Vector3(-.1, 0, 0), Rig.WEAPON: Vector3(.5, 0, 0), Rig.ARM_L: Vector3(.3, 0, .6)}],
		[.7, {Rig.CHEST: Vector3(.05, .4, 0), Rig.ARM_R: Vector3(-1.4, .2, 0), Rig.WEAPON: Vector3(.4, 0, 0), Rig.ARM_L: Vector3(.3, 0, .5)}]],
	"cast_l": [[0.0, {Rig.CHEST: Vector3(0, .5, 0), Rig.ARM_L: Vector3(-.6, 0, .7), Rig.FORE_L: Vector3(-1.4, 0, 0), Rig.ARM_R: Vector3(-.4, 0, -.3)}],
		[.35, {Rig.CHEST: Vector3(.1, -.5, 0), Rig.ARM_L: Vector3(-1.6, -.2, 0), Rig.FORE_L: Vector3(-.1, 0, 0), Rig.ARM_R: Vector3(-.3, 0, -.6)}],
		[.7, {Rig.CHEST: Vector3(.05, -.4, 0), Rig.ARM_L: Vector3(-1.4, -.2, 0), Rig.ARM_R: Vector3(-.3, 0, -.5)}]],
	"raise": [[0.0, {Rig.CHEST: Vector3(.4, 0, 0), Rig.ARM_R: Vector3(-.5, 0, -.3), Rig.ARM_L: Vector3(-.5, 0, .3)}],
		[.4, {Rig.CHEST: Vector3(-.25, 0, 0), Rig.HEAD: Vector3(-.2, 0, 0), Rig.ARM_R: Vector3(-2.8, 0, -.3), Rig.WEAPON: Vector3(1.3, 0, 0), Rig.ARM_L: Vector3(-2.4, 0, .5)}],
		[.8, {Rig.CHEST: Vector3(-.15, 0, 0), Rig.ARM_R: Vector3(-2.6, 0, -.4), Rig.WEAPON: Vector3(1.3, 0, 0), Rig.ARM_L: Vector3(-2.2, 0, .6)}]],
	"dash": [[0.0, {Rig.CHEST: Vector3(.6, 0, 0), Rig.HEAD: Vector3(-.4, 0, 0), Rig.ARM_L: Vector3(1.0, 0, .3), Rig.ARM_R: Vector3(1.0, 0, -.3), Rig.LEG_L: Vector3(-1.1, 0, 0), Rig.SHIN_L: Vector3(1.0, 0, 0), Rig.LEG_R: Vector3(.8, 0, 0), Rig.SHIN_R: Vector3(.4, 0, 0), Rig.CAPE: Vector3(1.0, 0, 0)}]],
	"hurt": [[0.0, {Rig.CHEST: Vector3(-.45, .2, 0), Rig.HEAD: Vector3(-.3, 0, 0), Rig.ARM_L: Vector3(-.5, 0, .7), Rig.ARM_R: Vector3(-.5, 0, -.7)}]],
}

func setup(id: String) -> void:
	skel = Rig.build(Rig.HERO)
	add_child(skel)
	mesh = _part()
	if id == "mc":
		hair = _part()
		set_avatar(Game.avatar)
	else: mesh.mesh = load("res://assets/models/%s.res" % id)
	_glider = MeshInstance3D.new()
	_glider.mesh = load("res://assets/models/glider.res")
	_glider.position = Vector3(0, 1.35, -.12)
	_glider.scale = Vector3.ONE * .01
	_glider.visible = false
	add_child(_glider)
	_pose.resize(Rig.HERO.size())
	_pose.fill(Vector3.ZERO)
	_rest_hip = Rig.HERO[0][2]

func _part() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.skin = Rig.skin(Rig.HERO)
	skel.add_child(m)
	m.skeleton = NodePath("..")
	m.custom_aabb = AABB(Vector3(-1.2, -.2, -1.2), Vector3(2.4, 2.6, 2.4))
	return m

## Colours come from the palette; only build and hairstyle need a different mesh.
func set_avatar(a: Dictionary) -> void:
	if hair == null: return
	mesh.mesh = load("res://assets/models/mc_body_%s.res" % "ab"[a.build])
	hair.mesh = load("res://assets/models/mc_hair_%d.res" % a.hair)

func play(name: String, length: float) -> void:
	action = name
	action_t = 0.0
	action_len = length
	if name != "dash" and name != "hurt": armed = 4.0

func _process(dt: float) -> void:
	if not visible or skel == null: return
	_t += dt
	armed = maxf(0, armed - dt)
	var t := []
	t.resize(_pose.size()); t.fill(Vector3.ZERO)
	var hip := Vector3.ZERO
	var rate := 14.0
	match state:
		"run", "sprint":
			var f := 1.0 if state == "run" else 1.35
			_phase += dt * (3.6 + speed * 1.35)
			var s := sin(_phase); var c := cos(_phase)
			var a := clampf(speed / 5.0, .35, 1.0) * f
			t[Rig.LEG_L] = Vector3(-s * .85 * a - .1, 0, 0); t[Rig.LEG_R] = Vector3(s * .85 * a - .1, 0, 0)
			t[Rig.SHIN_L] = Vector3(maxf(0, .25 + c * .95) * a, 0, 0); t[Rig.SHIN_R] = Vector3(maxf(0, .25 - c * .95) * a, 0, 0)
			t[Rig.ARM_L] = Vector3(s * .8 * a, 0, .16); t[Rig.ARM_R] = Vector3(-s * .8 * a, 0, -.16)
			t[Rig.FORE_L] = Vector3(-.9 * a, 0, 0); t[Rig.FORE_R] = Vector3(-.9 * a, 0, 0)
			t[Rig.HIPS] = Vector3(.1 * a, s * .12 * a, -lean * .5)
			t[Rig.CHEST] = Vector3(.12 * f * a, -s * .25 * a, -lean * .4)
			t[Rig.HEAD] = Vector3(-.16 * a, s * .1 * a, lean * .4)
			hip.y = absf(c) * .05 * a - .03
			t[Rig.CAPE] = Vector3(.5 * a + sin(_t * 9) * .08, 0, 0); t[Rig.CAPE2] = Vector3(.3 * a + sin(_t * 9 - 1) * .14, 0, 0)
			t[Rig.TAIL] = Vector3(.35 * a + sin(_t * 8) * .08, s * .1, 0)
			rate = 22.0
		"air":
			t[Rig.LEG_L] = Vector3(-.7, 0, .05); t[Rig.SHIN_L] = Vector3(.9, 0, 0); t[Rig.LEG_R] = Vector3(.15, 0, -.05); t[Rig.SHIN_R] = Vector3(.5, 0, 0)
			t[Rig.ARM_L] = Vector3(-.3, 0, .9 + sin(_t * 12) * .1); t[Rig.ARM_R] = Vector3(-.3, 0, -.9 - sin(_t * 12) * .1)
			t[Rig.CHEST] = Vector3(.1, 0, 0); t[Rig.CAPE] = Vector3(.9, 0, 0); t[Rig.CAPE2] = Vector3(.4 + sin(_t * 14) * .2, 0, 0); t[Rig.TAIL] = Vector3(.8, 0, 0)
		"glide":
			t[Rig.HIPS] = Vector3(.55, 0, -lean); t[Rig.CHEST] = Vector3(.15, 0, 0); t[Rig.HEAD] = Vector3(-.5, 0, 0)
			t[Rig.ARM_L] = Vector3(-2.9, 0, .75); t[Rig.ARM_R] = Vector3(-2.9, 0, -.75)
			t[Rig.LEG_L] = Vector3(.25 + sin(_t * 3) * .1, 0, .05); t[Rig.LEG_R] = Vector3(.35 - sin(_t * 3) * .1, 0, -.05); t[Rig.SHIN_L] = Vector3(.3, 0, 0); t[Rig.SHIN_R] = Vector3(.4, 0, 0)
			t[Rig.CAPE] = Vector3(.5 + sin(_t * 8) * .15, 0, 0); t[Rig.CAPE2] = Vector3(sin(_t * 8 - 1) * .3, 0, 0); t[Rig.TAIL] = Vector3(.5, 0, 0)
			rate = 8.0
		"climb":
			var m := clampf(move.length(), 0, 1)
			_phase += dt * 7.5 * m
			var s := sin(_phase)
			t[Rig.ARM_L] = Vector3(-2.35 - s * .5, 0, .25); t[Rig.ARM_R] = Vector3(-2.35 + s * .5, 0, -.25)
			t[Rig.FORE_L] = Vector3(-.5 + s * .4, 0, 0); t[Rig.FORE_R] = Vector3(-.5 - s * .4, 0, 0)
			t[Rig.LEG_L] = Vector3(-1.0 + s * .4, 0, .35); t[Rig.LEG_R] = Vector3(-1.0 - s * .4, 0, -.35)
			t[Rig.SHIN_L] = Vector3(1.4 - s * .3, 0, 0); t[Rig.SHIN_R] = Vector3(1.4 + s * .3, 0, 0)
			t[Rig.HIPS] = Vector3(0, 0, move.x * .15 + s * .07); t[Rig.HEAD] = Vector3(-.35, 0, 0)
		"swim":
			_phase += dt * (2.0 + speed * 1.6)
			var s := sin(_phase); var f := clampf(speed / 3.0, 0, 1)
			t[Rig.HIPS] = Vector3(1.15 * f, 0, 0); t[Rig.HEAD] = Vector3(-.85 * f, 0, 0)
			t[Rig.ARM_L] = Vector3(-2.0 * f - .4 + s * .7, 0, .7 - s * .5); t[Rig.ARM_R] = Vector3(-2.0 * f - .4 + s * .7, 0, -.7 + s * .5)
			t[Rig.LEG_L] = Vector3(sin(_phase * 2) * .4, 0, .1); t[Rig.LEG_R] = Vector3(-sin(_phase * 2) * .4, 0, -.1)
			t[Rig.SHIN_L] = Vector3(.4, 0, 0); t[Rig.SHIN_R] = Vector3(.4, 0, 0)
			hip.y = .05 * s - .3 * (1.0 - f)
			rate = 8.0
		_:
			var b := sin(_t * 2.1)
			t[Rig.CHEST] = Vector3(b * .025, 0, 0); t[Rig.HEAD] = Vector3(-b * .02, sin(_t * .43) * .22, 0)
			t[Rig.ARM_L] = Vector3(.05, 0, .14 + b * .02); t[Rig.ARM_R] = Vector3(.05, 0, -.14 - b * .02)
			t[Rig.FORE_L] = Vector3(-.22, 0, 0); t[Rig.FORE_R] = Vector3(-.22, 0, 0)
			t[Rig.CAPE] = Vector3(.04 + sin(_t * 1.7) * .05, 0, 0); t[Rig.CAPE2] = Vector3(sin(_t * 1.7 - 1) * .07, 0, 0); t[Rig.TAIL] = Vector3(sin(_t * 1.6) * .05, 0, sin(_t * 1.1) * .05)
			t[Rig.LEG_L] = Vector3(-.04, .12, .05); t[Rig.LEG_R] = Vector3(.04, -.12, -.05)
			hip.y = b * .004 - .004
			if armed > 0:
				t[Rig.ARM_R] = Vector3(-.35, 0, -.3); t[Rig.FORE_R] = Vector3(-.7, 0, 0); t[Rig.WEAPON] = Vector3(.5, 0, 0)
				t[Rig.LEG_L] = Vector3(-.35, .1, .08); t[Rig.SHIN_L] = Vector3(.35, 0, 0); t[Rig.LEG_R] = Vector3(.25, -.2, -.08); t[Rig.SHIN_R] = Vector3(.2, 0, 0); hip.y = -.03
	if action != "":
		action_t += dt
		var u := action_t / action_len
		if u >= 1.0: action = ""
		else:
			var keys: Array = ACTIONS[action]
			var a: Array = keys[0]; var b: Array = keys[keys.size() - 1]
			for k in keys.size() - 1:
				if u >= keys[k][0] and u < keys[k + 1][0]:
					a = keys[k]; b = keys[k + 1]
					break
			if u >= keys[keys.size() - 1][0]: a = b
			var w: float = 1.0 if a == b else smoothstep(0, 1, (u - a[0]) / (b[0] - a[0]))
			var moving := state == "run" or state == "sprint"
			for bone in _pose.size():
				if (a[1] as Dictionary).has(bone) or (b[1] as Dictionary).has(bone):
					if moving and bone >= Rig.LEG_L and bone <= Rig.SHIN_R: continue
					t[bone] = (a[1].get(bone, Vector3.ZERO) as Vector3).lerp(b[1].get(bone, Vector3.ZERO), w)
			rate = 30.0
	var e := 1.0 - exp(-rate * dt)
	# a full spin must not unwind when it ends
	if _pose[Rig.HIPS].y > PI and action != "spin": _pose[Rig.HIPS].y -= TAU
	for k in _pose.size():
		_pose[k] = _pose[k].lerp(t[k], e)
		if k == Rig.EYES: continue
		skel.set_bone_pose_rotation(k, Quaternion.from_euler(_pose[k]))
	_hip = _hip.lerp(hip, e)
	skel.set_bone_pose_position(0, _rest_hip + _hip)
	_blink -= dt
	if _blink < 0: _blink = randf_range(2.0, 5.0)
	skel.set_bone_pose_scale(Rig.EYES, Vector3(1, .12 if _blink < .11 else 1.0, 1))
	_weapon = move_toward(_weapon, 1.0 if armed > 0 and state != "climb" and state != "glide" and state != "swim" else 0.0, dt * 7.0)
	skel.set_bone_pose_scale(Rig.WEAPON, Vector3.ONE * maxf(.001, _weapon))
	var gs := move_toward(_glider.scale.x, 1.0 if state == "glide" else .01, dt * 6.0)
	_glider.visible = gs > .02
	_glider.scale = Vector3.ONE * gs
	_glider.rotation = Vector3(.1 + sin(_t * 2.3) * .03, 0, -lean)
