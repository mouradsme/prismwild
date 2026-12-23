class_name Fx extends Node3D
## Pooled effects and floating numbers. Colours come from cycling palette ranges, so effects shimmer for free.

const KINDS := ["arc", "ring", "disc", "burst", "bolt", "column"]
const POOL := 26
const TEXTS := 14

static var me: Fx

var _items := []
var _next := 0
var _texts := []
var _tnext := 0
var _mesh := {}
var shake := 0.0
var _keep := [] # holds resources that are fetched by name later, so no fight waits on the disk

func _ready() -> void:
	me = self
	for e in Elements.FX: _keep.append(load("res://assets/materials/orb_%s.tres" % e))
	for m in ["flash", "blob", "updraft"]: _keep.append(load("res://assets/materials/%s.tres" % m))
	for m in ["puffling", "husk", "wisp", "orb", "blob"]: _keep.append(load("res://assets/models/%s.res" % m))
	for k in KINDS: _mesh[k] = load("res://assets/models/fx_%s.res" % k)
	_mesh["orb"] = load("res://assets/models/orb.res")
	for i in POOL:
		var mi := MeshInstance3D.new()
		mi.material_override = load("res://assets/materials/fx_flame.tres").duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_items.append({n = mi, t = 0.0, life = 0.0, s0 = Vector3.ONE, s1 = Vector3.ONE, vel = Vector3.ZERO, spin = 0.0, follow = null})
	for i in TEXTS:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = true
		l.font_size = 64
		l.outline_size = 14
		l.outline_modulate = Color(.08, .06, .16, .9)
		l.visible = false
		add_child(l)
		_texts.append({n = l, t = 0.0, life = 1.0, vel = Vector3.ZERO})

static func spawn(kind: String, range_name: String, pos: Vector3, s0, s1, life: float, yaw := 0.0, tilt := 0.0, vel := Vector3.ZERO, spin := 0.0, follow: Node3D = null) -> void:
	if me == null or not is_instance_valid(me): return
	var it: Dictionary = me._items[me._next]
	me._next = (me._next + 1) % POOL
	var n: MeshInstance3D = it.n
	n.mesh = me._mesh[kind]
	n.material_override.set_shader_parameter("first", Pal.CYCLES[range_name][0])
	n.material_override.set_shader_parameter("fade", 1.0)
	it.t = 0.0; it.life = life
	it.s0 = s0 if s0 is Vector3 else Vector3.ONE * s0
	it.s1 = s1 if s1 is Vector3 else Vector3.ONE * s1
	it.vel = vel; it.spin = spin; it.follow = follow
	n.global_position = pos
	n.rotation = Vector3(tilt, yaw, 0)
	n.scale = it.s0
	n.visible = true

static func text(pos: Vector3, msg: String, color: Color, size := 44) -> void:
	if me == null or not is_instance_valid(me): return
	var it: Dictionary = me._texts[me._tnext]
	me._tnext = (me._tnext + 1) % TEXTS
	var l: Label3D = it.n
	l.text = msg; l.modulate = color; l.pixel_size = .0011 * size / 64.0
	l.global_position = pos + Vector3(randf_range(-.35, .35), randf_range(0, .3), randf_range(-.35, .35))
	it.t = 0.0; it.life = .9; it.vel = Vector3(0, 1.6, 0)
	l.visible = true

static func bump(amount: float) -> void:
	if me and is_instance_valid(me): me.shake = maxf(me.shake, amount)

func _process(dt: float) -> void:
	shake = maxf(0, shake - dt * 1.6)
	for it in _items:
		if not it.n.visible: continue
		it.t += dt
		var u: float = it.t / it.life
		if u >= 1.0:
			it.n.visible = false
			continue
		var e := 1.0 - pow(1.0 - u, 3.0)
		it.n.scale = (it.s0 as Vector3).lerp(it.s1, e)
		it.n.global_position += it.vel * dt
		if it.follow != null and is_instance_valid(it.follow): it.n.global_position = it.follow.global_position + Vector3(0, .1, 0)
		it.n.rotation.y += it.spin * dt
		it.n.material_override.set_shader_parameter("fade", 1.0 - u * u)
	for it in _texts:
		if not it.n.visible: continue
		it.t += dt
		var u: float = it.t / it.life
		it.n.global_position += it.vel * dt * (1.0 - u)
		it.n.modulate.a = 1.0 - smoothstep(.6, 1.0, u)
		it.n.outline_modulate.a = it.n.modulate.a * .9
		if u >= 1.0: it.n.visible = false
