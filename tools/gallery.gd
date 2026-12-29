extends Node3D
## Development viewer: renders baked models to shots/. Usage: gallery.tscn -- name[,name] [yaw] [hour] [dist] [height]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var names := a[0].split(",")
	var yaw := float(a[1]) if a.size() > 1 else 0.0
	Palette.hour = float(a[2]) if a.size() > 2 else 10.0
	Palette.day_speed = 0
	load("res://assets/materials/character.tres").next_pass = load("res://assets/materials/outline.tres")
	var dist := float(a[3]) if a.size() > 3 else 3.2
	var hh := float(a[4]) if a.size() > 4 else 0.85
	var step := dist * .42
	for k in names.size():
		for part in names[k].split("+"): # a+b overlays meshes, as the main character does
			var mi := MeshInstance3D.new(); mi.mesh = load("res://assets/models/%s.res" % part)
			mi.position.x = (k - (names.size() - 1) * .5) * step
			mi.rotation.y = deg_to_rad(yaw)
			add_child(mi)
	var sky := MeshInstance3D.new(); sky.mesh = load("res://assets/models/sky.res"); sky.scale = Vector3.ONE * 300; add_child(sky)
	if a.size() > 5:
		var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; add_child(we)
	var c := Camera3D.new(); c.fov = 35; c.far = 600; add_child(c)
	c.look_at_from_position(Vector3(0, hh + dist * .12, dist), Vector3(0, hh, 0))
	for i in 8: await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("res://shots")
	get_viewport().get_texture().get_image().save_png("res://shots/g_%s_%d.png" % [names[0].split("+")[0], int(yaw)])
	get_tree().quit()
