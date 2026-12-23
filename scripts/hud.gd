class_name Hud extends Control
## HUD, touch controls and menus. The HUD is drawn in one pass and redrawn 30 times a second.

const INK := Color(.07, .08, .17)
const PANEL := Color(.09, .1, .21, .72)
const BRASS := Color("e2b04a")
const CREAM := Color("fff4e0")

var world: Node
var font: Font
var bold: Font

var _stick_id := -1
var _stick_o := Vector2.ZERO
var _stick := Vector2.ZERO
var _look_id := -1
var _btn_touch := {} # touch index -> button name
var _pressed := {}   # button name -> true
var _btns := {}      # name -> [center, radius]
var _notice := ""
var _notice_t := 0.0
var _acc := 0.0
var _hp_lag := 1.0
var _hurt := 0.0
var _last_hp := 1.0
var _map: Texture2D
var _portraits := []
var _menu: Control
var _screen := "title" # title, play, pause, settings, map
var _back_to := "title"
var _big_map := false
var _hint_t := 14.0
var _map_rect := Rect2()
var _toggle_sprint := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	var fv := FontVariation.new(); fv.base_font = font; fv.variation_embolden = .7
	bold = fv
	_map = load("res://assets/ui/map.png")
	for h in Heroes.LIST: _portraits.append(load("res://assets/ui/portrait_%s.png" % h.id) if ResourceLoader.exists("res://assets/ui/portrait_%s.png" % h.id) else null)
	_show("title")

func notice(s: String) -> void:
	_notice = s; _notice_t = 3.2

# ------------------------------------------------------------ layout

func _insets() -> Vector2:
	# keep clear of notches and rounded corners
	if not OS.has_feature("mobile"): return Vector2(18, 18)
	var win := DisplayServer.window_get_size(); var safe := DisplayServer.get_display_safe_area()
	var k := size.x / maxf(1, win.x)
	return Vector2(maxf(26, safe.position.x * k + 8), maxf(26, (win.x - safe.end.x) * k + 8))

func _layout() -> void:
	var i := _insets(); var w := size.x - i.y; var h := size.y
	_btns = {
		attack = [Vector2(w - 118, h - 118), 66.0], jump = [Vector2(w - 48, h - 238), 42.0], dash = [Vector2(w - 262, h - 66), 42.0],
		skill = [Vector2(w - 238, h - 176), 46.0], burst = [Vector2(w - 146, h - 266), 50.0],
		hero0 = [Vector2(w - 40, 214), 34.0], hero1 = [Vector2(w - 40, 292), 34.0], hero2 = [Vector2(w - 40, 370), 34.0],
		pause = [Vector2(w - 28, 34), 26.0], map = [Vector2(i.x + 84, 88), 80.0],
		interact = [Vector2(size.x * .5 + 190, h * .5 + 60), 44.0],
	}

func _touch() -> bool: return Game.touch_ui

func _button_at(p: Vector2) -> String:
	for n in _btns:
		if n == "interact" and world.near.is_empty(): continue
		if p.distance_to(_btns[n][0]) < _btns[n][1] * 1.18: return n
	return ""

func _press(n: String) -> void:
	var pl: Player = world.player
	match n:
		"attack": pl.press_attack()
		"jump": pl.press_jump()
		"dash": pl.press_dash()
		"skill": pl.press_skill()
		"burst": pl.press_burst()
		"interact": world.interact()
		"hero0": pl.switch_to(0)
		"hero1": pl.switch_to(1)
		"hero2": pl.switch_to(2)
		"pause": _show("pause")
		"map": _show("map")

# ------------------------------------------------------------ input

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and not Game.touch_ui:
		Game.touch_ui = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif (e is InputEventKey or e is InputEventJoypadButton) and Game.touch_ui and not OS.has_feature("mobile"):
		Game.touch_ui = false
		if _screen == "play": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _screen == "map":
		var tap := Vector2.INF
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: tap = e.position
		if tap != Vector2.INF: _map_tap(tap); return
		if e.is_action_pressed("map") or e.is_action_pressed("pause"): _show("play"); get_viewport().set_input_as_handled()
		return
	if _screen != "play":
		if e.is_action_pressed("pause"): back()
		return
	if e is InputEventScreenTouch: _on_touch(e)
	elif e is InputEventScreenDrag: _on_drag(e)
	elif e.device == InputEvent.DEVICE_ID_EMULATION: return
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: world.look(e.relative * .0032)
	elif e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _touch(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; return
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: world.cam_dist = maxf(2.6, world.cam_dist - .5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: world.cam_dist = minf(9, world.cam_dist + .5)
		elif e.button_index == MOUSE_BUTTON_LEFT: _press("attack")
	else:
		for a in [["attack", "attack"], ["jump", "jump"], ["dash", "dash"], ["skill", "skill"], ["burst", "burst"], ["interact", "interact"], ["hero1", "hero0"], ["hero2", "hero1"], ["hero3", "hero2"], ["map", "map"], ["pause", "pause"]]:
			if e.is_action_pressed(a[0]) and not e.is_echo(): _press(a[1]); get_viewport().set_input_as_handled()

func _on_touch(e: InputEventScreenTouch) -> void:
	if e.pressed:
		var n := _button_at(e.position)
		if n != "":
			_btn_touch[e.index] = n; _pressed[n] = true; _press(n)
		elif e.position.x < size.x * .42 and _stick_id < 0:
			_stick_id = e.index; _stick = Vector2.ZERO
			_stick_o = Vector2(maxf(e.position.x, 100), clampf(e.position.y, 100, size.y - 90))
		elif _look_id < 0: _look_id = e.index
	else:
		if e.index == _stick_id: _stick_id = -1; _stick = Vector2.ZERO
		if e.index == _look_id: _look_id = -1
		if _btn_touch.has(e.index):
			_pressed.erase(_btn_touch[e.index]); _btn_touch.erase(e.index)

func _on_drag(e: InputEventScreenDrag) -> void:
	if e.index == _stick_id:
		var v := e.position - _stick_o
		if v.length() > 78: _stick_o += v - v.normalized() * 78; v = v.normalized() * 78
		_stick = v / 78.0
	elif e.index == _look_id or _btn_touch.get(e.index, "") == "attack": world.look(e.relative * .0052)

func _release_all() -> void:
	_stick_id = -1; _look_id = -1; _stick = Vector2.ZERO; _btn_touch.clear(); _pressed.clear()
	if world.player:
		world.player.in_move = Vector2.ZERO; world.player.in_attack = false; world.player.in_sprint = false

func _process(dt: float) -> void:
	_layout()
	_notice_t -= dt; _hint_t -= dt if _screen == "play" else 0.0
	_hurt = maxf(0, _hurt - dt * 1.8)
	if _screen == "play": _feed(dt)
	_acc += dt
	if _acc > .033: _acc = 0; queue_redraw()

func _feed(dt: float) -> void:
	var pl: Player = world.player
	if world.get("autopilot"): return
	var kb := Input.get_vector("left", "right", "back", "fwd")
	var st := Vector2(_stick.x, -_stick.y)
	if st.length() < .14: st = Vector2.ZERO
	pl.in_move = kb if kb.length() > .05 else st
	pl.in_attack = _pressed.has("attack") or (Input.is_action_pressed("attack") and not _touch())
	pl.in_sprint = Input.is_action_pressed("dash") or _pressed.has("dash")
	var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if r.length() > .18: world.look(r * dt * 2.8)
	var hp: float = pl.hero().hp / pl.max_hp()
	if hp < _last_hp - .01: _hurt = 1.0
	_last_hp = hp
	_hp_lag = maxf(hp, move_toward(_hp_lag, hp, dt * .5))

func back() -> void:
	match _screen:
		"play": _show("pause")
		"pause", "map": _show("play")
		"settings": _show(_back_to)
		"title": if OS.has_feature("mobile"): get_tree().quit()

# ------------------------------------------------------------ menus

func _show(s: String) -> void:
	if s == "settings": _back_to = _screen
	_screen = s
	if _menu: _menu.queue_free(); _menu = null
	_release_all()
	get_tree().paused = s in ["pause", "map"] or (s == "settings" and _back_to == "pause")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if s == "play" and not _touch() and DisplayServer.get_name() != "headless" and not world.get("autopilot") else Input.MOUSE_MODE_VISIBLE
	match s:
		"title": _title_menu()
		"pause": _pause_menu()
		"settings": _settings_menu()

func _style(bg: Color, border: Color, w := 2) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = bg; b.border_color = border
	b.set_border_width_all(w); b.set_corner_radius_all(12); b.set_content_margin_all(12); b.content_margin_left = 22; b.content_margin_right = 22
	return b

func _make_theme() -> Theme:
	var t := Theme.new(); t.default_font = font; t.default_font_size = 22
	t.set_stylebox("normal", "Button", _style(Color(.12, .14, .29, .92), Color(BRASS, .55)))
	t.set_stylebox("hover", "Button", _style(Color(.19, .22, .42, .96), BRASS))
	t.set_stylebox("pressed", "Button", _style(Color(.88, .69, .29), CREAM))
	t.set_stylebox("focus", "Button", _style(Color(0, 0, 0, 0), CREAM, 2))
	t.set_stylebox("disabled", "Button", _style(Color(.1, .11, .2, .6), Color(1, 1, 1, .12)))
	t.set_color("font_color", "Button", CREAM); t.set_color("font_pressed_color", "Button", INK); t.set_color("font_hover_color", "Button", CREAM)
	t.set_font("font", "Button", bold)
	t.set_color("font_color", "Label", CREAM)
	for q in [["slider", Color(.17, .19, .36)], ["grabber_area", BRASS], ["grabber_area_highlight", BRASS]]:
		var sb := StyleBoxFlat.new(); sb.bg_color = q[1]; sb.set_corner_radius_all(5); sb.content_margin_top = 5; sb.content_margin_bottom = 5
		t.set_stylebox(q[0], "HSlider", sb)
	t.set_stylebox("panel", "PanelContainer", _style(Color(.07, .08, .18, .93), Color(BRASS, .7)))
	return t

func _column(center: bool, w: float) -> VBoxContainer:
	_menu = Control.new(); _menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _menu.theme = _make_theme(); _menu.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_menu)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); v.custom_minimum_size.x = w
	if center:
		var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _menu.add_child(cc)
		var pc := PanelContainer.new(); cc.add_child(pc)
		var m := MarginContainer.new()
		for s in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 12)
		pc.add_child(m); m.add_child(v)
	else:
		_menu.add_child(v)
		v.anchor_left = 0; v.anchor_right = 0; v.anchor_top = 1; v.anchor_bottom = 1
		v.grow_vertical = GROW_DIRECTION_BEGIN
		v.offset_left = _insets().x + 52; v.offset_right = v.offset_left + w; v.offset_top = -56; v.offset_bottom = -56
	return v

func _btn(v: Control, label: String, f: Callable) -> Button:
	var b := Button.new(); b.text = label; b.custom_minimum_size.y = 58
	b.pressed.connect(func(): Sfx.play("ui", -6); f.call())
	v.add_child(b)
	return b

func _title_menu() -> void:
	var v := _column(false, 300)
	var first: Button
	if Game.has_save():
		first = _btn(v, "Continue", func(): world.start(false); _show("play"))
		var nb := Button.new()
		nb = _btn(v, "New journey", func(): pass)
		var armed := [false]
		nb.pressed.connect(func():
			if armed[0]: world.start(true); _show("play")
			else: armed[0] = true; nb.text = "Replace saved journey?")
	else: first = _btn(v, "Begin", func(): world.start(true); _show("play"))
	_btn(v, "Settings", func(): _show("settings"))
	if not OS.has_feature("mobile"): _btn(v, "Quit", func(): get_tree().quit())
	first.grab_focus()

func _pause_menu() -> void:
	var v := _column(true, 340)
	var l := Label.new(); l.text = "Paused"; l.add_theme_font_override("font", bold); l.add_theme_font_size_override("font_size", 34); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	_btn(v, "Resume", func(): _show("play")).grab_focus()
	_btn(v, "Map", func(): _show("map"))
	_btn(v, "Settings", func(): _show("settings"))
	_btn(v, "Save and quit to title", func():
		world.save(); get_tree().paused = false; get_tree().reload_current_scene())

func _row(v: Control, label: String, c: Control) -> void:
	var h := HBoxContainer.new(); h.custom_minimum_size.y = 50
	var l := Label.new(); l.text = label; l.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(l)
	c.custom_minimum_size.x = 300; c.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(c); v.add_child(h)

func _choice(v: Control, label: String, names: Array, cur: int, f: Callable) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6)
	var g := ButtonGroup.new()
	for k in names.size():
		var b := Button.new(); b.text = names[k]; b.toggle_mode = true; b.button_group = g; b.button_pressed = k == cur
		b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func(): Sfx.play("ui", -6); f.call(k); Game.store(); Game.apply())
		h.add_child(b)
	_row(v, label, h)

func _slider(v: Control, label: String, lo: float, hi: float, cur: float, f: Callable) -> void:
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = .05; s.value = cur; s.custom_minimum_size.y = 40
	s.value_changed.connect(func(x): f.call(x); Game.store())
	_row(v, label, s)

func _settings_menu() -> void:
	var v := _column(true, 620)
	v.add_theme_constant_override("separation", 4)
	var l := Label.new(); l.text = "Settings"; l.add_theme_font_override("font", bold); l.add_theme_font_size_override("font_size", 30); v.add_child(l)
	_choice(v, "Graphics", ["Low", "Medium", "High"], Game.quality, func(k): Game.quality = k)
	_choice(v, "Frame rate limit", ["30", "60"], 0 if Game.fps_cap == 30 else 1, func(k): Game.fps_cap = [30, 60][k])
	_choice(v, "Adaptive resolution", ["Off", "On"], int(Game.adaptive), func(k): Game.adaptive = k == 1)
	_choice(v, "Colour cycling", ["Off", "On"], int(Game.cycling), func(k): Game.cycling = k == 1)
	_slider(v, "Sound effects", 0, 1, Game.sound, func(x): Game.sound = x)
	_slider(v, "Music", 0, 1, Game.music, func(x): Game.music = x)
	_slider(v, "Camera sensitivity", .3, 2.5, Game.sensitivity, func(x): Game.sensitivity = x)
	_btn(v, "Back", func(): _show(_back_to)).grab_focus()

# ------------------------------------------------------------ drawing

func _text(p: Vector2, s: String, sz: int, c := CREAM, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, f: Font = null) -> void:
	if f == null: f = bold
	draw_string_outline(f, p, s, al, w, sz, 6, Color(INK, c.a * .85))
	draw_string(f, p, s, al, w, sz, c)

func _bar(r: Rect2, k: float, c: Color, lag := -1.0) -> void:
	draw_rect(r.grow(2), Color(INK, .8))
	if lag > k: draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(lag, 0, 1), r.size.y)), Color(1, .95, .8, .75))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y)), c)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y * .35)), Color(1, 1, 1, .22))

func _draw() -> void:
	if size.x < 10: return
	match _screen:
		"title": _draw_title()
		"play": _draw_play()
		"map": _draw_map()
		"pause", "settings":
			if _back_to == "title" and _screen == "settings": draw_rect(Rect2(Vector2.ZERO, size), Color(INK, .35))
			else: draw_rect(Rect2(Vector2.ZERO, size), Color(INK, .5))

func _draw_title() -> void:
	# soft dark edge under the menu, then the wordmark in a cycling range
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(620, 0), Vector2(620, size.y), Vector2(0, size.y)]), PackedColorArray([Color(INK, .6), Color(INK, 0), Color(INK, 0), Color(INK, .6)]))
	var x := _insets().x + 50; var y := size.y * .2 + 50
	var word := "PRISMWILD"; var px := x
	for k in word.length():
		var c := Palette.color(Pal.CYCLES.prism[0] + k % 8)
		draw_string_outline(bold, Vector2(px, y), word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 92, 16, INK)
		draw_string(bold, Vector2(px, y), word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 92, c)
		px += bold.get_string_size(word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x + 4
	_text(Vector2(x + 4, y + 40), "Working title. Foundation build %s" % ProjectSettings.get_setting("application/config/version"), 20, Color(CREAM, .85), HORIZONTAL_ALIGNMENT_LEFT, -1, font)

func _draw_play() -> void:
	var pl: Player = world.player
	if _hurt > 0:
		for k in 5: draw_rect(Rect2(Vector2.ONE * k * 9, size - Vector2.ONE * k * 18), Color(.9, .15, .15, _hurt * .16 * (1 - k / 5.0)), false, 9)
	_draw_enemy_bars()
	_draw_minimap()
	_draw_party(pl)
	_draw_vitals(pl)
	_draw_actions(pl)
	if _touch(): _draw_stick()
	if not world.near.is_empty(): _draw_interact()
	if _notice_t > 0:
		var a := clampf(_notice_t * 2, 0, 1) * clampf((3.2 - _notice_t) * 5, 0, 1)
		var w := bold.get_string_size(_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 56
		draw_rect(Rect2(size.x / 2 - w / 2, 96, w, 44), Color(INK, .7 * a))
		draw_rect(Rect2(size.x / 2 - w / 2, 138, w, 2), Color(BRASS, a))
		_text(Vector2(size.x / 2 - w / 2, 126), _notice, 24, Color(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER, w)
	if _hint_t > 0 and not _touch():
		_text(Vector2(0, size.y - 84), "WASD move   Mouse look   Click attack   Space jump, again to glide   Shift dash, hold to sprint   E skill   Q burst   1-3 switch   F use   M map", 16, Color(CREAM, clampf(_hint_t, 0, 1) * .9), HORIZONTAL_ALIGNMENT_CENTER, size.x, font)

func _draw_enemy_bars() -> void:
	var cam: Camera3D = world.cam
	for e in world.active_enemies:
		if not e.alive() or (e.shown <= 0 and e.state == Enemy.IDLE): continue
		var p: Vector3 = e.global_position + Vector3(0, e.d.height + .3, 0)
		if cam.is_position_behind(p) or cam.global_position.distance_to(p) > 30: continue
		var s := cam.unproject_position(p)
		var w := 120.0 if e.kind == "e" else 66.0
		_bar(Rect2(s.x - w / 2, s.y, w, 6), e.hp / e.d.hp, Color("ef5d5d"))
		if e.kind == "e": _text(Vector2(s.x - 100, s.y - 6), e.d.name, 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 200)

func _draw_minimap() -> void:
	var c: Vector2 = _btns.map[0]; var r := 74.0; var pl: Player = world.player
	var p := Vector2(pl.global_position.x, pl.global_position.z)
	var zoom := 46.0 # world metres from centre to rim
	var rot: float = world.cam_yaw
	draw_circle(c, r + 5, Color(INK, .85))
	var pts := PackedVector2Array(); var uvs := PackedVector2Array()
	for k in 32:
		var d := Vector2.from_angle(TAU * k / 32)
		pts.append(c + d * r)
		uvs.append((p + d.rotated(-rot) * zoom + Vector2(128, 128)) / 256.0)
	draw_colored_polygon(pts, Color.WHITE, uvs, _map)
	draw_arc(c, r + 2, 0, TAU, 48, BRASS, 3, true)
	var put := func(w: Vector2, clamp_: bool) -> Vector2:
		var v := (w - p).rotated(rot) / zoom * r
		if v.length() > r - 6: return c + v.normalized() * (r - 6) if clamp_ else Vector2.INF
		return c + v
	for w in world.waypoints:
		var q: Vector2 = put.call(Vector2(w.pos.x, w.pos.z), false)
		if q != Vector2.INF: _diamond(q, 7, Color("8af0e6") if w.on else Color(.7, .7, .75))
	for k in world.camps.size():
		if world.camps[k].cleared: continue
		var q: Vector2 = put.call(world.camps[k].pos, false)
		if q != Vector2.INF: draw_circle(q, 6, INK); draw_circle(q, 4.5, Color("ef5d5d"))
	for s in world.shards:
		var q: Vector2 = put.call(Vector2(s.pos.x, s.pos.z), false)
		if not s.taken and q != Vector2.INF: _diamond(q, 5, Color("ffb3e0"))
	var f := Vector2(sin(pl.yaw), cos(pl.yaw)).rotated(rot)
	draw_colored_polygon(PackedVector2Array([c + f * 10, c + f.rotated(2.5) * 8, c - f * 3, c + f.rotated(-2.5) * 8]), CREAM)
	var n := c + Vector2(0, -1).rotated(rot) * r
	draw_circle(n, 10, INK); _text(n + Vector2(-20, 6), "N", 16, BRASS, HORIZONTAL_ALIGNMENT_CENTER, 40)
	var y := c.y + r + 28
	for t in [["Camps", world.camp_count(), world.camps.size()], ["Shards", world.shard_count(), world.shards.size()], ["Chests", world.chest_count(), world.chests.size()]]:
		_text(Vector2(c.x - r, y), "%s %d/%d" % t, 16, Color(CREAM, .9), HORIZONTAL_ALIGNMENT_LEFT, -1, font); y += 21

func _diamond(p: Vector2, r: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), INK)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), c)

func _draw_party(pl: Player) -> void:
	for k in pl.party.size():
		var b: Array = _btns["hero%d" % k]; var c: Vector2 = b[0]; var h: Dictionary = pl.party[k]; var on := k == pl.active
		var r: float = b[1]
		draw_circle(c, r + 3, Color(INK, .85))
		if _portraits[k]:
			var pts := PackedVector2Array(); var uvs := PackedVector2Array()
			for j in 24:
				var d := Vector2.from_angle(TAU * j / 24); pts.append(c + d * r); uvs.append(Vector2(.5, .5) + d * .5)
			draw_colored_polygon(pts, Color.WHITE if h.hp > 0 else Color(.35, .35, .4), uvs, _portraits[k])
		draw_arc(c, r + 1, 0, TAU, 40, h.def.color if on else Color(CREAM, .35), 4 if on else 2, true)
		if h.energy >= h.def.burst_cost: draw_arc(c, r + 6, 0, TAU, 40, Palette.color(Pal.CYCLES[Elements.FX[h.def.element]][0] + 2), 3, true)
		if not on: _bar(Rect2(c.x - 26, c.y + r + 6, 52, 5), h.hp / pl.max_hp(k), Color("7fdc7a"))
		_text(Vector2(c.x - r - 128, c.y + 1), h.def.name, 18, CREAM if on else Color(CREAM, .7), HORIZONTAL_ALIGNMENT_RIGHT, 120)
		if not _touch(): _text(Vector2(c.x - r - 128, c.y + 19), str(k + 1), 14, BRASS, HORIZONTAL_ALIGNMENT_RIGHT, 120)

func _draw_vitals(pl: Player) -> void:
	var w := minf(380, size.x * .34); var x := size.x / 2 - w / 2; var y := size.y - 44
	var h := pl.hero(); var k: float = h.hp / pl.max_hp()
	_bar(Rect2(x, y, w, 14), k, Color("7fdc7a") if k > .3 else Color("ef5d5d"), _hp_lag)
	_text(Vector2(x, y + 13), "%d / %d" % [int(h.hp), int(pl.max_hp())], 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER, w)
	_text(Vector2(x - 62, y + 13), "Lv %d" % pl.level, 18, CREAM)
	draw_rect(Rect2(x, y + 19, w, 4), Color(INK, .7)); draw_rect(Rect2(x, y + 19, w * pl.xp / Heroes.xp_needed(pl.level), 4), BRASS)
	# stamina ring beside the hero, only while in use
	if pl.stamina < pl.stamina_max - .5:
		var p: Vector2 = world.cam.unproject_position(pl.global_position + Vector3(0, 1.1, 0)) + Vector2(74, -10)
		var s := pl.stamina / pl.stamina_max
		draw_arc(p, 20, 0, TAU, 32, Color(INK, .7), 9, true)
		draw_arc(p, 20, -PI / 2, -PI / 2 + TAU * s, 32, Color("ffd34f") if s > .25 and not pl._exhausted else Color("ff6b57"), 6, true)

func _round(n: String, fill: float, col: Color, ready: bool) -> void:
	var c: Vector2 = _btns[n][0]; var r: float = _btns[n][1]
	if _pressed.has(n): r *= .93
	draw_circle(c, r, Color(INK, .62))
	if fill > 0: draw_arc(c, r - 3, -PI / 2, -PI / 2 + TAU * fill, 40, col if ready else Color(col, .55), 5, true)
	draw_arc(c, r, 0, TAU, 40, Color(CREAM, .55 if ready else .25), 2, true)

func _draw_actions(pl: Player) -> void:
	var h := pl.hero(); var col: Color = h.def.color
	var ready_s: bool = h.cd <= 0; var ek: float = h.energy / h.def.burst_cost
	if _touch():
		_round("attack", 0, col, true); _icon_blade(_btns.attack[0], 34, CREAM)
		_round("jump", 0, col, true)
		var airborne := pl.state == Player.S.AIR
		_icon_wing(_btns.jump[0], 20, CREAM) if airborne or pl.state == Player.S.GLIDE else _icon_up(_btns.jump[0], 19, CREAM)
		_round("dash", 0, col, true); _icon_dash(_btns.dash[0], 19, CREAM)
	_round("skill", 1.0 - h.cd / h.def.skill_cd, col, ready_s)
	_icon_element(_btns.skill[0], 22, h.def.element, col if ready_s else Color(col, .35))
	if not ready_s: _text(_btns.skill[0] + Vector2(-40, 9), "%.1f" % h.cd, 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 80)
	var full := ek >= 1.0
	var bc: Color = Palette.color(Pal.CYCLES[Elements.FX[h.def.element]][0] + 2) if full else col
	_round("burst", ek, bc, full)
	_icon_burst(_btns.burst[0], 27, bc if full else Color(bc, .4))
	if _touch(): _pause_icon()
	else:
		_text(_btns.skill[0] + Vector2(-40, 68), "E", 18, BRASS, HORIZONTAL_ALIGNMENT_CENTER, 80); _text(_btns.burst[0] + Vector2(-40, 72), "Q", 18, BRASS, HORIZONTAL_ALIGNMENT_CENTER, 80)
		_pause_icon()

func _pause_icon() -> void:
	var c: Vector2 = _btns.pause[0]
	draw_circle(c, 21, Color(INK, .6))
	for x in [-6, 6]: draw_rect(Rect2(c.x + x - 2.5, c.y - 8, 5, 16), CREAM)

func _draw_stick() -> void:
	var c := _stick_o if _stick_id >= 0 else Vector2(_insets().x + 122, size.y - 128)
	var a := 1.0 if _stick_id >= 0 else .5
	draw_circle(c, 78, Color(INK, .38 * a)); draw_arc(c, 78, 0, TAU, 48, Color(CREAM, .5 * a), 2, true)
	draw_circle(c + _stick * 78, 32, Color(CREAM, .7 * a))

func _draw_interact() -> void:
	var c: Vector2 = _btns.interact[0]
	var s: String = world.near.label
	draw_rect(Rect2(c.x, c.y - 21, 150, 42), Color(INK, .72)); draw_rect(Rect2(c.x, c.y + 19, 150, 2), BRASS)
	draw_circle(c, 34 if _touch() else 26, Color(INK, .85)); draw_arc(c, 34 if _touch() else 26, 0, TAU, 36, BRASS, 3, true)
	if _touch(): _diamond(c, 11, CREAM)
	else: _text(c + Vector2(-26, 9), "F", 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 52)
	_text(c + Vector2(44, 8), s, 22)

# icons are drawn, so they stay sharp at any resolution
func _poly(c: Vector2, r: float, p: Array, col: Color) -> void:
	var a := PackedVector2Array()
	for q in p: a.append(c + Vector2(q[0], q[1]) * r)
	draw_colored_polygon(a, col)

func _icon_blade(c: Vector2, r: float, col: Color) -> void:
	_poly(c, r, [[1, -1], [.95, -.6], [-.2, .45], [-.45, .2], [.6, -.95]], col)
	_poly(c, r, [[-.62, .08], [-.08, .62], [-.2, .74], [-.74, .2]], BRASS)
	_poly(c, r, [[-.5, .38], [-.38, .5], [-.85, .97], [-.97, .85]], col)

func _icon_up(c: Vector2, r: float, col: Color) -> void:
	_poly(c, r, [[0, -1], [.9, 0], [.5, .1], [0, -.45], [-.5, .1], [-.9, 0]], col); _poly(c, r, [[0, -.1], [.9, .8], [.5, .9], [0, .4], [-.5, .9], [-.9, .8]], Color(col, .6))

func _icon_dash(c: Vector2, r: float, col: Color) -> void:
	for k in 3: _poly(c + Vector2((k - 1) * r * .75 - 2, 0), r * .8, [[-.5, -.9], [-.05, -.9], [.6, 0], [-.05, .9], [-.5, .9], [.1, 0]], Color(col, .4 + .3 * k))

func _icon_wing(c: Vector2, r: float, col: Color) -> void:
	for s in [-1.0, 1.0]: _poly(c, r, [[0, -.1], [.5 * s, -.7], [1.25 * s, -.5], [1.0 * s, 0], [.6 * s, .1], [.45 * s, .45], [.15 * s, .35]], col)

func _icon_element(c: Vector2, r: float, e: int, col: Color) -> void:
	match e:
		Elements.EMBER:
			_poly(c, r, [[.05, -1.1], [.45, -.45], [.75, .2], [.55, .75], [0, 1], [-.55, .75], [-.75, .15], [-.45, -.25], [-.25, .05]], col)
			_poly(c, r, [[.05, 0], [.32, .45], [.15, .78], [-.15, .78], [-.3, .45]], Color(INK, col.a))
		Elements.TIDE:
			_poly(c, r, [[0, -1.1], [.5, -.25], [.72, .3], [.5, .8], [0, 1], [-.5, .8], [-.72, .3], [-.5, -.25]], col)
			_poly(c, r, [[-.35, .25], [-.15, .25], [-.05, .62], [.1, .75], [-.2, .72]], Color(1, 1, 1, col.a * .8))
		_: _poly(c, r, [[.25, -1.1], [-.65, .15], [-.05, .15], [-.3, 1.1], [.7, -.3], [.1, -.3]], col)

func _icon_burst(c: Vector2, r: float, col: Color) -> void:
	for k in 8:
		var a := TAU * k / 8; var l := 1.0 if k % 2 == 0 else .65
		draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a - .3) * r * .3, c + Vector2.from_angle(a) * r * l, c + Vector2.from_angle(a + .3) * r * .3]), col)
	draw_circle(c, r * .34, col)

# ------------------------------------------------------------ large map

func _map_pos(w: Vector2) -> Vector2: return _map_rect.position + (w + Vector2(128, 128)) / 256.0 * _map_rect.size

func _draw_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, .8))
	var s := size.y - 120; _map_rect = Rect2(size.x / 2 - s / 2, 76, s, s)
	draw_rect(_map_rect.grow(5), BRASS); draw_texture_rect(_map, _map_rect, false)
	_text(Vector2(0, 52), "Island map", 30, CREAM, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_text(Vector2(0, size.y - 14), "Tap a lit waypoint to travel. Tap outside the map to close.", 18, Color(CREAM, .85), HORIZONTAL_ALIGNMENT_CENTER, size.x, font)
	for c in world.camps: if not c.cleared: draw_circle(_map_pos(c.pos), 9, INK); draw_circle(_map_pos(c.pos), 7, Color("ef5d5d"))
	for w in world.waypoints: _diamond(_map_pos(Vector2(w.pos.x, w.pos.z)), 14, Palette.color(Pal.CYCLES.rune[0] + 3) if w.on else Color(.6, .6, .66))
	var pl: Player = world.player; var p := _map_pos(Vector2(pl.global_position.x, pl.global_position.z)); var f := Vector2(sin(pl.yaw), cos(pl.yaw))
	draw_colored_polygon(PackedVector2Array([p + f * 17, p + f.rotated(2.5) * 14, p - f * 5, p + f.rotated(-2.5) * 14]), INK)
	draw_colored_polygon(PackedVector2Array([p + f * 13, p + f.rotated(2.5) * 10, p - f * 4, p + f.rotated(-2.5) * 10]), CREAM)

func _map_tap(p: Vector2) -> void:
	for k in world.waypoints.size():
		var w: Dictionary = world.waypoints[k]
		if _map_pos(Vector2(w.pos.x, w.pos.z)).distance_to(p) < 30:
			if not w.on: Sfx.play("ui", -8); return
			_show("play"); world.travel(k)
			return
	if not _map_rect.has_point(p): _show("play")
