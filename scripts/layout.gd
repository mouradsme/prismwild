class_name Layout
## Shape of the island. The bake uses it to build terrain; the game uses it for heights and positions.

const HALF := 128.0
const CELL := 2.0
const N := 129 # vertices per side

const SPAWN := Vector2(0, 66)
const PLATEAU := Vector2(8, -56)
const TERRACE := Vector2(-12, -64)
const VOLCANO := Vector2(-68, -8)
const HILL := Vector2(76, -24)
const LAKE := Vector2(8, -6)
const FOREST := Vector2(62, 62)

const RIVER := [Vector2(8, -6), Vector2(30, 10), Vector2(60, 16), Vector2(122, 34)]
const STREAM := [Vector2(26, -72), Vector2(16, -58), Vector2(9, -44), Vector2(8, -24)]
const LAVA := [Vector2(-65, -3), Vector2(-60, 6), Vector2(-52, 20), Vector2(-54, 38)]
const PATHS := [
	[Vector2(0, 66), Vector2(8, 44), Vector2(28, 30), Vector2(43, 24), Vector2(46, 4), Vector2(62, -14), Vector2(76, -24)],
	[Vector2(8, 44), Vector2(-16, 34), Vector2(-26, 14), Vector2(-24, -14), Vector2(-14, -28)],
	[Vector2(28, 30), Vector2(48, 44), Vector2(62, 62)],
	[Vector2(-26, 14), Vector2(-44, 8)],
]

const WAYPOINTS := [Vector2(3, 60), Vector2(66, -26), Vector2(24, -50), Vector2(-40, 12)]
## x, z, kind list. p = Puffling, h = Husk, w = Wisp, e = elite Husk
const CAMPS := [
	[Vector2(-30, 36), "ppp"],
	[Vector2(62, 64), "ppwh"],
	[Vector2(84, -30), "hhw"],
	[Vector2(-6, -46), "pwwe"],
]
const SHARDS := [
	Vector3(8, 1.6, 30), Vector3(-18, 1.6, 74), Vector3(48, 1.6, 10), Vector3(92, 1.6, -8), Vector3(-14, 1.6, -66),
	Vector3(34, 1.6, -50), Vector3(-68, 6, -8), Vector3(-44, 1.6, -34), Vector3(70, 1.6, 82), Vector3(8, 12, -6),
	Vector3(-84, 1.6, 22), Vector3(30, 9, 4),
]
const UPDRAFTS := [Vector2(22, -20), Vector2(-56, -26), Vector2(66, -8)]
const BRIDGE := Vector2(44.65, 13)

static var _n1: FastNoiseLite
static var _n2: FastNoiseLite

static func _noise() -> void:
	_n1 = FastNoiseLite.new()
	_n1.seed = 11
	_n1.frequency = 0.018
	_n1.fractal_octaves = 3
	_n2 = FastNoiseLite.new()
	_n2.seed = 29
	_n2.frequency = 0.05
	_n2.fractal_octaves = 2

static func n1(x: float, z: float) -> float:
	if _n1 == null: _noise()
	return _n1.get_noise_2d(x, z)

static func n2(x: float, z: float) -> float:
	if _n2 == null: _noise()
	return _n2.get_noise_2d(x, z)

static func seg_dist(p: Vector2, line: Array) -> float:
	var best := 1e9
	for k in line.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])))
	return best

static func ellipse(p: Vector2, c: Vector2, rx: float, rz: float) -> float:
	var q := (p - c) / Vector2(rx, rz)
	return (q.length() - 1.0) * minf(rx, rz)

static func plateau_d(x: float, z: float) -> float:
	return ellipse(Vector2(x, z), PLATEAU, 42, 30) + n2(x, z) * 7.0

static func shape(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := 4.4 + n1(x, z) * 5.0 + n2(x, z) * 1.0
	h = lerpf(h, 4.4, smoothstep(20, 8, p.distance_to(SPAWN)))
	h = maxf(h, 2.0)
	# ruins hill
	h = lerpf(h, 11.5 + n2(x, z) * 0.8, smoothstep(34, 17, p.distance_to(HILL) + n2(x, z) * 5.0))
	# volcano
	var dv := p.distance_to(VOLCANO) + n2(x, z) * 3.0
	if dv < 40.0:
		h = lerpf(h, 3.5 + 25.0 * pow(clampf(1.0 - dv / 40.0, 0, 1), 1.15), smoothstep(40, 32, dv))
		h = minf(h, 23.5)
		h = lerpf(h, 17.5, smoothstep(10.5, 7.0, p.distance_to(VOLCANO)))
		h -= 1.6 * smoothstep(3.4, 1.4, seg_dist(p, LAVA)) * smoothstep(5.0, 9.0, p.distance_to(VOLCANO))
	# plateau in two steps
	h = lerpf(h, 19.5 + n1(x, z) * 1.2, smoothstep(2.6, -2.6, plateau_d(x, z)))
	h = lerpf(h, 28.0, smoothstep(2.4, -2.4, ellipse(p, TERRACE, 16, 12) + n2(x, z) * 4.0))
	var ds := seg_dist(p, STREAM)
	if h > 12.0:
		h -= 1.5 * smoothstep(3.6, 1.6, ds)
	# lake and river
	h = lerpf(h, -4.0, smoothstep(18.5, 11.0, p.distance_to(LAKE)))
	h = lerpf(h, -2.2, smoothstep(8.0, 3.2, seg_dist(p, RIVER) + n2(x, z) * 1.5))
	# coast
	var r := p.length() + n1(x, z) * 16.0
	h = lerpf(h, -7.0, smoothstep(98, 121, r))
	return h

static func path_dist(x: float, z: float) -> float:
	var best := 1e9
	for l in PATHS:
		best = minf(best, seg_dist(Vector2(x, z), l))
	return best

static func biome(x: float, z: float) -> String:
	var p := Vector2(x, z)
	var j := n2(x, z) * 9.0
	if p.distance_to(VOLCANO) + j < 38.0: return "ash"
	if plateau_d(x, z) < 1.0: return "gold"
	if p.distance_to(HILL) + j < 34.0: return "teal"
	if p.distance_to(FOREST) + j < 32.0: return "dusk"
	return "grass"
