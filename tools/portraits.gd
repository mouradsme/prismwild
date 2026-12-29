extends Node3D
## Renders hero portraits and the app icon from the baked models.
func _ready() -> void:
	Palette.hour = 10.0; Palette.day_speed = 0; Palette.refresh()
	Avatar.apply(Game.avatar)
	for id in ["mc", "nerin", "vesk"]: await _shot([id], "portrait_" + id, 256, Vector3(0.12, 1.5, 1.5), Vector3(0, 1.5, 0), 27)
	await _shot(["nerin", "mc", "vesk"], "icon", 512, Vector3(0, 1.5, 2.2), Vector3(0, 1.42, 0), 34)
	get_tree().quit()
func _shot(ids: Array, file: String, px: int, from: Vector3, at: Vector3, fov: float) -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(px, px); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	for k in ids.size():
		var p := Puppet.new(); vp.add_child(p); p.setup(ids[k])
		p.position = Vector3((k - (ids.size() - 1) * .5) * .5, 0, .28 if k == 1 else 0.0); p.rotation.y = .3 - .3 * k if ids.size() > 1 else .3
		p._blink = 3.0
	var sky := MeshInstance3D.new(); sky.mesh = load("res://assets/models/sky.res"); sky.scale = Vector3.ONE * 90; sky.rotation.y = 1; vp.add_child(sky)
	var c := Camera3D.new(); c.fov = fov; vp.add_child(c); c.look_at_from_position(from, at)
	for i in 6: await get_tree().process_frame
	vp.get_texture().get_image().save_png("res://assets/ui/%s.png" % file)
	vp.queue_free()
