class_name Projectile extends Node3D
## Simple moving orb. Checks distance to targets directly, no physics body.

var vel := Vector3.ZERO
var element := 0
var power := 0.0
var from_player := true
var target: Node3D
var life := 2.2
var world: Node

static func fire(w: Node, pos: Vector3, dir: Vector3, spd: float, elem: int, pow_: float, player: bool, tgt: Node3D = null) -> void:
	var p := Projectile.new()
	p.world = w; p.vel = dir.normalized() * spd; p.element = elem; p.power = pow_; p.from_player = player; p.target = tgt
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/models/orb.res")
	mi.material_override = load("res://assets/materials/orb_%s.tres" % Elements.FX[elem])
	mi.scale = Vector3.ONE * (.16 if player else .22)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	w.add_child(p)
	p.global_position = pos

func _physics_process(dt: float) -> void:
	life -= dt
	if from_player and target != null and is_instance_valid(target) and target.alive():
		var want: Vector3 = (target.center() - global_position).normalized() * vel.length()
		vel = vel.lerp(want, 1.0 - exp(-9.0 * dt))
	global_position += vel * dt
	var hit := life <= 0
	if from_player:
		for e in world.active_enemies:
			if e.alive() and global_position.distance_to(e.center()) < e.radius + .35:
				e.take_hit(power, element, global_position - vel.normalized(), 1.5)
				world.player.gain_energy(3)
				hit = true
				break
	else:
		var pl = world.player
		if global_position.distance_to(pl.global_position + Vector3(0, .8, 0)) < .65:
			pl.take_hit(power, global_position)
			hit = true
	if global_position.y < world.height(global_position.x, global_position.z): hit = true
	if hit:
		if life > 0: Fx.spawn("burst", Elements.FX[element], global_position, .2, .8, .3)
		queue_free()
