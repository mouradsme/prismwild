class_name MeshKit
## Small modelling kit. Every vertex carries a palette index, occlusion, sway and glow,
## and optionally a bone, so a whole model is one mesh with one material.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var b := PackedInt32Array()
var w := PackedFloat32Array()

var xf := Transform3D.IDENTITY
var bone := 0
var bone2 := -1       # optional second bone, blended by blend_fn along a loft
var glow := 0.0
var sway := 0.0       # sway at sway_y1, 0 at sway_y0
var sway_y0 := 0.0
var sway_y1 := 1.0
var ao := Vector3(0, 0, 1) # y0, y1, occlusion at y0 (1 at y1)
var skinned := false
var kind := 0.0       # characters: .25 skin, .5 hair, .75 flat face detail (stored in place of sway)
var loft_ref := Vector3.BACK

func _push(p: Vector3, nn: Vector3, idx: int, w2 := 0.0, t := Vector2.ZERO, b2x := -1) -> void:
	var q := xf * p
	v.append(q)
	n.append((xf.basis * nn).normalized())
	var o := 1.0
	if ao.z < 1.0:
		o = lerpf(ao.z, 1.0, clampf((q.y - ao.x) / (ao.y - ao.x), 0, 1))
	var s := 0.0
	if sway > 0.0:
		s = sway * clampf((q.y - sway_y0) / (sway_y1 - sway_y0), 0, 1)
	c.append(Color(idx / 255.0, o, s if kind == 0.0 else kind, glow))
	uv.append(t)
	var b2 := b2x if b2x >= 0 else (bone if bone2 < 0 else bone2)
	b.append_array([bone, b2, 0, 0])
	w.append_array([1.0 - w2, w2, 0.0, 0.0])

## Triangle with per-vertex normals; winding is fixed to match the normals.
func tri(p: Array, nn: Array, idx: Array, w2 := [0.0, 0.0, 0.0], t := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], b2 := [-1, -1, -1]) -> void:
	var o := [0, 1, 2]
	var g: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if g.length_squared() < 1e-14: return
	if g.dot(nn[0] + nn[1] + nn[2]) < 0.0: o = [0, 2, 1]
	if xf.basis.determinant() < 0.0: o = [o[0], o[2], o[1]]
	for k in o: _push(p[k], nn[k], idx[k], w2[k], t[k], b2[k])

func flat(a: Vector3, bb: Vector3, cc: Vector3, out: Vector3, idx: int) -> void:
	var g := (cc - a).cross(bb - a).normalized()
	if g.dot(out) < 0: g = -g
	tri([a, bb, cc], [g, g, g], [idx, idx, idx])

func quad(a: Vector3, bb: Vector3, cc: Vector3, d: Vector3, out: Vector3, idx: int) -> void:
	flat(a, bb, cc, out, idx)
	flat(a, cc, d, out, idx)

func col(name: String) -> int:
	return Pal.i(name)

## Ellipsoid. colour_fn(dir: Vector3) -> index overrides idx.
func ball(center: Vector3, r: Vector3, idx: int, seg := 10, rings := 7, smooth := true, colour_fn := Callable(), wobble := 0.0, y_min := -1.0) -> void:
	var pts := []
	for i in rings + 1:
		var row := []
		var a := lerpf(asin(y_min) if y_min > -1.0 else -PI / 2, PI / 2, float(i) / rings)
		for j in seg:
			var t := TAU * j / seg
			var d := Vector3(cos(a) * sin(t), sin(a), cos(a) * cos(t))
			var k := 1.0
			if wobble > 0.0:
				k += wobble * sin(d.x * 5.1 + center.x * 7 + d.y * 3.3) * cos(d.z * 4.7 + d.y * 4.1 + center.z * 5)
			row.append([center + d * r * k, (d / r).normalized(), d])
		pts.append(row)
	for i in rings:
		for j in seg:
			var q := [pts[i][j], pts[i][(j + 1) % seg], pts[i + 1][(j + 1) % seg], pts[i + 1][j]]
			for t3 in [[0, 1, 2], [0, 2, 3]]:
				var P := [q[t3[0]], q[t3[1]], q[t3[2]]]
				var m: Vector3 = (P[0][2] + P[1][2] + P[2][2]).normalized()
				var ci: int = colour_fn.call(m) if colour_fn.is_valid() else idx
				if ci < 0: continue
				if smooth:
					tri([P[0][0], P[1][0], P[2][0]], [P[0][1], P[1][1], P[2][1]], [ci, ci, ci])
				else:
					flat(P[0][0], P[1][0], P[2][0], m, ci)

## Tube through points. radii: Vector2 (x, z) or float per point. idx: int or Array per segment.
## weights: second-bone weight per point.
func loft(points: Array, radii: Array, idx, sides := 8, smooth := true, caps := true, weights := [], twist := 0.0) -> void:
	var cnt := points.size()
	var g := []
	var ref := loft_ref
	for i in cnt:
		var dir: Vector3 = (points[mini(i + 1, cnt - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := ref.cross(dir)
		if side.length() < 0.05: side = Vector3.RIGHT.cross(dir)
		side = side.normalized()
		var fw := dir.cross(side).normalized()
		var r = radii[i]
		var rr: Vector2 = r if r is Vector2 else Vector2(r, r)
		var row := []
		for j in sides:
			var t := TAU * (j + 0.5) / sides + twist
			row.append(points[i] + side * cos(t) * rr.x + fw * sin(t) * rr.y)
		g.append(row)
	var nor := []
	for i in cnt:
		var row := []
		for j in sides:
			var du: Vector3 = g[i][(j + 1) % sides] - g[i][(j - 1 + sides) % sides]
			var dv: Vector3 = g[mini(i + 1, cnt - 1)][j] - g[maxi(i - 1, 0)][j]
			var nn := du.cross(dv)
			var out: Vector3 = g[i][j] - points[i]
			if nn.length() < 1e-8: nn = out if out.length() > 1e-6 else (dv if i > 0 else -dv)
			if nn.dot(out) < 0: nn = -nn
			row.append(nn.normalized())
		nor.append(row)
	for i in cnt - 1:
		var ci: int = idx[mini(i, idx.size() - 1)] if idx is Array else idx
		var wa: float = weights[i] if weights.size() > 0 else 0.0
		var wb: float = weights[i + 1] if weights.size() > 0 else 0.0
		for j in sides:
			var j2 := (j + 1) % sides
			var A: Vector3 = g[i][j]; var B: Vector3 = g[i][j2]; var C: Vector3 = g[i + 1][j2]; var D: Vector3 = g[i + 1][j]
			if smooth:
				tri([A, B, C], [nor[i][j], nor[i][j2], nor[i + 1][j2]], [ci, ci, ci], [wa, wa, wb])
				tri([A, C, D], [nor[i][j], nor[i + 1][j2], nor[i + 1][j]], [ci, ci, ci], [wa, wb, wb])
			else:
				var out: Vector3 = (A + B + C + D) * 0.25 - (points[i] + points[i + 1]) * 0.5
				var fnm := (C - A).cross(B - A)
				if fnm.length() < 1e-9: fnm = (D - A).cross(C - A)
				fnm = fnm.normalized()
				if fnm.dot(out) < 0: fnm = -fnm
				tri([A, B, C], [fnm, fnm, fnm], [ci, ci, ci], [wa, wa, wb])
				tri([A, C, D], [fnm, fnm, fnm], [ci, ci, ci], [wa, wb, wb])
	if caps:
		for e in [0, cnt - 1]:
			var dir: Vector3 = (points[0] - points[1]) if e == 0 else (points[cnt - 1] - points[cnt - 2])
			dir = dir.normalized()
			var ci: int = (idx[0] if e == 0 else idx[mini(cnt - 2, idx.size() - 1)]) if idx is Array else idx
			var we: float = weights[e] if weights.size() > 0 else 0.0
			for j in range(1, sides - 1):
				tri([g[e][0], g[e][j], g[e][j + 1]], [dir, dir, dir], [ci, ci, ci], [we, we, we])

func box(center: Vector3, size: Vector3, idx: int, rot := Vector3.ZERO, taper := 1.0, top_idx := -1) -> void:
	var bs := Basis.from_euler(rot)
	var h := size * 0.5
	var p := []
	for y in [-1, 1]:
		var k := taper if y == 1 else 1.0
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			p.append(center + bs * Vector3(q[0] * h.x * k, y * h.y, q[1] * h.z * k))
	if top_idx < 0: top_idx = idx
	quad(p[4], p[5], p[6], p[7], bs.y, top_idx)
	quad(p[0], p[1], p[2], p[3], -bs.y, idx)
	for k in 4:
		var a := k; var d := (k + 1) % 4
		var m: Vector3 = (p[a] + p[d] + p[a + 4] + p[d + 4]) * 0.25 - center
		quad(p[a], p[d], p[d + 4], p[a + 4], m, idx)

## Flat polygon in the XY plane given thickness along Z. bevel pulls the faces in to make an edge.
func plate(poly: Array, depth: float, idx: int, edge_idx := -1, mid := 0.0) -> void:
	if edge_idx < 0: edge_idx = idx
	var ctr := Vector2.ZERO
	for q in poly: ctr += q
	ctr /= poly.size()
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(poly))
	for s in [1.0, -1.0]:
		for k in range(0, tris.size(), 3):
			var a: Vector2 = poly[tris[k]]; var bb: Vector2 = poly[tris[k + 1]]; var cc: Vector2 = poly[tris[k + 2]]
			var z: float = depth * 0.5 * s
			flat(Vector3(a.x, a.y, z), Vector3(bb.x, bb.y, z), Vector3(cc.x, cc.y, z), Vector3(0, 0, s), idx)
	for k in poly.size():
		var a: Vector2 = poly[k]; var d: Vector2 = poly[(k + 1) % poly.size()]
		var e := (d - a).orthogonal()
		var test := (a + d) * 0.5 + e.normalized() * 0.001
		if Geometry2D.is_point_in_polygon(test, PackedVector2Array(poly)): e = -e
		var z := depth * 0.5
		quad(Vector3(a.x, a.y, -z), Vector3(d.x, d.y, -z), Vector3(d.x, d.y, z), Vector3(a.x, a.y, z), Vector3(e.x, e.y, 0), edge_idx)

## Double-edged blade along +Y: diamond cross-section with a bright edge colour.
func blade(base: Vector3, length: float, width: float, thick: float, idx: int, edge_idx: int, tip := 0.22) -> void:
	var prof := [[0.0, 0.8], [0.12, 1.0], [1.0 - tip, 0.86], [1.0, 0.0]]
	for k in prof.size() - 1:
		var y0: float = base.y + prof[k][0] * length; var y1: float = base.y + prof[k + 1][0] * length
		var w0: float = width * 0.5 * prof[k][1]; var w1: float = width * 0.5 * prof[k + 1][1]
		var t0: float = thick * 0.5 * (1.0 if prof[k][1] > 0 else 0.0); var t1: float = thick * 0.5 * (1.0 if prof[k + 1][1] > 0 else 0.0)
		for s in [1.0, -1.0]:
			for sx in [1.0, -1.0]:
				var m0 := base * Vector3(1, 0, 1) + Vector3(0, y0, t0 * s); var m1 := base * Vector3(1, 0, 1) + Vector3(0, y1, t1 * s)
				var i0 := m0 + Vector3(w0 * 0.55 * sx, 0, -t0 * s * 0.25); var i1 := m1 + Vector3(w1 * 0.55 * sx, 0, -t1 * s * 0.25)
				var e0 := base * Vector3(1, 0, 1) + Vector3(w0 * sx, y0, 0); var e1 := base * Vector3(1, 0, 1) + Vector3(w1 * sx, y1, 0)
				quad(m0, i0, i1, m1, Vector3(sx * 0.3, 0, s), idx)
				quad(i0, e0, e1, i1, Vector3(sx * 0.3, 0, s), edge_idx)

func mesh(material: Material, path := "") -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	if uv.size() == v.size() and _has_uv(): a[Mesh.ARRAY_TEX_UV] = uv
	if skinned:
		a[Mesh.ARRAY_BONES] = b
		a[Mesh.ARRAY_WEIGHTS] = w
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.index()
	st.optimize_indices_for_cache()
	var m := st.commit()
	m.surface_set_material(0, material)
	if path != "":
		m.resource_path = path
		ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	return m

func _has_uv() -> bool:
	for t in uv:
		if t != Vector2.ZERO: return true
	return false

func tris() -> int:
	return v.size() / 3
