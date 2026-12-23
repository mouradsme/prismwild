class_name WorldData extends Resource
## Baked terrain heights and lookups that need no physics query.

@export var heights: PackedFloat32Array

static func sample(h: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + Layout.HALF) / Layout.CELL, 0, Layout.N - 1.001)
	var fz := clampf((z + Layout.HALF) / Layout.CELL, 0, Layout.N - 1.001)
	var i := int(fx); var j := int(fz)
	fx -= i; fz -= j
	var o := j * Layout.N + i
	var a := h[o]; var b := h[o + 1]; var c := h[o + Layout.N + 1]; var d := h[o + Layout.N]
	if absf(a - c) <= absf(b - d):
		return a + (b - a) * fx + (c - b) * fz if fx >= fz else a + (c - d) * fx + (d - a) * fz
	return a + (b - a) * fx + (d - a) * fz if fx + fz <= 1.0 else c + (d - c) * (1.0 - fx) + (b - c) * (1.0 - fz)

static func slope(h: PackedFloat32Array, x: float, z: float) -> float:
	return Vector3(sample(h, x - .8, z) - sample(h, x + .8, z), 1.6, sample(h, x, z - .8) - sample(h, x, z + .8)).normalized().y

func at(x: float, z: float) -> float:
	return sample(heights, x, z)
