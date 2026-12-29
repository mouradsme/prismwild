extends Node
## Plays scripted moments in the real scene and saves screenshots. Args: moment names.
var w: Node
func _ready() -> void:
	Game.save_path = "user://test_save.json"
	Game.adaptive = false; Game.fps_cap = 60
	for a in OS.get_cmdline_user_args(): if a.begins_with("q"): Game.quality = int(a.substr(1))
	w = load("res://scenes/main.tscn").instantiate(); add_child(w)
	Game.apply()
	Palette.day_speed = 0
	DirAccess.make_dir_recursive_absolute("res://shots")
	await wait(.6)
	for a in OS.get_cmdline_user_args():
		if has_method("m_" + a): await call("m_" + a)
	get_tree().quit()
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void:
	await get_tree().process_frame; await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
	print("%s draws=%d prims=%d fps=%d" % [n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second()])
func go(p: Vector2, yaw: float, pitch := -.2, dy := .1) -> void:
	if not w.playing: w.set("autopilot", true); w.start(true); w.hud._show("play")
	w.player.teleport(w.ground(p, dy)); w.player.yaw = yaw + PI; w.cam_yaw = yaw; w.cam_pitch = pitch; w._pivot = w.player.global_position + Vector3(0, 1.4, 0)
func m_title() -> void: await wait(1.0); await snap("title")
func m_create() -> void: w.hud._show("create"); await wait(.8); await snap("create"); w.hud._set_part("hair", 4); w.hud._set_part("hair_col", 5); w.hud._set_part("outfit", 3); w.hud._set_part("eyes", 3); await wait(.4); await snap("create2"); w.hud.back(); await wait(.2)
func m_spawn() -> void: go(Vector2(0, 66), 0); await wait(1.5); await snap("spawn")
func m_lake() -> void: go(Vector2(8, 20), 0, -.05); await wait(1.0); await snap("lake")
func m_volcano() -> void: go(Vector2(-44, 30), .9, -.02); await wait(1.0); await snap("volcano")
func m_forest() -> void: go(Vector2(48, 50), -2.4); await wait(1.0); await snap("forest")
func m_ruins() -> void: go(Vector2(60, -12), -.9, -.1); await wait(1.0); await snap("ruins")
func m_top() -> void: go(Vector2(6, -34), PI, -.35); await wait(1.0); await snap("top")
func m_night() -> void: Palette.hour = 22.5; go(Vector2(8, 26), 0, .08); await wait(1.0); await snap("night"); Palette.hour = 9
func m_dusk() -> void: Palette.hour = 18.3; go(Vector2(20, 40), -.7, -.05); await wait(1.0); await snap("dusk"); Palette.hour = 9
func m_bridge() -> void: go(Vector2(38, 26), -.45, -.2); await wait(1.0); await snap("bridge")
func m_wall() -> void:
	go(Vector2(-10, -18), 0, .15); w.player.in_move = Vector2(0, 1); await wait(2.2); await snap("wall"); w.player.in_move = Vector2.ZERO
func m_swim() -> void:
	go(Vector2(8, 16), 0, -.3); w.player.in_move = Vector2(0, 1); await wait(3.0); await snap("swim"); w.player.in_move = Vector2.ZERO
func m_shore() -> void: go(Vector2(-10, 104), PI, -.3); await wait(1.0); await snap("shore")
func m_elite() -> void: go(Vector2(-6, -38), 0, -.25); await wait(1.1); await snap("elite")
func m_run() -> void: go(Vector2(0, 58), 2.4, -.15); w.cam_dist = 3.4; w.player.in_move = Vector2(0, -1); await wait(.8); await snap("run"); w.player.in_move = Vector2.ZERO; w.cam_dist = 5.4
func m_perf() -> void:
	# standing views, then a fight, measured over whole seconds with no screenshots
	for q in [["spawn", Vector2(0, 66), 0.0], ["plateau edge", Vector2(6, -34), PI], ["forest", Vector2(48, 50), -2.4], ["camp", Vector2(-30, 42), 0.0]]:
		go(q[1], q[2]); await wait(1.0)
		for k in 3: w.player.party[k].energy = 60
		if q[0] == "camp": w.player.in_attack = true; w.player.press_burst()
		var f := Engine.get_frames_drawn(); var t := Time.get_ticks_usec(); var worst := 0.0; var last := t
		while Time.get_ticks_usec() - t < 3_000_000:
			await get_tree().process_frame; var n := Time.get_ticks_usec(); worst = maxf(worst, n - last)
			if n - last > 60000: print("HITCH %d ms at %.2f s, enemies %d" % [(n - last) / 1000, (n - t) / 1e6, w.active_enemies.size()])
			last = n
		print("PERF q%d %-13s %.1f fps  worst %.0f ms  cpu %.1f ms  physics %.1f ms  draws %d  tris %d" % [Game.quality, q[0], (Engine.get_frames_drawn() - f) / 3.0, worst / 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	w.player.in_attack = false
func m_nohud() -> void: go(Vector2(0, 66), 0); w.hud.visible = false; await wait(.6); print("draws without HUD ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)); w.hud.visible = true
func m_uncap() -> void: Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); await wait(.1)
func m_glide() -> void:
	go(Vector2(6, -30), PI, -.25); await wait(.3)
	w.player.global_position = Vector3(8, 26, -14); w.player.state = Player.S.AIR; w.player.in_move = Vector2(0, 1); await wait(.2); w.player.press_jump(); await wait(1.0); await snap("glide")
func m_climb() -> void:
	go(Vector2(30, -20), .25, .1); w.player.in_move = Vector2(0, 1); await wait(2.6); await snap("climb"); w.player.in_move = Vector2.ZERO
func m_fight() -> void:
	Game.touch_ui = true
	go(Vector2(-30, 42), 0, -.3); await wait(.8); w.player.press_attack(); await wait(.25); await snap("fight1")
	w.player.party[0].energy = 60; w.player.party[1].energy = 60; w.player.party[2].energy = 60
	w.player.press_skill(); await wait(.25); await snap("fight2"); await wait(.8)
	w.player.switch_to(1); await wait(.3); w.player.press_burst(); await wait(.3); await snap("fight3"); await wait(.9)
	w.player.switch_to(2); await wait(.3); w.player.press_burst(); await wait(.7); await snap("fight4")
func m_pause() -> void: go(Vector2(0, 66), 0); await wait(.4); w.hud._show("pause"); await wait_p(); await snap("pause"); w.hud._show("settings"); await wait_p(); await snap("settings"); w.hud._show("map"); await wait_p(); await snap("map"); w.hud._show("play")
func wait_p() -> void:
	for i in 6: await get_tree().process_frame

func m_tour() -> void:
	# for --write-movie: a short look at cycling, movement and combat
	Game.touch_ui = false; w.hud._hint_t = 0
	go(Vector2(8, 15), 0, -.12); await wait(2.6)
	Palette.day_speed = 4.5; go(Vector2(-44, 30), .9, 0); await wait(2.6); Palette.day_speed = 0; Palette.hour = 9
	go(Vector2(-10, -18), 0, .1); w.player.in_move = Vector2(0, 1); await wait(3.4)
	go(Vector2(6, -30), PI, -.25); w.player.global_position = Vector3(8, 27, -16); w._pivot = w.player.global_position; w.player.state = Player.S.AIR; w.player.in_move = Vector2(0, 1); await wait(.15); w.player.press_jump(); await wait(3.0)
	w.player.in_move = Vector2.ZERO
	go(Vector2(-30, 42), 0, -.3)
	for k in 3: w.player.party[k].energy = 60
	w.player.in_attack = true; await wait(1.6); w.player.in_attack = false; w.player.press_skill(); await wait(.9)
	w.player.switch_to(1); await wait(.4); w.player.press_burst(); await wait(1.6)
	go(Vector2(-6, -38), 0, -.2); await wait(.8); w.player.switch_to(2); await wait(.4); w.player.gain_energy(60); w.player.press_burst(); await wait(.7); w.player.press_skill(); await wait(1.8)
