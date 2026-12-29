extends Node
## Settings, quality presets, adaptive resolution and saving.

signal settings_changed

const SETTINGS := "user://settings.cfg"
const PRESETS := [
	{name = "Low", scale = .7, outline = false, cover = .4, cover_range = 36.0, lod = 48.0, prop_range = 125.0, fog = Vector2(45, 125), far = 140.0, lit = false, msaa = 0},
	{name = "Medium", scale = .9, outline = true, cover = .7, cover_range = 52.0, lod = 70.0, prop_range = 190.0, fog = Vector2(60, 185), far = 200.0, lit = false, msaa = 0},
	{name = "High", scale = 1.0, outline = true, cover = 1.0, cover_range = 70.0, lod = 90.0, prop_range = 260.0, fog = Vector2(80, 250), far = 270.0, lit = true, msaa = 1},
]

var save_path := "user://save.json"
var avatar := Avatar.default() # the player's own hero; stored in the save file
var quality := 1
var fps_cap := 60
var adaptive := true
var cycling := true
var sound := .8
var music := .55
var sensitivity := 1.0
var touch_ui := false

var render_scale := 1.0
var _acc := 0.0
var _frames := 0
var _good := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mobile := OS.has_feature("mobile")
	touch_ui = mobile
	quality = _guess_quality(mobile)
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		for k in ["quality", "fps_cap", "adaptive", "cycling", "sound", "music", "sensitivity"]:
			set(k, c.get_value("s", k, get(k)))
	_actions()
	apply.call_deferred()

func _guess_quality(mobile: bool) -> int:
	if not mobile: return 1
	var mem: int = OS.get_memory_info().get("physical", 0)
	return 0 if OS.get_processor_count() <= 6 or (mem > 0 and mem < 4_200_000_000) else 1

func store() -> void:
	var c := ConfigFile.new()
	for k in ["quality", "fps_cap", "adaptive", "cycling", "sound", "music", "sensitivity"]: c.set_value("s", k, get(k))
	c.save(SETTINGS)

func preset() -> Dictionary: return PRESETS[clampi(quality, 0, 2)]

func apply() -> void:
	var p := preset()
	render_scale = p.scale
	var vp := get_viewport()
	vp.scaling_3d_scale = render_scale
	vp.msaa_3d = p.msaa
	Engine.max_fps = fps_cap
	Palette.cycling = cycling
	Palette.fog_start = p.fog.x; Palette.fog_end = p.fog.y
	Palette.refresh()
	for m in [["surface", "surface"], ["terrain", "terrain"], ["foliage", "surface_double"], ["cloth", "surface_double"]]:
		var mat: ShaderMaterial = load("res://assets/materials/%s.tres" % m[0])
		mat.shader = load("res://shaders/%s%s.gdshader" % [m[1], "_lit" if p.lit else ""])
	load("res://assets/materials/character.tres").next_pass = load("res://assets/materials/outline.tres") if p.outline else null
	settings_changed.emit()

func _process(dt: float) -> void:
	_acc += dt; _frames += 1
	if _acc < 1.0: return
	var fps := _frames / _acc
	_acc = 0; _frames = 0
	if not adaptive or get_tree().paused: return
	var top: float = preset().scale
	if fps < fps_cap * .87:
		_good = 0
		render_scale = maxf(.45, render_scale - (.1 if fps < fps_cap * .7 else .05))
		get_viewport().scaling_3d_scale = render_scale
	elif render_scale < top:
		_good += 1
		if _good > 7:
			_good = 0
			render_scale = minf(top, render_scale + .05)
			get_viewport().scaling_3d_scale = render_scale

func _actions() -> void:
	var map := {
		fwd = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT],
		jump = [KEY_SPACE], dash = [KEY_SHIFT], skill = [KEY_E], burst = [KEY_Q], interact = [KEY_F], map = [KEY_M],
		hero1 = [KEY_1], hero2 = [KEY_2], hero3 = [KEY_3], pause = [KEY_ESCAPE], attack = [],
	}
	var pad := {jump = JOY_BUTTON_A, attack = JOY_BUTTON_X, dash = JOY_BUTTON_B, skill = JOY_BUTTON_RIGHT_SHOULDER, burst = JOY_BUTTON_Y,
		interact = JOY_BUTTON_LEFT_SHOULDER, hero1 = JOY_BUTTON_DPAD_UP, hero2 = JOY_BUTTON_DPAD_RIGHT, hero3 = JOY_BUTTON_DPAD_DOWN, map = JOY_BUTTON_BACK, pause = JOY_BUTTON_START}
	for a in map:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, .25)
		for k in map[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if pad.has(a):
			var b := InputEventJoypadButton.new(); b.button_index = pad[a]; b.device = -1; InputMap.action_add_event(a, b)
	var mb := InputEventMouseButton.new(); mb.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("attack", mb)
	for q in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["fwd", JOY_AXIS_LEFT_Y, -1.0], ["back", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new(); m.axis = q[1]; m.axis_value = q[2]; m.device = -1; InputMap.action_add_event(q[0], m)

func has_save() -> bool: return FileAccess.file_exists(save_path)

func write_save(d: Dictionary) -> void:
	# write beside the old save first, so a crash cannot leave a broken file
	var f := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d)); f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path + ".tmp"), ProjectSettings.globalize_path(save_path))

func read_save() -> Dictionary:
	if not has_save(): return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	return j if j is Dictionary else {}
