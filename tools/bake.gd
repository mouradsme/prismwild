extends Node
## Builds every generated asset into res://assets. Run tools/bake.ps1 after changing models.gd or layout.gd.

const M := "res://assets/models/"
const W := "res://assets/world/"

var mats := {}
var stats := {}

func _ready() -> void:
	await get_tree().process_frame
	_materials()
	_models()
	if not "models" in OS.get_cmdline_user_args(): _world()
	print("BAKE DONE ", stats)
	get_tree().quit()

func _save(r: Resource, path: String) -> Resource:
	r.resource_path = path
	var err := ResourceSaver.save(r, path, ResourceSaver.FLAG_COMPRESS if path.ends_with(".res") else 0)
	if err != OK: push_error("save failed %s %d" % [path, err])
	return r

func _mat(name: String, shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for p in params: m.set_shader_parameter(p, params[p])
	_save(m, "res://assets/materials/%s.tres" % name)
	mats[name] = m
	return m

func _materials() -> void:
	var pal := _save(Palette.texture, "res://assets/palette.res")
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03; fn.fractal_octaves = 3; fn.seed = 4
	var img := fn.get_seamless_image(128, 128)
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	var noise := _save(ImageTexture.create_from_image(img), "res://assets/noise.res")
	_mat("surface", "surface", {pal = pal, ramp = Vector2(-0.02, 0.1)})
	_mat("terrain", "terrain", {pal = pal, noise = noise, ramp = Vector2(-0.2, 0.8)})
	_mat("foliage", "surface_double", {pal = pal, ramp = Vector2(-0.05, 0.06), up_normal = 0.35})
	_mat("cloth", "surface_double", {pal = pal, ramp = Vector2(-0.15, 0.45)})
	var outline := _mat("outline", "outline", {pal = pal})
	var ch := _mat("character", "character", {pal = pal, ramp = Vector2(0.0, 0.05)})
	ch.next_pass = outline
	_save(ch, "res://assets/materials/character.tres")
	_mat("water", "water", {pal = pal, noise = noise})
	_mat("waterfall", "flow", {pal = pal, noise = noise, first = 160, bands = 2.2})
	_mat("lava", "flow", {pal = pal, noise = noise, first = 176, bands = 1.5, glow = 1.0})
	_mat("sky", "sky", {pal = pal, noise = noise})
	_mat("flash", "flash")
	_mat("blob", "blob")
	_mat("updraft", "fx", {pal = pal, first = Pal.CYCLES.wind[0], strength = .45})
	for c in ["flame", "tide", "storm", "wind", "rune", "prism"]:
		_mat("fx_" + c, "fx", {pal = pal, first = Pal.CYCLES[c][0]})
		_mat("orb_" + c, "fx", {pal = pal, first = Pal.CYCLES[c][0], bands = 8.0})

func _m(name: String, k: MeshKit, mat := "surface") -> ArrayMesh:
	stats[name] = k.tris()
	return k.mesh(mats[mat], M + name + ".res")

func _models() -> void:
	_m("nerin", Models.nerin(), "character"); _m("vesk", Models.vesk(), "character")
	for b in 2: _m("mc_body_%s" % "ab"[b], Models.mc_body(b), "character")
	for h in Avatar.HAIRS.size(): _m("mc_hair_%d" % h, Models.mc_hair(h), "character")
	_m("puffling", Models.puffling(), "character"); _m("husk", Models.husk(), "character"); _m("wisp", Models.wisp(), "character")
	_m("glider", Models.glider(), "surface")
	_m("oak0", Models.oak(1, ["leaf0", "leaf1", "leaf2"])); _m("oak1", Models.oak(2, ["leaf0", "leaf1", "leaf2"]))
	_m("autumn", Models.oak(3, ["autumn0", "autumn1", "autumn2"], ["bark2", "bark2"]))
	_m("prismtree", Models.oak(4, ["prism1", "prism3", "prism5"], ["bark2", "bark2"], .35))
	_m("pine", Models.pine(1))
	_m("rock", Models.rock(1, ["rock3", "rock0", "rock1"])); _m("rock_warm", Models.rock(2, ["warm3", "warm0", "warm1"])); _m("rock_ash", Models.rock(3, ["basalt0", "basalt1", "basalt2"]))
	_m("bush", Models.bush()); _m("mushroom", Models.mushroom()); _m("crystal", Models.crystal())
	_m("grass", Models.grass(["grass1", "grass2"]), "foliage"); _m("grass_gold", Models.grass(["gold1", "gold2"]), "foliage")
	_m("grass_teal", Models.grass(["teal1", "teal2"]), "foliage"); _m("grass_dusk", Models.grass(["dusk1", "dusk2"]), "foliage")
	_m("flower_a", Models.flower("petal0"), "foliage"); _m("flower_b", Models.flower("petal2"), "foliage"); _m("flower_c", Models.flower("petal3"), "foliage")
	_m("pillar", Models.pillar(false)); _m("pillar_broken", Models.pillar(true)); _m("arch", Models.arch())
	_m("waypoint", Models.waypoint()); _m("waypoint_core", Models.waypoint_core()); _m("shard", Models.shard())
	_m("chest_base", Models.chest_base()); _m("chest_lid", Models.chest_lid()); _m("tent", Models.tent()); _m("campfire", Models.campfire())
	_m("bridge", Models.bridge(17.0))
	_m("fx_arc", Models.fx_arc(.45, 1.0, 1.25), "fx_flame"); _m("fx_ring", Models.fx_ring(), "fx_flame"); _m("fx_disc", Models.fx_disc(), "fx_flame")
	_m("fx_burst", Models.fx_burst(), "fx_flame"); _m("fx_column", Models.fx_column(), "fx_wind"); _m("fx_bolt", Models.fx_bolt(), "fx_storm")
	var dome := SphereMesh.new()
	dome.radius = 1.0; dome.height = 2.0; dome.radial_segments = 24; dome.rings = 12; dome.material = mats.sky
	_save(dome, M + "sky.res")
	var orb := SphereMesh.new()
	orb.radius = 1.0; orb.height = 2.0; orb.radial_segments = 10; orb.rings = 6
	_save(orb, M + "orb.res")
	var q := PlaneMesh.new(); q.size = Vector2.ONE; q.material = mats.blob
	_save(q, M + "blob.res")

# ------------------------------------------------------------------ world

var H := PackedFloat32Array()
var root: Node3D
var solids: StaticBody3D

func h(i: int, j: int) -> float:
	return H[clampi(j, 0, Layout.N - 1) * Layout.N + clampi(i, 0, Layout.N - 1)]

func height(x: float, z: float) -> float:


	return WorldData.sample(H, x, z)

func _own(n: Node, parent: Node, name := "") -> Node:
	if name != "": n.name = name
	parent.add_child(n, true)
	n.owner = root
	return n

func _group(name: String) -> Node3D:
	return _own(Node3D.new(), root, name)

func _world() -> void:
	root = Node3D.new(); root.name = "World"
	add_child(root)
	H.resize(Layout.N * Layout.N)
	for j in Layout.N:
		for i in Layout.N:
			H[j * Layout.N + i] = Layout.shape(i * Layout.CELL - Layout.HALF, j * Layout.CELL - Layout.HALF)
	for c in Layout.CAMPS: _flatten(c[0], 8.0)
	for p in Layout.WAYPOINTS: _flatten(p, 3.0)
	var data := WorldData.new()
	data.heights = H
	_save(data, W + "data.res")
	_terrain()
	_water()
	solids = _own(StaticBody3D.new(), root, "PropCollision")
	_landmarks()
	_scatter()
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, W + "world.scn", ResourceSaver.FLAG_COMPRESS)
	_minimap()

func _flatten(c: Vector2, r: float) -> void:
	var avg := WorldData.sample(H, c.x, c.y)
	for j in Layout.N:
		for i in Layout.N:
			var p := Vector2(i, j) * Layout.CELL - Vector2.ONE * Layout.HALF
			var d := p.distance_to(c)
			if d < r + 5.0:
				H[j * Layout.N + i] = lerpf(H[j * Layout.N + i], avg, smoothstep(r + 5.0, r - 1.0, d))

func ground(x: float, y: float, z: float, slope: float) -> String:
	var j := Layout.n2(x * 2.3 + 40, z * 2.3)
	var b := Layout.biome(x, z)
	var rock := "warm" if b == "gold" else ("basalt" if b == "ash" else "rock")
	if slope < .74:
		var band := int(floor((y + Layout.n1(x, z) * 5.0) / 1.7))
		var t: int = [0, 1, 2, 1, 0, 1][posmod(band, 6)]
		return rock + str(t)
	if y < .15: return "seabed"
	if y < 1.5 + j * .8 and b != "ash": return "sand0" if j < 0 else "sand1"
	if b != "ash" and Layout.path_dist(x, z) + j * 1.6 < 1.7: return "dirt0" if j < 0 else "dirt1"
	return b + str(clampi(int((j + .45) * 3.2), 0, 2))

func _terrain() -> void:
	var g := _group("Terrain")
	var cells := 16
	for cz in 8:
		for cx in 8:
			var i0 := cx * cells; var j0 := cz * cells
			var top := -99.0
			for j in cells + 1:
				for i in cells + 1: top = maxf(top, h(i0 + i, j0 + j))
			if top < -6.5: continue
			var center := Vector3((i0 + 8) * 2 - Layout.HALF, 0, (j0 + 8) * 2 - Layout.HALF)
			for lod in 2:
				var step := 1 if lod == 0 else 2
				var k := MeshKit.new()
				for j in range(0, cells, step):
					for i in range(0, cells, step):
						var p := []
						for o in [[0, 0], [1, 0], [1, 1], [0, 1]]:
							var a: int = i0 + i + o[0] * step; var b: int = j0 + j + o[1] * step
							p.append(Vector3(a * 2 - Layout.HALF, h(a, b), b * 2 - Layout.HALF))
						# split along the flatter diagonal, matching WorldData.sample
						var pairs := [[0, 1, 2], [0, 2, 3]] if absf(p[0].y - p[2].y) <= absf(p[1].y - p[3].y) else [[0, 1, 3], [1, 2, 3]]
						for t in pairs:
							var A: Vector3 = p[t[0]]; var B: Vector3 = p[t[1]]; var C: Vector3 = p[t[2]]
							var m := (A + B + C) / 3.0
							var nn := (C - A).cross(B - A).normalized()
							if nn.y < 0: nn = -nn
							var idx := Pal.i(ground(m.x, m.y, m.z, nn.y))
							var ids := [idx, idx, idx]
							if nn.y >= .74: # ground blends between vertices, cliffs keep hard facets
								for q in 3:
									var P: Vector3 = p[t[q]]
									ids[q] = Pal.i(ground(P.x, P.y, P.z, 1.0))
							k.tri([A - center, B - center, C - center], [nn, nn, nn], ids)
				if lod == 1: # skirt hides seams between detail levels
					for e in cells / 2:
						for s in 4:
							var a := [Vector2i(i0 + e * 2, j0), Vector2i(i0 + e * 2, j0 + cells), Vector2i(i0, j0 + e * 2), Vector2i(i0 + cells, j0 + e * 2)][s] as Vector2i
							var b := a + (Vector2i(2, 0) if s < 2 else Vector2i(0, 2))
							var P := Vector3(a.x * 2 - Layout.HALF, h(a.x, a.y), a.y * 2 - Layout.HALF) - center
							var Q := Vector3(b.x * 2 - Layout.HALF, h(b.x, b.y), b.y * 2 - Layout.HALF) - center
							var o: Vector3 = [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)][s]
							k.quad(P, Q, Q - Vector3(0, 2, 0), P - Vector3(0, 2, 0), o, Pal.i(ground(P.x + center.x, P.y, P.z + center.z, 1)))
				var mi := MeshInstance3D.new()
				mi.mesh = k.mesh(mats.terrain)
				mi.position = center
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if lod == 0: mi.visibility_range_end = 78.0
				else: mi.visibility_range_begin = 78.0
				_own(mi, g, "T%d_%d_L%d" % [cx, cz, lod])
				stats["terrain_l%d" % lod] = stats.get("terrain_l%d" % lod, 0) + k.tris()
				if lod == 0:
					var sb := StaticBody3D.new(); sb.position = center
					_own(sb, g, "C%d_%d" % [cx, cz])
					var cs := CollisionShape3D.new()
					var sh := ConcavePolygonShape3D.new(); sh.set_faces(k.v)
					cs.shape = sh
					_own(cs, sb)

func _uv_mesh(tris: Array, mat: Material, path: String) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tris: # [pos, uv]
		st.set_normal(Vector3.UP); st.set_uv(t[1]); st.add_vertex(t[0])
	st.index()
	var m := st.commit(); m.surface_set_material(0, mat)
	return _save(m, path)

func _water() -> void:
	var g := _group("Water")
	var tris := []
	var S := 4.0
	for j in 64:
		for i in 64:
			var x := i * S - 128.0; var z := j * S - 128.0
			var any := false; var c := []
			for o in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var hh := WorldData.sample(H, x + o[0] * S, z + o[1] * S)
				c.append([Vector3(x + o[0] * S, 0, z + o[1] * S), Vector2(clampf(-hh, -1.5, 8), 0)])
			for a in 3:
				for b in 3:
					if WorldData.sample(H, x + a * 2, z + b * 2) < .3: any = true
			if any:
				# subdivide near the shore so foam follows the coast
				var near := false
				for q in c: if q[1].x < 3.5: near = true
				if near:
					for a in 2:
						for b in 2:
							var d := []
							for o in [[0, 0], [1, 0], [1, 1], [0, 1]]:
								var px: float = x + (a + o[0]) * 2.0; var pz: float = z + (b + o[1]) * 2.0
								d.append([Vector3(px, 0, pz), Vector2(clampf(-WorldData.sample(H, px, pz), -1.5, 8), 0)])
							tris.append_array([d[0], d[1], d[2], d[0], d[2], d[3]])
				else: tris.append_array([c[0], c[1], c[2], c[0], c[2], c[3]])
	# open sea ring
	var R := 420.0; var E := 128.0; var dp := Vector2(8, 0)
	for q in [[-R, -R, R, -E], [-R, E, R, R], [-R, -E, -E, E], [E, -E, R, E]]:
		var nx := 6; var nz := 6
		for a in nx:
			for b in nz:
				var x0: float = lerpf(q[0], q[2], float(a) / nx); var x1: float = lerpf(q[0], q[2], float(a + 1) / nx)
				var z0: float = lerpf(q[1], q[3], float(b) / nz); var z1: float = lerpf(q[1], q[3], float(b + 1) / nz)
				var A := [Vector3(x0, 0, z0), dp]; var B := [Vector3(x1, 0, z0), dp]; var C := [Vector3(x1, 0, z1), dp]; var D := [Vector3(x0, 0, z1), dp]
				tris.append_array([A, B, C, A, C, D])
	stats.water = tris.size() / 3
	var mi := MeshInstance3D.new(); mi.mesh = _uv_mesh(tris, mats.water, W + "sea.res")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, g, "Sea")
	_ribbon(g, "Stream", Layout.STREAM + [Vector2(8, -13)], 2.7, .75, mats.waterfall, 0.0)
	_ribbon(g, "LavaStream", Layout.LAVA, 1.9, .8, mats.lava, 1.0)
	# crater pool
	var pool := []
	var c := Vector3(Layout.VOLCANO.x, 18.7, Layout.VOLCANO.y)
	for j in 24:
		var t0 := TAU * j / 24; var t1 := TAU * (j + 1) / 24
		for r in 3:
			var r0 := r * 3.6; var r1 := (r + 1) * 3.6
			var P := [[r0, t0], [r1, t0], [r1, t1], [r0, t1]].map(func(q): return [c + Vector3(sin(q[1]) * q[0], 0, cos(q[1]) * q[0]), Vector2(q[1] / TAU * 9.0, q[0] * -3.0)])
			pool.append_array([P[0], P[2], P[1], P[0], P[3], P[2]])
	mi = MeshInstance3D.new(); mi.mesh = _uv_mesh(pool, mats.lava, W + "lava_pool.res")
	_own(mi, g, "LavaPool")

## Drapes a strip of flowing liquid over the terrain, always running downhill.
func _ribbon(g: Node3D, name: String, line: Array, width: float, lift: float, mat: Material, floor_y: float) -> void:
	var pts := []
	for k in line.size() - 1:
		var a: Vector2 = line[k]; var b: Vector2 = line[k + 1]
		var n := int(a.distance_to(b) / .8)
		for j in n: pts.append(a.lerp(b, float(j) / n))
	var ys := []
	var y := 999.0
	for p in pts:
		y = minf(y, maxf(WorldData.sample(H, p.x, p.y) + lift, floor_y + .06))
		ys.append(y)
	var tris := []; var row := []
	var run := 0.0
	for k in pts.size():
		var d: Vector2 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var s := Vector2(-d.y, d.x) * width * .5
		var push := Vector2.ZERO
		if k > 0:
			var drop: float = ys[k - 1] - ys[k]
			run += Vector2(.8, drop).length()
			push = d * clampf(drop * .35, 0, .7)
		var r := []
		for u in 4:
			var o := s * (u / 1.5 - 1.0)
			r.append([Vector3(pts[k].x + o.x + push.x, ys[k], pts[k].y + o.y + push.y), Vector2(u * width / 3.0, -run)])
		if k > 0:
			for u in 3: tris.append_array([row[u], row[u + 1], r[u + 1], row[u], r[u + 1], r[u]])
		row = r
	var mi := MeshInstance3D.new(); mi.mesh = _uv_mesh(tris, mat, W + name.to_lower() + ".res")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, g, name)

func _solid(shape: Shape3D, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new(); cs.shape = shape; cs.transform = xf
	_own(cs, solids)

func _cyl(r: float, hh: float) -> CylinderShape3D:
	var c := CylinderShape3D.new(); c.radius = r; c.height = hh; return c

func _box(s: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new(); b.size = s; return b

func _at(p: Vector2, dy := 0.0) -> Vector3:
	return Vector3(p.x, WorldData.sample(H, p.x, p.y) + dy, p.y)

func _prop(name: String, pos: Vector3, yaw := 0.0, sc := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = load(M + name + ".res")
	mi.position = pos; mi.rotation.y = yaw; mi.scale = Vector3.ONE * sc
	mi.visibility_range_end = 150.0
	_own(mi, root.get_node("Landmarks"), name.capitalize().replace(" ", ""))
	return mi

func _landmarks() -> void:
	_group("Landmarks")
	# ruins ring on the hill
	var c := Layout.HILL
	for j in 10:
		var t := TAU * j / 10.0 + .2
		var p := c + Vector2(sin(t), cos(t)) * 14.0
		if j == 7: continue
		var br := j % 3 == 1
		_prop("pillar_broken" if br else "pillar", _at(p, -.1), t)
		_solid(_cyl(.5, 2.4 if br else 5.0), Transform3D(Basis.IDENTITY, _at(p, 1.1 if br else 2.4)))
	for q in [[Vector2(64, -15.4), 2.19], [Vector2(6, 49.5), 2.79]]:
		var o := _at(q[0], -.2); var bs := Basis(Vector3.UP, q[1])
		_prop("arch", o, q[1])
		for sx in [1.9, -1.9]: _solid(_box(Vector3(1, 4, 1.1)), Transform3D(bs, o + bs * Vector3(sx, 1.8, 0)))
		_solid(_box(Vector3(4.4, .9, 1)), Transform3D(bs, o + Vector3(0, 4.5, 0)))
	# bridge over the river
	# the south bank is higher, so the deck slopes to meet both
	var by := 4.05
	var deck := Basis(Vector3.UP, -.15) * Basis(Vector3.RIGHT, -.19)
	_prop("bridge", Vector3(Layout.BRIDGE.x, by, Layout.BRIDGE.y)).basis = deck
	for j in 6:
		var u := (j + .5) / 6.0
		var bs := deck * Basis(Vector3.RIGHT, -cos(u * PI) * .09)
		_solid(_box(Vector3(2.4, .3, 3.0)), Transform3D(bs, Vector3(Layout.BRIDGE.x, by, Layout.BRIDGE.y) + deck * Vector3(0, sin(u * PI) * .5 - .16, (u - .5) * 17.0)))
	for camp in Layout.CAMPS:
		var p: Vector2 = camp[0]
		if camp[1] != "pwwe":
			_prop("tent", _at(p + Vector2(-5, -4)), .9)
			_solid(_box(Vector3(2.2, 2, 2.6)), Transform3D(Basis(Vector3.UP, .9), _at(p + Vector2(-5, -4), .9)))
		_prop("campfire", _at(p))
	for q in [[Vector2(-26, -58), 0], [Vector2(-10, -72), 1], [Vector2(-4, -57), 2]]:
		_prop("crystal", _at(q[0]), q[1], 1.5)
		_solid(_cyl(.7, 2), Transform3D(Basis.IDENTITY, _at(q[0], 1)))

func _scatter() -> void:
	var g := _group("Scatter")
	var r := RandomNumberGenerator.new(); r.seed = 77
	var lists := {} # [type, chunk] -> transforms
	var small := {grass = 1, grass_gold = 1, grass_teal = 1, grass_dusk = 1, flower_a = 1, flower_b = 1, flower_c = 1}
	var add := func(type: String, p: Vector3, sc: float) -> void:
		var size := 32.0 if small.has(type) else 64.0
		var key := [type, int((p.x + 128) / size), int((p.z + 128) / size), size]
		if not lists.has(key): lists[key] = []
		lists[key].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc * r.randf_range(.88, 1.15), sc)), p))
	var clear := func(p: Vector2, extra: float) -> bool:
		for c in Layout.CAMPS: if p.distance_to(c[0]) < 7.5 + extra: return false
		for w in Layout.WAYPOINTS: if p.distance_to(w) < 2.0 + extra: return false
		for s in Layout.SHARDS: if p.distance_to(Vector2(s.x, s.z)) < 1.0 + extra: return false
		if p.distance_to(Layout.HILL) < 16.0 and extra > 1.0: return false
		if p.distance_to(Layout.SPAWN) < 4.0 + extra: return false
		return Layout.path_dist(p.x, p.y) > 1.3 + extra * .5 and Layout.seg_dist(p, Layout.STREAM) > 1.8 + extra * .3 and Layout.seg_dist(p, Layout.LAVA) > 1.8 + extra * .3
	# trees, rocks and other solid props
	var z := -124.0
	var trees := 0
	while z < 124:
		var x := -124.0
		while x < 124:
			var p := Vector2(x + r.randf() * 5, z + r.randf() * 5)
			x += 5.0
			var y := WorldData.sample(H, p.x, p.y); var slope := WorldData.slope(H, p.x, p.y)
			if y < 1.7 or slope < .84 or not clear.call(p, 1.6): continue
			var b := Layout.biome(p.x, p.y)
			var dens := Layout.n1(p.x * 1.7 + 90, p.y * 1.7) * .5 + .5
			var roll := r.randf(); var o := Vector3(p.x, y - .05, p.y)
			var tree := {grass = .34, gold = .22, teal = .16, dusk = .4, ash = 0.0}[b] * smoothstep(.3, .7, dens) * 1.7 as float
			if roll < tree:
				var type: String = {grass = ["oak0", "oak1", "pine"], gold = ["autumn"], teal = ["pine"], dusk = ["prismtree"]}[b][r.randi() % (3 if b == "grass" else 1)]
				var sc := r.randf_range(.95, 1.45)
				add.call(type, o, sc); trees += 1
				_solid(_cyl(.28 * sc, 3.0), Transform3D(Basis.IDENTITY, o + Vector3(0, 1.4, 0)))
			elif roll > .93:
				var sc := r.randf_range(.7, 1.7)
				add.call({gold = "rock_warm", ash = "rock_ash"}.get(b, "rock"), o, sc)
				_solid(_cyl(.75 * sc, 1.5 * sc), Transform3D(Basis.IDENTITY, o + Vector3(0, .2 * sc, 0)))
			elif roll > .905 and b == "ash": add.call("crystal", o, r.randf_range(.5, .9))
			elif roll > .87 and b == "dusk":
				var sc := r.randf_range(1.0, 1.9)
				add.call("mushroom", o, sc)
			elif roll > .87 and b != "ash": add.call("bush", o, r.randf_range(.8, 1.4))
		z += 5.0
	stats.trees = trees
	# ground cover
	for n in 64000:
		var p := Vector2(r.randf_range(-120, 120), r.randf_range(-120, 120))
		var y := WorldData.sample(H, p.x, p.y)
		if y < 1.9 or WorldData.slope(H, p.x, p.y) < .86 or not clear.call(p, 0.0): continue
		var b := Layout.biome(p.x, p.y)
		if b == "ash": continue
		var patch := Layout.n2(p.x * 1.4 - 70, p.y * 1.4)
		if patch < -.12: continue
		if r.randf() < .045 + maxf(patch - .25, 0) * .5: add.call(["flower_a", "flower_b", "flower_c"][int(Layout.n1(p.x * 2, p.y * 2 + 60) * 4 + 6) % 3], Vector3(p.x, y, p.y), r.randf_range(.9, 1.4))
		else: add.call({grass = "grass", gold = "grass_gold", teal = "grass_teal", dusk = "grass_dusk"}[b], Vector3(p.x, y - .02, p.y), r.randf_range(.9, 1.6))
	var total := 0
	for key in lists:
		var L: Array = lists[key]
		var c := Vector3((key[1] + .5) * key[3] - 128, 0, (key[2] + .5) * key[3] - 128)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = load(M + key[0] + ".res")
		mm.instance_count = L.size(); total += L.size()
		for k in L.size(): mm.set_instance_transform(k, L[k].translated(-c))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = c
		if small.has(key[0]):
			mi.visibility_range_end = 52.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_own(mi, g, "Cover_%s_%d_%d" % [key[0], key[1], key[2]])
			mi.add_to_group("cover", true)
		else:
			mi.visibility_range_end = 105.0 if key[0] in ["bush", "mushroom", "crystal"] else 230.0
			_own(mi, g, "Prop_%s_%d_%d" % [key[0], key[1], key[2]])
	stats.scatter = total

func _minimap() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var wx := x - 127.5; var wz := y - 127.5
			var hh := WorldData.sample(H, wx, wz)
			var c: Color
			if hh < 0: c = Color("3a97b8").lerp(Color("1d5c8a"), clampf(-hh / 5.0, 0, 1))
			else:
				c = Pal.color(ground(wx, hh, wz, WorldData.slope(H, wx, wz)))
				var sh := clampf((WorldData.sample(H, wx + 2, wz + 2) - hh) * .16, -.3, .3)
				c = c.lightened(sh) if sh > 0 else c.darkened(-sh)
			if Layout.seg_dist(Vector2(wx, wz), Layout.STREAM) < 1.5 and hh > 0: c = Color("56b6cf")
			if (Layout.seg_dist(Vector2(wx, wz), Layout.LAVA) < 1.4 or Vector2(wx, wz).distance_to(Layout.VOLCANO) < 8.5) and hh > 0: c = Color("f7842a")
			img.set_pixel(x, y, c)
	img.save_png("res://assets/ui/map.png")
