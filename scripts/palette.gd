extends Node
## Colour cycling. Rewrites one 256x2 texture that every material reads.
## Row 0 holds colours, row 1 light direction and fog range, row 2 the shadow tone of each colour.
## Shadows are hue-shifted, not just darkened, which is what gives the painted anime look.

const UPDATE_HZ := 20.0

var texture: ImageTexture
var hour := 9.0            # 0..24
var day_speed := 24.0 / 900.0 # in-game hours per second (a day lasts 15 minutes)
var cycling := true
var fog_start := 60.0
var fog_end := 190.0
var sun_dir := Vector3(0.4, 0.8, 0.3)

var _bytes := PackedByteArray()
var _cycles := []
var _day := []
var _img: Image
var _t := 0.0
var _acc := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture = load("res://assets/palette.res") if ResourceLoader.exists("res://assets/palette.res") else null
	_bytes.resize(256 * 3 * 4)
	for k in range(3, _bytes.size(), 4):
		_bytes[k] = 255
	for n in Pal.FIXED.size():
		set_fixed(n, Color(Pal.FIXED[n][1]))
	for c in Pal.CYCLES:
		var cols := []
		for h in Pal.CYCLES[c][2]:
			cols.append(Color(h))
		_cycles.append([Pal.CYCLES[c][0], Pal.CYCLES[c][1], cols, cols.map(func(x): return shadow_of(x))])
	for d in Pal.DAY:
		var row := [d[0], Color(d[1]), Color(d[2]), Color(d[3])]
		for h in d[4]:
			row.append(Color(h))
		_day.append(row)
	refresh()

func _process(dt: float) -> void:
	if not get_tree().paused:
		hour = fmod(hour + dt * day_speed, 24.0)
	if cycling:
		_t += dt
	_acc += dt
	if _acc >= 1.0 / UPDATE_HZ:
		_acc = 0.0
		refresh()

func refresh() -> void:
	for c in _cycles:
		var cols: Array = c[2]
		var n := cols.size()
		var phase: float = fposmod(_t * c[1], float(n))
		var whole := int(phase)
		var f := phase - whole
		for k in n:
			# BlendShift: slide between neighbours so slow cycles stay smooth.
			var a: Color = cols[posmod(k - whole, n)]
			_put(c[0] + k, a.lerp(cols[posmod(k - whole - 1, n)], f))
			_put(512 + c[0] + k, (c[3][posmod(k - whole, n)] as Color).lerp(c[3][posmod(k - whole - 1, n)], f))
	var a: Array = _day[0]
	var b: Array = _day[1]
	for k in range(1, _day.size()):
		if hour <= _day[k][0]:
			a = _day[k - 1]
			b = _day[k]
			break
	var w := smoothstep(0.0, 1.0, (hour - a[0]) / (b[0] - a[0]))
	for k in 8:
		_put(Pal.SUN + k, a[k + 1].lerp(b[k + 1], w))
	# The sun arcs by day; at night the same light becomes the moon.
	var day := hour >= 6.0 and hour < 19.0
	var u := (hour - 6.0) / 13.0 if day else fposmod(hour - 19.0, 24.0) / 11.0
	var ang := lerpf(0.35, PI - 0.35, u)
	sun_dir = Vector3(cos(ang), sin(ang) * 0.9 + 0.15, 0.45).normalized()
	_put(256, Color(sun_dir.x * 0.5 + 0.5, sun_dir.y * 0.5 + 0.5, sun_dir.z * 0.5 + 0.5))
	_put(257, Color(fog_start / 512.0, fog_end / 512.0, clampf(night(), 0, 1)))
	if _img == null:
		_img = Image.create_from_data(256, 3, false, Image.FORMAT_RGBA8, _bytes)
		if texture == null: texture = ImageTexture.create_from_image(_img)
		else: texture.set_image(_img)
	else:
		_img.set_data(256, 3, false, Image.FORMAT_RGBA8, _bytes)
		texture.update(_img)

## Changes one fixed colour (and its shadow tone) for everything that uses it.
func set_fixed(index: int, c: Color) -> void:
	_put(index, c)
	var n: String = Pal.FIXED[index][0] if index < Pal.FIXED.size() else ""
	_put(512 + index, shadow_of(c, n.contains("skin") or n == "blush" or n == "lip"))

static func shadow_of(c: Color, warm := false) -> Color:
	if warm: return Color.from_hsv(fposmod(c.h - .03, 1.0), minf(1.0, c.s * 1.12 + .05), c.v * .87)
	var h := c.h if c.s > .08 else .68
	h = fposmod(h + wrapf(.72 - h, -.5, .5) * .16, 1.0)
	return Color.from_hsv(h, minf(1.0, c.s * 1.08 + .08), c.v * lerpf(.6, .76, c.v * (1.0 - c.s)))

func night() -> float:
	return 1.0 - smoothstep(4.8, 7.0, hour) * (1.0 - smoothstep(18.2, 20.2, hour))

func color(index: int) -> Color:
	return Color8(_bytes[index * 4], _bytes[index * 4 + 1], _bytes[index * 4 + 2])

func _put(index: int, c: Color) -> void:
	var o := index * 4
	_bytes[o] = int(clampf(c.r, 0, 1) * 255.0 + 0.5)
	_bytes[o + 1] = int(clampf(c.g, 0, 1) * 255.0 + 0.5)
	_bytes[o + 2] = int(clampf(c.b, 0, 1) * 255.0 + 0.5)
