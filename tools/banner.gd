extends Node
## Renders the wide README banner: the three heroes standing on the real island.
##   Godot --path . res://tools/banner.tscn -- [x=20 z=40 yaw=-40 hour=18.3 out=docs/images/banner.png]
const OUT := Vector2i(1280, 480)
const SS := 2 # drawn this many times larger, then scaled down
var a := {x = "20", z = "40", yaw = "-40", hour = "18.3", out = "docs/images/banner.png"}

func _ready() -> void:
	for q in OS.get_cmdline_user_args():
		var kv := q.split("=", true, 1)
		if kv.size() == 2: a[kv[0]] = kv[1]
	Game.save_path = "user://test_save.json"; Game.adaptive = false; Game.quality = 2
	var w: Node = load("res://scenes/main.tscn").instantiate(); add_child(w)
	Game.apply(); Palette.day_speed = 0; Palette.hour = float(a.hour)
	w.set("autopilot", true); w.start(true); w.hud.visible = false
	var at := Vector2(float(a.x), float(a.z)); var yaw := deg_to_rad(float(a.yaw))
	var fwd := Vector2(-sin(yaw), -cos(yaw)); var side := Vector2(-fwd.y, fwd.x)
	w.player.teleport(w.ground(at, .1)); w.player.visible = false
	var vp := SubViewport.new(); vp.size = OUT * SS; vp.msaa_3d = Viewport.MSAA_4X; vp.world_3d = w.get_viewport().find_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var cam := Camera3D.new(); cam.fov = 40; cam.far = w.cam.far; vp.add_child(cam)
	var eye: Vector3 = w.ground(at - fwd * 3.9); eye.y = w.ground(at).y + 1.12; cam.look_at_from_position(eye, eye + Vector3(fwd.x, .15, fwd.y))
	for q in [["nerin", -1.55, .35, .35], ["mc", 0.0, 0.0, 0.0], ["vesk", 1.55, .35, -.35]]:
		var p := Puppet.new(); w.add_child(p); p.setup(q[0]); p.armed = 99.0
		p.position = w.ground(at + side * q[1] + fwd * q[2]); p.rotation.y = yaw + q[3]
	var top := Control.new(); top.scale = Vector2.ONE * SS; top.draw.connect(_title.bind(top, w.hud.bold)); vp.add_child(top)
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(OUT.x, OUT.y, Image.INTERPOLATE_LANCZOS)
	print("saved ", a.out, " ", error_string(img.save_png("res://" + a.out)))
	get_tree().quit()

func _title(c: Control, f: Font) -> void:
	var word := "PRISMWILD"; var size := 118; var gap := 8.0
	var x := (OUT.x - f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x - gap * (word.length() - 1)) / 2
	for k in word.length():
		c.draw_string_outline(f, Vector2(x, 128), word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 26, Color("1a1c3a"))
		c.draw_string(f, Vector2(x, 128), word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Palette.color(Pal.CYCLES.prism[0] + k % 8))
		x += f.get_string_size(word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
