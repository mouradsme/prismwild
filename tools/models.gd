class_name Models
## Original hero, enemy and prop models built with MeshKit.

# ---------------------------------------------------------------- heroes
# About 6.5 heads tall. Head centre and radius are the units for hair.

const HC := Vector3(0, 1.515, 0)
const HR := 0.115
## Head cross-sections: height, half-width, half-depth, forward offset
const HEAD_ROWS := [[1.384, .012, .012, .03], [1.398, .042, .048, .026], [1.43, .082, .09, .014], [1.47, .104, .112, .006],
	[1.52, .115, .12, 0.0], [1.575, .111, .117, 0.0], [1.618, .08, .085, 0.0], [1.642, .02, .02, 0.0]]

static func P(x: float, y: float, z: float) -> Vector3:
	return HC + Vector3(x, y, z) * HR

static func face_z(x: float, y: float) -> float:
	for i in HEAD_ROWS.size() - 1:
		var a: Array = HEAD_ROWS[i]; var b: Array = HEAD_ROWS[i + 1]
		if y <= b[0] or i == HEAD_ROWS.size() - 2:
			var t := clampf((y - a[0]) / (b[0] - a[0]), 0, 1)
			var rx := lerpf(a[1], b[1], t)
			return lerpf(a[3], b[3], t) + lerpf(a[2], b[2], t) * sqrt(maxf(0.0, 1.0 - (x / rx) * (x / rx)))
	return 0.0

## Flat shape laid onto the face, used for eyes, brows and mouth.
static func _decal(k: MeshKit, c: Vector2, poly: Array, idx: int, lift: float) -> void:
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(poly))
	for t in range(0, tris.size(), 3):
		var pp := []; var nn := []
		for q in 3:
			var p: Vector2 = c + poly[tris[t + q]]
			var z := face_z(p.x, p.y)
			var n := Vector3(p.x * 1.1, 0, maxf(z, .02)).normalized()
			pp.append(Vector3(p.x, p.y, z) + n * lift); nn.append(n)
		k.tri(pp, nn, [idx, idx, idx])

static func _oval(rx: float, ry: float, o := Vector2.ZERO, n := 12) -> Array:
	var a := []
	for j in n: a.append(o + Vector2(cos(TAU * j / n) * rx, sin(TAU * j / n) * ry))
	return a

static func _arc(r0: Vector2, r1: Vector2, from: float, to: float, sx: float, extra := []) -> Array:
	var a := []
	for j in 9: a.append(Vector2(cos(deg_to_rad(lerpf(from, to, j / 8.0))) * r1.x * sx, sin(deg_to_rad(lerpf(from, to, j / 8.0))) * r1.y))
	for e in extra: a.append(Vector2(e.x * sx, e.y))
	for j in 9: a.append(Vector2(cos(deg_to_rad(lerpf(to, from, j / 8.0))) * r0.x * sx, sin(deg_to_rad(lerpf(to, from, j / 8.0))) * r0.y))
	return a

static func _dims(build: int) -> Dictionary:
	if build == 0: return {sw = .136, ch = Vector2(.098, .082), wa = Vector2(.072, .06), hp = Vector2(.106, .085), ar = .035, lr = .064, bust = .012}
	return {sw = .158, ch = Vector2(.122, .088), wa = Vector2(.092, .07), hp = Vector2(.102, .084), ar = .043, lr = .07, bust = .003}

static func _body(k: MeshKit, s: Dictionary) -> void:
	k.skinned = true
	var d := _dims(s.build)
	var sw: float = d.sw; var ch: Vector2 = d.ch; var wa: Vector2 = d.wa; var hp: Vector2 = d.hp
	k.bone = Rig.HIPS; k.bone2 = Rig.CHEST
	k.loft([Vector3(0, .82, 0), Vector3(0, .9, 0), Vector3(0, .98, 0), Vector3(0, 1.05, 0), Vector3(0, 1.15, .004), Vector3(0, 1.24, d.bust), Vector3(0, 1.31, 0), Vector3(0, 1.352, -.004)],
		[hp * .7, hp, (hp + wa) * .5, wa, (wa + ch) * .5, ch, Vector2(sw * .9, .066), Vector2(.048, .044)],
		[s.hip_i, s.hip_i, s.torso_i, s.torso_i, s.torso_i, s.torso_i, s.collar_i], 12, true, true, [0, 0, .15, .5, .85, 1, 1, 1])
	k.bone2 = -1
	k.bone = Rig.CHEST
	k.kind = .25
	k.loft([Vector3(0, 1.335, -.004), Vector3(0, 1.42, .004)], [.034 if s.build == 0 else .04, .036 if s.build == 0 else .041], s.skin, 8)
	k.kind = 0
	var ar: float = d.ar
	for side in [[1.0, Rig.ARM_L, Rig.FORE_L, Rig.HAND_L], [-1.0, Rig.ARM_R, Rig.FORE_R, Rig.HAND_R]]:
		var x: float = side[0]
		k.bone = side[1]; k.bone2 = side[2]
		k.loft([Vector3(sw * .84 * x, 1.325, 0), Vector3((sw + .012) * x, 1.31, 0), Vector3((sw + .022) * x, 1.2, 0), Vector3((sw + .03) * x, 1.1, 0), Vector3((sw + .033) * x, 1.05, 0), Vector3((sw + .04) * x, .87, 0)],
			[ar * .9, ar * 1.1, ar, ar * .88, ar * .84, ar * .64], [s.sleeve_i, s.sleeve_i, s.sleeve_i, s.fore_i, s.fore_i], 8, true, true, [0, 0, 0, .4, 1, 1])
		k.bone2 = -1
		k.bone = side[3]
		k.ball(Vector3((sw + .043) * x, .805, .004), Vector3(.021, .05, .03), s.hand_i, 8, 6)
		k.ball(Vector3((sw + .026) * x, .82, .026), Vector3(.01, .024, .013), s.hand_i, 6, 4)
	var lr: float = d.lr
	for side in [[1.0, Rig.LEG_L, Rig.SHIN_L], [-1.0, Rig.LEG_R, Rig.SHIN_R]]:
		var x: float = side[0]
		k.bone = side[1]; k.bone2 = side[2]
		k.loft([Vector3(.07 * x, .88, 0), Vector3(.076 * x, .78, 0), Vector3(.078 * x, .6, .004), Vector3(.078 * x, .48, .008), Vector3(.078 * x, .42, .002), Vector3(.078 * x, .12, -.004)],
			[lr, lr * 1.02, lr * .82, lr * .68, lr * .66, lr * .48], [s.thigh_i, s.thigh_i, s.thigh_i, s.shin_i, s.shin_i], 9, true, true, [0, 0, .1, .5, 1, 1])
		k.bone2 = -1
		k.bone = side[2]
		var bt: float = s.boot_top
		k.loft([Vector3(.078 * x, bt + .025, .002), Vector3(.078 * x, bt, .002), Vector3(.078 * x, .2, -.002), Vector3(.078 * x, .07, 0)], [lr * .8, lr * .74, lr * .62, lr * .7], [s.trim_i, s.boot_i, s.boot_i], 9)
		k.loft([Vector3(.078 * x, .05, -.052), Vector3(.078 * x, .055, 0), Vector3(.08 * x, .046, .07), Vector3(.082 * x, .028, .122)], [Vector2(.036, .036), Vector2(.043, .046), Vector2(.04, .034), Vector2(.026, .016)], s.boot_i, 8)
		k.box(Vector3(.08 * x, .008, .03), Vector3(.062, .016, .17), k.col("leather0"))

static func _head(k: MeshKit, s: Dictionary) -> void:
	k.bone = Rig.HEAD; k.kind = .25
	var pts := []; var rs := []
	for r in HEAD_ROWS:
		pts.append(Vector3(0, r[0], r[3])); rs.append(Vector2(r[1], r[2]))
	k.loft(pts, rs, s.skin, 16)
	for sx in [1.0, -1.0]: k.ball(Vector3(.112 * sx, 1.488, -.006), Vector3(.013, .029, .02), s.skin, 6, 4)
	k.kind = .75
	var ink := k.col("black")
	var mid := Vector2(0, 1.487)
	for sx in [1.0, -1.0]: # brows
		_decal(k, mid, [Vector2(.02 * sx, .046 + s.tilt), Vector2(.05 * sx, .058), Vector2(.071 * sx, .05 - s.tilt * .5), Vector2(.05 * sx, .051), Vector2(.02 * sx, .04 + s.tilt)], s.brow, .003)
	_decal(k, Vector2(0, 1.424), [Vector2(-.011, .001), Vector2(0, -.0012), Vector2(.011, .001), Vector2(.004, -.0036), Vector2(-.004, -.0036)], k.col("lip"), .003)
	_decal(k, Vector2(0, 1.453), [Vector2(0, .004), Vector2(.003, -.002), Vector2(-.001, -.002)], k.col("lip"), .003)
	if s.blush:
		for sx in [1.0, -1.0]: _decal(k, Vector2(.062 * sx, 1.452), _oval(.016, .007), k.col("blush"), .0025)
	k.bone = Rig.EYES
	for sx in [1.0, -1.0]:
		var c := Vector2(.047 * sx, 1.487)
		_decal(k, c, _oval(.024, .03), k.col("white"), .0025)
		_decal(k, c, _oval(.0178, .0265, Vector2(-.002 * sx, -.002)), s.eye, .004)
		_decal(k, c, _oval(.0125, .012, Vector2(-.002 * sx, -.0135)), s.eye2, .0052)
		_decal(k, c, _oval(.0075, .013, Vector2(-.002 * sx, .002)), ink, .0064)
		_decal(k, c, _arc(Vector2(.0178, .0265), Vector2(.0178, .0265), 30, 150, 1.0, [Vector2(-.002 * sx - .0178, .008), Vector2(-.002 * sx + .0178, .008)]).map(func(q): return q + Vector2(-.002 * sx, -.002)), ink, .0046)
		k.glow = 1
		_decal(k, c, _oval(.006, .0078, Vector2(.0075, .012)), k.col("white"), .0078)
		_decal(k, c, _oval(.0032, .004, Vector2(-.008, -.013)), k.col("white"), .0078)
		k.glow = 0
		_decal(k, c, _arc(Vector2(.0245, .0295), Vector2(.0275, .038), 172, 8, sx, [Vector2(.037, .012)]), ink, .0085)
		_decal(k, c, _arc(Vector2(.021, .0285), Vector2(.021, .031), 222, 318, sx), ink, .0085)
	k.kind = 0

static func _skirt(k: MeshKit, rings: Array, cols: Array, sides: int, hem_w: float, inner: int) -> void:
	k.bone = Rig.HIPS
	var g := []; var nn := []; var ww := []
	for i in rings.size():
		var r: Array = rings[i]; var row := []; var nrow := []
		for j in sides:
			var t := TAU * (j + .5) / sides
			row.append(Vector3(sin(t) * r[1], r[0], cos(t) * r[2] + (r[3] if r.size() > 3 else 0.0)))
			nrow.append(Vector3(sin(t) * r[2], .3 * maxf(r[1], r[2]), cos(t) * r[1]).normalized())
		g.append(row); nn.append(nrow)
		ww.append(hem_w * pow(float(i) / (rings.size() - 1), 1.3))
	var z := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for i in rings.size() - 1:
		var ci: int = cols[mini(i, cols.size() - 1)]
		for j in sides:
			var j2 := (j + 1) % sides
			for t in [[[i, j], [i, j2], [i + 1, j2]], [[i, j], [i + 1, j2], [i + 1, j]]]:
				var pp := []; var n3 := []; var n4 := []; var w := []; var b := []
				for q in t:
					var v: Vector3 = g[q[0]][q[1]]
					pp.append(v); n3.append(nn[q[0]][q[1]]); n4.append(-nn[q[0]][q[1]]); w.append(ww[q[0]]); b.append(Rig.LEG_L if v.x > 0 else Rig.LEG_R)
				k.tri(pp, n3, [ci, ci, ci], w, z, b)
				k.tri(pp, n4, [inner, inner, inner], w, z, b)

## A tapering strand of hair along a curve from a through m (control point) to e.
static func _lock(k: MeshKit, a: Vector3, m: Vector3, e: Vector3, w: float, idx: int, th := .4, tip := -1) -> void:
	var out := Vector3(a.x - HC.x, 0, a.z - HC.z)
	k.loft_ref = out.normalized() if out.length() > .012 else Vector3.BACK
	var pts := []; var rs := []; var cs := []
	var prof := [.7, 1.0, .95, .78, .5, .04]
	for j in 6:
		var t := j / 5.0
		pts.append(a.lerp(m, t).lerp(m.lerp(e, t), t))
		rs.append(Vector2(w * prof[j], w * prof[j] * th))
		if j < 5: cs.append(tip if tip >= 0 and j >= 3 else idx)
	k.loft(pts, rs, cs, 6, true, true)
	k.loft_ref = Vector3.BACK

static func _scalp(k: MeshKit, hi: int, lo: int, back_y := -.75) -> void:
	k.bone = Rig.HEAD
	var f := func(d: Vector3) -> int:
		if d.z > .2 and d.y < .5 - d.z * .12: return -1
		if d.y < back_y: return -1
		if d.z > -.25 and absf(d.x) > .72 and d.y < -.2: return -1
		return hi if d.y > .3 else lo
	k.ball(HC + Vector3(0, .004, -.006), Vector3(HR * 1.07, HR * 1.14, HR * 1.09), hi, 18, 12, true, f)

## spec rows: x on the forehead, height of the tip, sideways sweep
static func _bangs(k: MeshKit, spec: Array, idx: int) -> void:
	k.bone = Rig.HEAD
	for q in spec:
		var x: float = q[0]; var x2: float = x + q[2]
		_lock(k, P(x * .5, 1.03, .36), P(x, .95, sqrt(maxf(.1, 1.25 - x * x)) * 1.04), P(x2 * 1.02, q[1], sqrt(maxf(.1, 1.32 - x2 * x2))), HR * .33, idx)

static func hair(k: MeshKit, style: int, hi: int, lo: int) -> void:
	k.skinned = true
	k.kind = .5
	var straight := [[-.74, -.2, 0.0], [-.45, -.02, 0.0], [-.15, .06, 0.0], [.15, .06, 0.0], [.45, -.02, 0.0], [.74, -.2, 0.0]]
	var swept := [[-.72, -.25, -.12], [-.42, .0, -.14], [-.12, .1, -.12], [.2, -.05, .1], [.5, -.18, .12], [.78, -.38, .08]]
	match style:
		0: # windswept
			_scalp(k, hi, lo)
			_bangs(k, swept, hi)
			for sx in [1.0, -1.0]: _lock(k, P(.9 * sx, .45, .2), P(1.22 * sx, -.1, .25), P(1.0 * sx, -.8, .32), HR * .28, lo)
			for q in [[0, .95, -.45, 0, 1.3, -1.45], [.55, .85, -.45, 1.0, 1.1, -1.35], [-.55, .85, -.45, -1.0, 1.1, -1.35], [.88, .35, -.6, 1.5, .25, -1.3], [-.88, .35, -.6, -1.5, .25, -1.3],
					[0, .35, -1.0, 0, .3, -1.9], [.5, -.3, -.9, 1.0, -.8, -1.5], [-.5, -.3, -.9, -1.0, -.8, -1.5], [0, -.5, -.95, 0, -1.3, -1.45]]:
				var a := Vector3(q[0], q[1], q[2]); var e := Vector3(q[3], q[4], q[5])
				_lock(k, P(a.x, a.y, a.z), HC + ((a + e) * .5 + Vector3(0, .28, 0)) * HR, P(e.x, e.y, e.z), HR * .36, hi if a.y > .2 else lo, .5)
		1: # long
			_scalp(k, hi, lo)
			_bangs(k, straight, hi)
			for sx in [1.0, -1.0]: _lock(k, P(.92 * sx, .5, .25), P(1.18 * sx, -1.2, .45), P(.95 * sx, -3.4, .6), HR * .3, lo)
			k.bone = Rig.TAIL
			k.loft([P(0, .5, -.85), P(0, -.6, -1.25), P(0, -2.2, -1.35), P(0, -4.0, -1.4), P(0, -5.6, -1.3), P(0, -6.7, -1.15)],
				[Vector2(.85, .4) * HR, Vector2(1.25, .5) * HR, Vector2(1.3, .42) * HR, Vector2(1.2, .36) * HR, Vector2(.9, .28) * HR, Vector2(.02, .02) * HR], [hi, lo, lo, lo, lo], 10)
			for sx in [1.0, -1.0]: _lock(k, P(.7 * sx, .2, -.8), P(1.5 * sx, -2.4, -1.3), P(1.1 * sx, -5.6, -1.2), HR * .4, lo)
		2: # ponytail
			_scalp(k, hi, lo)
			_bangs(k, swept, hi)
			for sx in [1.0, -1.0]: _lock(k, P(.9 * sx, .45, .2), P(1.2 * sx, -.4, .3), P(.98 * sx, -1.5, .38), HR * .26, lo)
			k.bone = Rig.TAIL
			k.kind = 0
			k.loft([P(0, .82, -.92), P(0, .95, -1.2)], [HR * .3, HR * .34], k.col("brass1"), 8)
			k.kind = .5
			k.loft([P(0, .9, -1.1), P(0, 1.3, -1.6), P(0, .8, -2.25), P(0, -.8, -2.6), P(0, -2.6, -2.45), P(0, -3.9, -2.1)],
				[HR * .3, HR * .5, HR * .56, HR * .48, HR * .34, HR * .02], [hi, hi, lo, lo, lo], 8)
		3: # bob
			_scalp(k, hi, lo, -.9)
			_bangs(k, straight, hi)
			for j in 9:
				var t := lerpf(1.1, TAU - 1.1, j / 8.0)
				var d := Vector2(sin(t), cos(t))
				_lock(k, P(d.x * .9, .45, d.y * .9), P(d.x * 1.3, -.45, d.y * 1.3), P(d.x * 1.02, -1.22, d.y * 1.02), HR * .42, lo)
		4: # twin tails
			_scalp(k, hi, lo)
			_bangs(k, straight, hi)
			for sx in [1.0, -1.0]: _lock(k, P(.9 * sx, .45, .2), P(1.2 * sx, -.3, .3), P(1.0 * sx, -1.2, .36), HR * .26, lo)
			k.bone = Rig.TAIL
			for sx in [1.0, -1.0]:
				k.kind = 0
				k.loft([P(.88 * sx, .68, -.4), P(1.12 * sx, .78, -.5)], [HR * .24, HR * .27], k.col("mc_b"), 7)
				k.kind = .5
				k.loft([P(1.0 * sx, .72, -.45), P(1.55 * sx, .9, -.6), P(1.9 * sx, -.2, -.7), P(1.85 * sx, -2.2, -.7), P(1.65 * sx, -4.0, -.6), P(1.55 * sx, -5.0, -.5)],
					[HR * .24, HR * .4, HR * .46, HR * .4, HR * .28, HR * .02], [hi, hi, lo, lo, lo], 7)
		5: # short
			_scalp(k, hi, lo, -.85)
			_bangs(k, [[-.78, -.05, -.1], [-.5, .3, -.2], [-.2, .42, -.25], [.1, .3, .25], [.42, .1, .2], [.75, -.1, .1]], hi)
			for sx in [1.0, -1.0]: _lock(k, P(.9 * sx, .4, .15), P(1.15 * sx, 0, .2), P(1.0 * sx, -.45, .25), HR * .24, lo)
			for j in 5:
				var t := lerpf(2.2, TAU - 2.2, j / 4.0)
				var d := Vector2(sin(t), cos(t))
				_lock(k, P(d.x * .85, .1, d.y * .85), P(d.x * 1.2, -.5, d.y * 1.2), P(d.x * 1.0, -1.02, d.y * 1.0), HR * .4, lo)
	k.kind = 0
	k.bone = Rig.HEAD

static func _weapon_space(k: MeshKit) -> void:
	k.bone = Rig.WEAPON
	# local +Y of the weapon points forward (+Z) from the fist
	k.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Rig.HERO[Rig.WEAPON][2])

static func _ribbon(k: MeshKit, pts: Array, w: float, cols: Array) -> void:
	k.bone = Rig.CAPE; k.bone2 = Rig.CAPE2
	var rs := []; var ws := []
	for j in pts.size():
		rs.append(Vector2(w * (.6 + .4 * j / (pts.size() - 1.0)), .008)); ws.append(clampf((j - 1.0) / (pts.size() - 2.0), 0, 1))
	k.loft(pts, rs, cols, 6, true, true, ws)
	k.bone2 = -1

static func mc_hair(style: int) -> MeshKit:
	var k := MeshKit.new()
	hair(k, style, k.col("mc_hair1"), k.col("mc_hair0"))
	return k

## The player's own hero. Colours come from mc_* palette entries, so one mesh serves every choice.
static func mc_body(build: int) -> MeshKit:
	var k := MeshKit.new()
	var A := k.col("mc_a"); var A2 := k.col("mc_a2"); var B := k.col("mc_b"); var skin := k.col("mc_skin")
	var L0 := k.col("leather0"); var L1 := k.col("leather1"); var br := k.col("brass1")
	var d := _dims(build)
	var sw: float = d.sw; var ch: Vector2 = d.ch; var wa: Vector2 = d.wa; var hp: Vector2 = d.hp
	_body(k, {build = build, skin = skin, hip_i = L0, torso_i = A, collar_i = A, sleeve_i = A, fore_i = skin, hand_i = L0, thigh_i = L0, shin_i = L0, boot_i = L1, boot_top = .43, trim_i = B})
	_head(k, {skin = skin, eye = k.col("mc_eye"), eye2 = k.col("mc_eye2"), brow = k.col("mc_hair0"), tilt = .002, blush = false})
	# tunic hem, belt and trim
	_skirt(k, [[1.03, wa.x * 1.06, wa.y * 1.08], [.94, hp.x * 1.1, hp.y * 1.15], [.84, hp.x * 1.24, hp.y * 1.4], [.775, hp.x * 1.32, hp.y * 1.55]], [A, A, A2], 12, .4, L0)
	k.bone = Rig.HIPS
	k.loft([Vector3(0, .995, 0), Vector3(0, 1.04, 0)], [wa * 1.14 + Vector2(.004, .004), wa * 1.12 + Vector2(.004, .004)], L1, 12)
	k.box(Vector3(0, 1.018, wa.y * 1.14 + .008), Vector3(.04, .04, .014), br)
	k.bone = Rig.CHEST
	k.box(Vector3(0, 1.15, (wa.y + ch.y) * .5 + .006), Vector3(.016, .19, .008), A2, Vector3(-.1, 0, 0))
	k.box(Vector3(0, 1.17, (wa.y + ch.y) * .5 + .012), Vector3(.03, .22, .008), L1, Vector3(-.08, 0, .62))
	k.glow = 1
	k.ball(Vector3(0, 1.235, ch.y + d.bust + .008), Vector3(.016, .02, .01), k.col("flame3"), 6, 4, false)
	k.glow = 0
	# scarf with two trailing ends
	k.loft([Vector3(0, 1.32, -.004), Vector3(0, 1.36, -.006), Vector3(0, 1.39, -.006)], [Vector2(.074, .068), Vector2(.08, .076), Vector2(.058, .056)], B, 10)
	k.ball(Vector3(.045, 1.335, .062), Vector3(.03, .026, .022), B, 7, 5)
	_ribbon(k, [Vector3(-.03, 1.36, -.07), Vector3(-.05, 1.25, -.12), Vector3(-.065, 1.1, -.15), Vector3(-.075, .96, -.165), Vector3(-.08, .88, -.17)], .05, [B, B, B, A2])
	_ribbon(k, [Vector3(.03, 1.36, -.07), Vector3(.05, 1.27, -.115), Vector3(.062, 1.14, -.14), Vector3(.07, 1.02, -.155), Vector3(.074, .95, -.16)], .05, [B, B, B, A2])
	# one pauldron, bracers, boot cuffs
	k.bone = Rig.ARM_R
	k.ball(Vector3(-(sw + .014), 1.322, 0), Vector3(.054, .042, .056), k.col("metal1"), 9, 6, true, Callable(), 0.0, -.2)
	k.loft([Vector3(-(sw + .018), 1.3, 0), Vector3(-(sw + .02), 1.283, 0)], [.052, .054], br, 9)
	for x in [1.0, -1.0]:
		k.bone = Rig.FORE_L if x > 0 else Rig.FORE_R
		k.loft([Vector3((sw + .033) * x, 1.03, 0), Vector3((sw + .036) * x, .96, 0), Vector3((sw + .04) * x, .885, 0)], [d.ar * .98, d.ar * .9, d.ar * .82], L1, 8)
		for y in [1.03, .89]: k.loft([Vector3((sw + .034) * x, y, 0), Vector3((sw + .034) * x, y - .014, 0)], [d.ar * 1.02, d.ar * 1.02], br, 8)
	# sword with a flame core
	_weapon_space(k)
	k.loft([Vector3(0, -.13, 0), Vector3(0, .1, 0)], [.016, .016], L0, 6)
	k.ball(Vector3(0, -.15, 0), Vector3(.028, .028, .028), br, 6, 4, false)
	k.box(Vector3(0, .115, 0), Vector3(.2, .032, .046), br, Vector3.ZERO, .8)
	k.blade(Vector3(0, .13, 0), .88, .13, .03, k.col("metal0"), k.col("metal2"))
	k.glow = 1
	for j in 7: k.box(Vector3(0, .2 + j * .087, 0), Vector3(.022, .07, .036 - j * .001), k.col("flame%d" % j))
	return k

static func nerin() -> MeshKit:
	var k := MeshKit.new()
	var A := k.col("nerin_a"); var B := k.col("nerin_b"); var C := k.col("nerin_c"); var skin := k.col("skin0"); var br := k.col("brass1")
	var d := _dims(0)
	var sw: float = d.sw; var ch: Vector2 = d.ch; var wa: Vector2 = d.wa; var hp: Vector2 = d.hp
	_body(k, {build = 0, skin = skin, hip_i = C, torso_i = C, collar_i = C, sleeve_i = skin, fore_i = B, hand_i = skin, thigh_i = skin, shin_i = C, boot_i = A, boot_top = .3, trim_i = br})
	_head(k, {skin = skin, eye = k.col("eye_n"), eye2 = k.col("eye_n2"), brow = k.col("nerin_hair0"), tilt = -.002, blush = true})
	hair(k, 1, k.col("nerin_hair1"), k.col("nerin_hair0"))
	# layered skirt that follows the legs
	_skirt(k, [[1.035, wa.x * 1.06, wa.y * 1.08], [.95, hp.x * 1.2, hp.y * 1.3], [.82, hp.x * 1.55, hp.y * 1.8], [.68, hp.x * 1.85, hp.y * 2.2], [.655, hp.x * 1.9, hp.y * 2.26]], [B, B, B, br], 14, .55, A)
	_skirt(k, [[1.04, wa.x * 1.1, wa.y * 1.12], [.97, hp.x * 1.26, hp.y * 1.36], [.9, hp.x * 1.45, hp.y * 1.62], [.875, hp.x * 1.5, hp.y * 1.68]], [A, A, k.col("tide4")], 14, .3, A)
	k.bone = Rig.HIPS
	k.loft([Vector3(0, 1.0, 0), Vector3(0, 1.045, 0)], [wa * 1.16 + Vector2(.004, .004), wa * 1.14 + Vector2(.004, .004)], br, 12)
	# bow at the back with long ends
	k.bone = Rig.HIPS
	for sx in [1.0, -1.0]: k.ball(Vector3(.05 * sx, 1.03, -(wa.y + .035)), Vector3(.05, .03, .022), B, 7, 5)
	# capelet and brooch
	k.bone = Rig.CHEST
	k.loft([Vector3(0, 1.375, -.004), Vector3(0, 1.335, -.004), Vector3(0, 1.26, -.002), Vector3(0, 1.235, -.002)], [Vector2(.05, .05), Vector2(sw * 1.0, .084), Vector2(sw * 1.3, .116), Vector2(sw * 1.34, .12)], [A, A, br], 14)
	k.glow = 1
	k.ball(Vector3(0, 1.3, .1), Vector3(.018, .023, .012), k.col("tide3"), 6, 4, false)
	k.glow = 0
	# wide sleeves from the elbow
	for x in [1.0, -1.0]:
		k.bone = Rig.FORE_L if x > 0 else Rig.FORE_R
		k.loft([Vector3((sw + .032) * x, 1.07, 0), Vector3((sw + .036) * x, .98, 0), Vector3((sw + .041) * x, .875, 0), Vector3((sw + .041) * x, .862, 0)], [.036, .05, .074, .076], [B, B, br], 9)
		k.bone = Rig.ARM_L if x > 0 else Rig.ARM_R
		k.loft([Vector3((sw + .029) * x, 1.115, 0), Vector3((sw + .03) * x, 1.095, 0)], [.039, .039], br, 8)
	# circlet gem and fin ornaments
	k.bone = Rig.HEAD
	k.glow = 1
	k.ball(P(0, .62, 1.06), Vector3(.012, .017, .008), k.col("tide3"), 6, 4, false)
	k.glow = 0
	for sx in [1.0, -1.0]:
		k.xf = Transform3D(Basis.from_euler(Vector3(-.3, 1.25 * sx, 0)), P(1.12 * sx, .35, -.1))
		k.plate([Vector2(-.016, -.024), Vector2(.024, -.016), Vector2(.016, .024), Vector2(.04, .072), Vector2(.0, .056), Vector2(-.008, .104), Vector2(-.032, .04)], .011, B, k.col("tide3"))
		k.xf = Transform3D.IDENTITY
	# crescent staff
	_weapon_space(k)
	k.loft([Vector3(0, -.62, 0), Vector3(0, -.58, 0), Vector3(0, .5, 0)], [.004, .015, .015], [br, k.col("wood2")], 6)
	k.loft([Vector3(0, .46, 0), Vector3(0, .52, 0), Vector3(0, .55, 0)], [.017, .032, .013], br, 6)
	var cres := []
	for j in 9:
		var t := lerpf(-2.35, 2.35, j / 8.0)
		cres.append(Vector2(sin(t) * .14, .69 - cos(t) * .14))
	for j in range(8, -1, -1):
		var t := lerpf(-2.35, 2.35, j / 8.0)
		cres.append(Vector2(sin(t) * .108, .705 - cos(t) * (.095 + .015 * absf(sin(t)))))
	k.plate(cres, .028, br, k.col("brass2"))
	k.glow = 1
	k.ball(Vector3(0, .7, 0), Vector3(.06, .06, .06), 0, 8, 6, false, func(v: Vector3) -> int: return Pal.i("tide%d" % int(posmod(v.y * 4.0 + v.x * 2.0, 8.0))))
	return k

static func vesk() -> MeshKit:
	var k := MeshKit.new()
	var A := k.col("vesk_a"); var B := k.col("vesk_b"); var C := k.col("vesk_c"); var skin := k.col("skin2"); var D := k.col("vesk_hair0")
	var d := _dims(1)
	var sw: float = d.sw; var ch: Vector2 = d.ch; var wa: Vector2 = d.wa; var hp: Vector2 = d.hp
	_body(k, {build = 1, skin = skin, hip_i = D, torso_i = A, collar_i = B, sleeve_i = skin, fore_i = D, hand_i = D, thigh_i = D, shin_i = D, boot_i = A, boot_top = .4, trim_i = C})
	_head(k, {skin = skin, eye = k.col("eye_v"), eye2 = k.col("eye_v2"), brow = D, tilt = .005, blush = false})
	hair(k, 2, k.col("vesk_hair1"), D)
	k.bone = Rig.HEAD
	for sx in [1.0, -1.0]: # horns
		k.loft([P(.6 * sx, .95, .1), P(.95 * sx, 1.45, -.05), P(1.15 * sx, 2.1, .05), P(1.05 * sx, 2.6, .3)], [.02, .019, .012, .001], [C, C, k.col("brass2")], 6, false)
	# sash, high collar, waist cloth
	k.bone = Rig.CHEST
	k.box(Vector3(0, 1.17, ch.y + .004), Vector3(.03, .3, .012), C, Vector3(-.03, 0, .72))
	k.box(Vector3(0, 1.17, -(ch.y + .002)), Vector3(.03, .3, .012), C, Vector3(.03, 0, .72))
	k.loft([Vector3(0, 1.34, -.006), Vector3(0, 1.385, -.01), Vector3(0, 1.43, -.022)], [Vector2(.07, .062), Vector2(.058, .056), Vector2(.07, .068)], B, 10, false)
	_skirt(k, [[1.03, wa.x * 1.06, wa.y * 1.1], [.95, hp.x * 1.14, hp.y * 1.2], [.82, hp.x * 1.3, hp.y * 1.5], [.72, hp.x * 1.38, hp.y * 1.7], [.7, hp.x * 1.4, hp.y * 1.73]], [B, B, B, C], 12, .5, A)
	k.bone = Rig.HIPS
	k.loft([Vector3(0, .995, 0), Vector3(0, 1.045, 0)], [wa * 1.13 + Vector2(.004, .004), wa * 1.11 + Vector2(.004, .004)], C, 12)
	k.glow = 1
	for sx in [1.0, -1.0]:
		k.bone = Rig.ARM_L if sx > 0 else Rig.ARM_R
		k.loft([Vector3((sw + .024) * sx, 1.19, 0), Vector3((sw + .026) * sx, 1.17, 0)], [.046, .046], k.col("storm2"), 8)
		k.bone = Rig.SHIN_L if sx > 0 else Rig.SHIN_R
		k.box(Vector3(.078 * sx, .3, .05), Vector3(.016, .12, .01), k.col("storm3"))
	k.glow = 0
	# short cape on one shoulder
	k.bone = Rig.CAPE; k.bone2 = Rig.CAPE2
	k.loft([Vector3(.07, 1.34, -.075), Vector3(.085, 1.22, -.125), Vector3(.092, 1.05, -.155), Vector3(.098, .86, -.175), Vector3(.098, .8, -.18)], [Vector2(.085, .018), Vector2(.115, .013), Vector2(.13, .011), Vector2(.145, .01), Vector2(.145, .008)], [B, B, B, C], 8, false, true, [0, 0, .5, 1, 1])
	k.bone2 = -1
	# spear
	_weapon_space(k)
	k.loft([Vector3(0, -.75, 0), Vector3(0, -.68, 0), Vector3(0, .62, 0)], [.003, .014, .014], [k.col("brass1"), D], 6)
	k.loft([Vector3(0, .55, 0), Vector3(0, .61, 0), Vector3(0, .65, 0)], [.015, .03, .019], k.col("brass1"), 6)
	k.blade(Vector3(0, .63, 0), .4, .1, .028, B, k.col("metal2"), .5)
	for sx in [1.0, -1.0]:
		k.plate([Vector2(.02 * sx, .66), Vector2(.1 * sx, .7), Vector2(.12 * sx, .82), Vector2(.075 * sx, .74), Vector2(.02 * sx, .72)], .018, k.col("metal2"), k.col("brass1"))
	k.glow = 1
	for j in 5: k.box(Vector3(0, .69 + j * .055, 0), Vector3(.018, .045, .032), k.col("storm%d" % j))
	return k

static func glider() -> MeshKit:
	var k := MeshKit.new()
	# two feathered wings; each feather is one step of the prism cycle
	for sx in [1.0, -1.0]:
		for j in 6:
			var t := j / 5.0
			var root := Vector3(.06 * sx + .16 * t * sx, .1 - .02 * t, -.05)
			var tip := Vector3((.45 + 1.0 * t) * sx, .16 + .22 * sin(t * 2.4), -.75 + .75 * t)
			var side := Vector3(.1 * sx, 0, .13)
			var up := Vector3(0, 1, 0)
			k.glow = .35
			for s in [1.0, -1.0]:
				k.quad(root, root + side * .6, tip.lerp(root, .12) + side, tip, up * s, k.col("prism%d" % j))
			k.glow = 0
			k.loft([root, root.lerp(tip, .5) + Vector3(0, .012, 0), tip], [.014, .011, .003], k.col("brass1"), 5)
	k.loft([Vector3(-.3, .09, -.04), Vector3(0, .12, -.04), Vector3(.3, .09, -.04)], [.018, .024, .018], k.col("wood0"), 6)
	return k

static func puffling() -> MeshKit:
	var k := MeshKit.new()
	k.ao = Vector3(0, .5, .65)
	k.loft([Vector3(0, .06, 0), Vector3(0, .14, 0), Vector3(0, .32, 0), Vector3(0, .5, 0), Vector3(0, .6, 0)], [.2, .29, .31, .25, .18], k.col("puff2"), 12)
	# cap with spots
	k.loft([Vector3(0, .46, 0), Vector3(0, .44, 0), Vector3(0, .52, 0), Vector3(0, .68, 0), Vector3(0, .82, -.01), Vector3(0, .9, -.02)], [.2, .5, .54, .46, .27, .04], [k.col("puff3"), k.col("puff0"), k.col("puff0"), k.col("puff1"), k.col("puff1")], 14)
	for q in [[.5, .62, .1], [1.7, .7, .075], [2.8, .6, .11], [4.0, .68, .085], [5.2, .61, .1], [0.0, .87, .09]]:
		var r := .47 if q[1] < .65 else (.4 if q[1] < .8 else .06)
		k.ball(Vector3(sin(q[0]) * r, q[1], cos(q[0]) * r), Vector3(q[2], q[2] * .8, q[2]), k.col("petal3"), 7, 4)
	for sx in [1.0, -1.0]:
		k.ball(Vector3(.12 * sx, .33, .285), Vector3(.042, .062, .025), k.col("black"), 8, 5)
		k.ball(Vector3(.105 * sx, .355, .308), Vector3(.014, .018, .01), k.col("white"), 5, 3)
		k.box(Vector3(.12 * sx, .415, .28), Vector3(.1, .02, .03), k.col("puff3"), Vector3(0, .3 * sx, -.35 * sx))
		k.ball(Vector3(.13 * sx, .05, .06), Vector3(.09, .06, .13), k.col("puff3"), 7, 4)
		k.ball(Vector3(.3 * sx, .27, .06), Vector3(.05, .08, .05), k.col("puff2"), 6, 4)
	k.ball(Vector3(0, .25, .3), Vector3(.04, .025, .015), k.col("puff3"), 6, 4)
	return k

static func husk() -> MeshKit:
	var k := MeshKit.new()
	k.skinned = true
	var g := [k.col("husk0"), k.col("husk1"), k.col("husk2")]
	var f := func(d: Vector3) -> int:
		return Pal.i("moss") if d.y > .72 else g[1 if d.y > -.2 else 0]
	k.bone = Rig.H_BODY
	k.ball(Vector3(0, 1.12, 0), Vector3(.56, .52, .42), 0, 9, 6, false, f, .12)
	k.ball(Vector3(0, .72, .02), Vector3(.36, .24, .3), g[0], 8, 4, false, Callable(), .1)
	k.glow = 1
	for j in 5:
		var t := -1.0 + j * .5
		k.box(Vector3(sin(t) * .24, 1.08 + cos(t * 2.0) * .12, .43 - absf(t) * .03), Vector3(.045, .15, .06), k.col("flame%d" % j), Vector3(0, 0, t * .7))
	k.glow = 0
	k.ball(Vector3(.3, 1.52, -.1), Vector3(.2, .17, .2), g[2], 7, 4, false, f, .1)
	k.ball(Vector3(-.34, 1.46, -.06), Vector3(.17, .15, .19), g[2], 7, 4, false, f, .1)
	k.bone = Rig.H_HEAD
	k.ball(Vector3(0, 1.58, .2), Vector3(.22, .2, .21), 0, 8, 5, false, f, .08)
	k.box(Vector3(0, 1.64, .37), Vector3(.36, .07, .1), g[0], Vector3(.2, 0, 0))
	k.glow = 1
	for sx in [1.0, -1.0]: k.box(Vector3(.085 * sx, 1.56, .39), Vector3(.075, .045, .04), k.col("flame1"), Vector3(0, 0, .25 * sx))
	k.glow = 0
	for q in [[1.0, Rig.H_ARM_L], [-1.0, Rig.H_ARM_R]]:
		var x: float = q[0]
		k.bone = q[1]
		k.ball(Vector3(.66 * x, 1.16, 0), Vector3(.17, .24, .18), g[1], 7, 4, false, Callable(), .1)
		k.ball(Vector3(.72 * x, .72, .05), Vector3(.24, .3, .25), 0, 8, 5, false, f, .12)
		k.box(Vector3(.72 * x, .43, .1), Vector3(.32, .16, .32), g[0], Vector3(0, .2 * x, 0), 1.15)
	for q in [[1.0, Rig.H_LEG_L], [-1.0, Rig.H_LEG_R]]:
		k.bone = q[1]
		k.box(Vector3(.26 * q[0], .3, 0), Vector3(.3, .5, .32), g[0], Vector3(0, .15 * q[0], 0), .8, g[1])
		k.box(Vector3(.27 * q[0], .07, .06), Vector3(.38, .15, .46), g[1], Vector3(0, .15 * q[0], 0), .85)
	return k

static func wisp() -> MeshKit:
	var k := MeshKit.new()
	var a := k.col("wisp0"); var b := k.col("wisp1")
	k.loft([Vector3(0, .02, -.12), Vector3(.02, .18, -.06), Vector3(0, .42, 0), Vector3(0, .72, 0), Vector3(0, .95, -.01), Vector3(0, 1.14, -.05), Vector3(0, 1.26, -.16)], [.01, .1, .24, .3, .26, .13, .005], [a, a, b, b, b, b], 10, false)
	k.ball(Vector3(0, .82, .14), Vector3(.2, .22, .16), k.col("black"), 10, 6)
	k.glow = 1
	for sx in [1.0, -1.0]:
		k.ball(Vector3(.075 * sx, .84, .29), Vector3(.032, .05, .02), k.col("flame0"), 6, 4)
		k.loft([Vector3(.34 * sx, .75, .05), Vector3(.42 * sx, .62, .1), Vector3(.4 * sx, .45, .14)], [.004, .06, .004], k.col("flame2"), 5, false)
	for j in 6:
		var t := TAU * j / 6.0
		k.loft([Vector3(sin(t) * .42, .28, cos(t) * .42), Vector3(sin(t) * .44, .34, cos(t) * .44), Vector3(sin(t) * .42, .44, cos(t) * .42)], [.002, .032, .002], k.col("flame%d" % j), 4, false)
	return k

# ---------------------------------------------------------------- props

static func oak(seed_: int, leaves: Array, trunk := ["bark0", "bark1"], glow := 0.0) -> MeshKit:
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new(); r.seed = seed_
	var bend := Vector3(r.randf_range(-.3, .3), 0, r.randf_range(-.3, .3))
	k.loft([Vector3(0, -.4, 0), Vector3(0, .25, 0), bend * .4 + Vector3(0, 1.3, 0), bend + Vector3(0, 2.5, 0)], [.42, .24, .18, .12], [k.col(trunk[0]), k.col(trunk[1]), k.col(trunk[1])], 6, false)
	k.sway = .5; k.sway_y0 = 1.5; k.sway_y1 = 4.5
	k.ao = Vector3(1.6, 3.6, .62)
	k.glow = glow
	var f := func(d: Vector3) -> int: return Pal.i(leaves[0 if d.y < -.15 else (1 if d.y < .55 else 2)])
	k.ball(bend + Vector3(0, 3.0, 0), Vector3(1.25, .95, 1.2), 0, 9, 6, true, f, .13)
	for j in 3:
		var t := TAU * j / 3.0 + r.randf() * .9
		k.ball(bend + Vector3(sin(t) * .85, 2.45 + r.randf() * .7, cos(t) * .85), Vector3(.8, .62, .8), 0, 8, 5, true, f, .12)
	return k

static func pine(seed_: int) -> MeshKit:
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new(); r.seed = seed_
	k.loft([Vector3(0, -.4, 0), Vector3(0, .3, 0), Vector3(0, 1.6, 0)], [.32, .18, .12], k.col("bark0"), 6, false)
	k.sway = .35; k.sway_y0 = 1; k.sway_y1 = 5
	k.ao = Vector3(.7, 3.5, .7)
	for j in 4:
		var y := .85 + j * .95; var rad := 1.25 - j * .27
		k.loft([Vector3(0, y, 0), Vector3(r.randf() * .06, y + .25, 0), Vector3(0, y + 1.35, 0)], [rad, rad * .86, .03], [k.col("pine0"), k.col("pine%d" % (1 if j < 2 else 2))], 7, false, true, [], r.randf() * 2)
	return k

static func rock(seed_: int, cols: Array) -> MeshKit:
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new(); r.seed = seed_
	var f := func(d: Vector3) -> int: return Pal.i(cols[2 if d.y > .5 else (1 if d.x + d.z > -.2 else 0)])
	k.ao = Vector3(-.1, .5, .7)
	k.ball(Vector3(r.randf(), .25, 0) * Vector3(.1, 1, 1), Vector3(.8, .75, .65), 0, 7, 4, false, f, .2)
	k.ball(Vector3(.6, .1, .3), Vector3(.42, .4, .4), 0, 6, 3, false, f, .2)
	return k

static func bush() -> MeshKit:
	var k := MeshKit.new()
	k.sway = .2; k.sway_y1 = .8; k.ao = Vector3(0, .5, .6)
	var f := func(d: Vector3) -> int: return Pal.i("leaf0" if d.y < 0 else ("leaf1" if d.y < .6 else "leaf2"))
	k.ball(Vector3(0, .32, 0), Vector3(.55, .42, .5), 0, 7, 4, true, f, .15)
	k.ball(Vector3(.42, .22, .15), Vector3(.36, .3, .36), 0, 6, 4, true, f, .15)
	k.glow = .2
	for q in [[.1, .72, .1], [-.3, .52, .3], [.5, .5, .3], [.2, .5, .46]]:
		k.ball(Vector3(q[0], q[1], q[2]), Vector3(.05, .05, .05), k.col("petal0"), 5, 3, false)
	return k

static func grass(cols: Array) -> MeshKit:
	var k := MeshKit.new()
	k.sway = 1.0; k.sway_y1 = .5; k.ao = Vector3(0, .35, .78)
	var r := RandomNumberGenerator.new(); r.seed = 5
	for j in 6:
		var t := r.randf() * TAU; var q := Vector3(sin(t), 0, cos(t)) * r.randf_range(.03, .26)
		var s := Vector3(cos(t * 3.1), 0, sin(t * 3.1)) * .045
		var tip := q * 1.7 + Vector3(0, r.randf_range(.24, .46), 0)
		k.tri([q - s, q + s, tip], [Vector3.UP, Vector3.UP, Vector3.UP], [k.col(cols[0]), k.col(cols[0]), k.col(cols[1])])
	return k

static func flower(col: String) -> MeshKit:
	var k := MeshKit.new()
	k.sway = .8; k.sway_y1 = .5
	for q in [[0, 0, .42], [.2, .12, .32], [-.14, .16, .36]]:
		var p := Vector3(q[0], q[2], q[1])
		k.loft([Vector3(q[0], 0, q[1]), p], [.012, .01], k.col("leaf1"), 3, false, false)
		for j in 5:
			var t := TAU * j / 5.0
			var d := Vector3(sin(t), .35, cos(t)); var e := Vector3(cos(t), 0, -sin(t)) * .04
			k.flat(p, p + d * .07 + e, p + d * .11, Vector3.UP, k.col(col))
			k.flat(p, p + d * .07 - e, p + d * .11, Vector3.UP, k.col(col))
		k.ball(p + Vector3(0, .015, 0), Vector3(.025, .02, .025), k.col("petal1"), 5, 3, false)
	return k

static func mushroom() -> MeshKit:
	var k := MeshKit.new()
	for q in [[0, 0, 1.0], [.5, .25, .6], [-.35, .35, .45]]:
		var s: float = q[2]; var o := Vector3(q[0], 0, q[1])
		k.loft([o + Vector3(0, -.1, 0), o + Vector3(0, .5, 0) * s, o + Vector3(0, .9, 0) * s], [.16 * s, .11 * s, .09 * s], k.col("bark2"), 7)
		k.glow = .55
		k.loft([o + Vector3(0, .78, 0) * s, o + Vector3(0, .76, 0) * s, o + Vector3(0, .92, 0) * s, o + Vector3(0, 1.15, 0) * s, o + Vector3(0, 1.24, 0) * s], [.1 * s, .5 * s, .52 * s, .3 * s, .03 * s], [k.col("prism0"), k.col("prism2"), k.col("prism4"), k.col("prism6")], 9)
		k.glow = 0
	return k

static func crystal() -> MeshKit:
	var k := MeshKit.new()
	k.glow = .7
	for q in [[0, 0, 1.5, 0, 0, .3], [.35, .1, .9, .4, .1, .2], [-.3, .2, 1.05, -.35, .15, .22], [.05, -.35, .7, .05, -.45, .18]]:
		var a := Vector3(q[0], -.2, q[1]); var d := Vector3(q[3], 1.2, q[4]).normalized()
		var h: float = q[2]
		var pts := []; var rs := []; var cs := []
		for j in 5:
			pts.append(a + d * h * j / 5.0); rs.append(q[5] * (.8 + .2 * j / 4.0)); cs.append(k.col("crystal%d" % j))
		pts.append(a + d * h * 1.12); rs.append(.01)
		k.loft(pts, rs, cs, 6, false)
	return k

static func pillar(broken: bool) -> MeshKit:
	var k := MeshKit.new()
	var s := [k.col("stone0"), k.col("stone1"), k.col("stone2")]
	k.box(Vector3(0, .1, 0), Vector3(1.3, .5, 1.3), s[0], Vector3.ZERO, .92, s[1])
	k.box(Vector3(0, .42, 0), Vector3(1.05, .22, 1.05), s[1], Vector3.ZERO, .9, s[2])
	var h := 1.7 if broken else 4.2
	k.loft([Vector3(0, .5, 0), Vector3(0, .5 + h * .5, 0), Vector3(0, .5 + h, 0)], [.42, .39, .36], [s[1], s[2]], 8, false)
	k.glow = .9
	k.loft([Vector3(0, .95, 0), Vector3(0, 1.1, 0)], [.425, .425], k.col("rune2"), 8, false)
	k.glow = 0
	if broken:
		k.loft([Vector3(0, .5 + h, 0), Vector3(.12, .75 + h, 0)], [.36, .12], s[2], 8, false)
		k.ball(Vector3(.9, .15, .5), Vector3(.35, .3, .3), s[1], 6, 3, false, Callable(), .15)
	else:
		k.box(Vector3(0, .62 + h, 0), Vector3(.85, .25, .85), s[1], Vector3.ZERO, 1.2, k.col("moss"))
	return k

static func arch() -> MeshKit:
	var k := MeshKit.new()
	var s := [k.col("stone0"), k.col("stone1"), k.col("stone2")]
	for sx in [1.0, -1.0]:
		k.box(Vector3(1.9 * sx, 1.6, 0), Vector3(.9, 3.6, 1.0), s[1], Vector3.ZERO, .94, s[2])
		k.box(Vector3(1.9 * sx, .1, 0), Vector3(1.25, .5, 1.35), s[0], Vector3.ZERO, .95, s[1])
		k.glow = .9
		for j in 4: k.box(Vector3(1.9 * sx, 1.0 + j * .5, .5), Vector3(.14, .3, .04), k.col("rune%d" % j))
		k.glow = 0
	for j in 7:
		var t := lerpf(-1.35, 1.35, j / 6.0)
		k.box(Vector3(sin(t) * 1.95, 3.1 + cos(t) * 1.5, 0), Vector3(.86, .8, .95), s[1 + j % 2], Vector3(0, 0, -t), 1.12)
	k.box(Vector3(0, 5.0, 0), Vector3(1.1, .22, 1.1), k.col("moss"), Vector3.ZERO, .8)
	return k

static func waypoint() -> MeshKit:
	var k := MeshKit.new()
	var s := [k.col("stone0"), k.col("stone1"), k.col("stone2")]
	k.loft([Vector3(0, -.4, 0), Vector3(0, .15, 0), Vector3(0, .22, 0)], [1.7, 1.6, 1.45], [s[0], s[1]], 8, false)
	k.loft([Vector3(0, .2, 0), Vector3(0, .38, 0), Vector3(0, .44, 0)], [1.05, 1.0, .9], [s[1], s[2]], 8, false)
	k.loft([Vector3(0, .4, 0), Vector3(0, 1.6, 0), Vector3(0, 1.75, 0)], [.34, .24, .3], [s[1], s[2]], 6, false)
	k.glow = 1
	for j in 8:
		var t := TAU * j / 8.0
		k.box(Vector3(sin(t) * 1.28, .225, cos(t) * 1.28), Vector3(.34, .03, .14), k.col("rune%d" % j), Vector3(0, t, 0))
	for j in 5: k.box(Vector3(0, .65 + j * .2, .3 - j * .017), Vector3(.1, .13, .03), k.col("rune%d" % (7 - j)))
	return k

static func waypoint_core() -> MeshKit:
	var k := MeshKit.new()
	k.glow = 1
	k.loft([Vector3(0, -.42, 0), Vector3(0, -.05, 0), Vector3(0, .05, 0), Vector3(0, .5, 0)], [.01, .24, .24, .01], [k.col("rune1"), k.col("rune3"), k.col("rune5")], 6, false)
	return k

static func shard() -> MeshKit:
	var k := MeshKit.new()
	k.glow = 1
	k.loft([Vector3(0, -.32, 0), Vector3(0, -.12, 0), Vector3(0, .1, 0), Vector3(0, .36, 0)], [.01, .15, .17, .01], [k.col("prism0"), k.col("prism3"), k.col("prism6")], 5, false)
	for j in 3:
		var t := TAU * j / 3.0
		k.box(Vector3(sin(t) * .32, 0, cos(t) * .32), Vector3(.05, .1, .05), k.col("prism%d" % (j * 2)), Vector3(.6, t, .6))
	return k

static func chest_base() -> MeshKit:
	var k := MeshKit.new()
	k.box(Vector3(0, .24, 0), Vector3(.9, .48, .6), k.col("wood1"), Vector3.ZERO, 1.05)
	for x in [-.36, .36]: k.box(Vector3(x, .24, 0), Vector3(.1, .5, .64), k.col("brass0"), Vector3.ZERO, 1.05)
	k.glow = 1
	k.box(Vector3(0, .47, 0), Vector3(.8, .03, .5), k.col("petal1"))
	return k

static func chest_lid() -> MeshKit:
	var k := MeshKit.new() # hinge at origin, lid extends to +Z
	k.loft([Vector3(-.47, 0, .32), Vector3(.47, 0, .32)], [Vector2(.33, .24), Vector2(.33, .24)], k.col("wood2"), 8, false)
	for x in [-.36, .36]: k.loft([Vector3(x - .055, 0, .32), Vector3(x + .055, 0, .32)], [Vector2(.35, .26), Vector2(.35, .26)], k.col("brass1"), 8, false)
	k.glow = 1
	k.box(Vector3(0, .02, .67), Vector3(.14, .18, .05), k.col("rune3"))
	return k

static func tent() -> MeshKit:
	var k := MeshKit.new()
	var a := k.col("cloth0"); var b := k.col("cloth1")
	for s in [1.0, -1.0]:
		k.quad(Vector3(0, 2.0, -1.4), Vector3(0, 2.0, 0), Vector3(1.4 * s, 0, 0), Vector3(1.4 * s, 0, -1.4), Vector3(s, .6, 0), a)
		k.quad(Vector3(0, 2.0, 0), Vector3(0, 2.0, 1.2), Vector3(1.4 * s, 0, 1.2), Vector3(1.4 * s, 0, 0), Vector3(s, .6, 0), b)
		k.quad(Vector3(0, 1.94, -1.4), Vector3(0, 1.94, 1.2), Vector3(1.35 * s, 0, 1.2), Vector3(1.35 * s, 0, -1.4), Vector3(-s, -.6, 0), k.col("puff3"))
	k.flat(Vector3(0, 2, -1.4), Vector3(1.4, 0, -1.4), Vector3(-1.4, 0, -1.4), Vector3(0, 0, -1), a)
	k.flat(Vector3(0, 2, -1.38), Vector3(1.4, 0, -1.38), Vector3(-1.4, 0, -1.38), Vector3(0, 0, 1), k.col("puff3"))
	for z in [-1.4, 1.2]:
		for s in [1.0, -1.0]: k.loft([Vector3(1.5 * s, -.2, z), Vector3(-.15 * s, 2.3, z)], [.04, .035], k.col("wood0"), 5, false)
	return k

static func campfire() -> MeshKit:
	var k := MeshKit.new()
	for j in 7:
		var t := TAU * j / 7.0
		k.ball(Vector3(sin(t) * .55, .06, cos(t) * .55), Vector3(.16, .13, .14), k.col("rock%d" % (j % 3)), 6, 3, false)
	for j in 4: k.box(Vector3(0, .16, 0), Vector3(.12, .12, .9), k.col("bark0"), Vector3(.25, PI * j / 4.0, 0))
	k.glow = 1; k.sway = 1.2; k.sway_y0 = .15; k.sway_y1 = 1.1
	for q in [[0, 0, 1.0, .24], [.14, .08, .7, .15], [-.13, .06, .75, .16], [0, -.13, .6, .15]]:
		var pts := []; var rs := []; var cs := []
		for j in 6:
			var u := j / 5.0
			pts.append(Vector3(q[0], .12 + u * q[2], q[1])); rs.append(q[3] * (sin(PI * minf(u * .8 + .3, 1.0)) + .02)); cs.append(k.col("flame%d" % j))
		k.loft(pts, rs, cs, 5, false)
	return k

static func bridge(length: float) -> MeshKit:
	var k := MeshKit.new() # runs along Z, deck top at y = 0
	var cnt := int(length / .55)
	for j in cnt:
		var u := (j + .5) / cnt
		k.box(Vector3(0, sin(u * PI) * .5 - .08, (u - .5) * length), Vector3(2.4, .14, .48), k.col("wood%d" % (j % 3)), Vector3(-cos(u * PI) * .1, sin(j * 7.0) * .03, 0))
	for sx in [1.0, -1.0]:
		var pts := []; var rs := []
		for j in 7:
			var u := j / 6.0
			pts.append(Vector3(1.15 * sx, sin(u * PI) * .5 + .9, (u - .5) * length)); rs.append(.06)
			k.box(Vector3(1.15 * sx, sin(u * PI) * .5 + .2, (u - .5) * length), Vector3(.16, 1.6, .16), k.col("wood0"))
		k.loft(pts, rs, k.col("wood2"), 5, false)
	return k

static func cloud(seed_: int) -> MeshKit:
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new(); r.seed = seed_
	for j in 6: k.ball(Vector3(j * 3.0 - 7.5, r.randf() * 1.2, r.randf_range(-1.5, 1.5)), Vector3(3.4, 1.4 + r.randf(), 2.6), k.col("cloud0"), 8, 4, true)
	return k

# ---------------------------------------------------------------- effects (UV drives the fx shader)

static func fx_arc(inner: float, outer: float, angle: float, tilt := 0.0) -> MeshKit:
	var k := MeshKit.new()
	var seg := 18
	for j in seg:
		var t0 := lerpf(-angle, angle, float(j) / seg); var t1 := lerpf(-angle, angle, float(j + 1) / seg)
		var i0 := lerpf(outer, inner, sin(PI * float(j) / seg)); var i1 := lerpf(outer, inner, sin(PI * float(j + 1) / seg))
		var a := Vector3(sin(t0) * i0, 0, cos(t0) * i0); var b := Vector3(sin(t0) * outer, 0, cos(t0) * outer)
		var c := Vector3(sin(t1) * outer, 0, cos(t1) * outer); var d := Vector3(sin(t1) * i1, 0, cos(t1) * i1)
		var u0 := float(j) / seg; var u1 := float(j + 1) / seg
		k.tri([a, b, c], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(u0, .05), Vector2(u0, 1), Vector2(u1, 1)])
		k.tri([a, c, d], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(u0, .05), Vector2(u1, 1), Vector2(u1, .05)])
	return k

static func fx_ring() -> MeshKit:
	var k := MeshKit.new()
	var seg := 28
	for j in seg:
		var t0 := TAU * j / seg; var t1 := TAU * (j + 1) / seg
		var A := Vector3(sin(t0), 0, cos(t0)); var B := Vector3(sin(t1), 0, cos(t1))
		var u0 := float(j) / seg; var u1 := float(j + 1) / seg
		for s in [[.55, 0.02, 0.0, .97, .0, 1.0], [.97, .0, 1.0, 1.0, .22, 0.02]]:
			var a: Vector3 = A * s[0] + Vector3(0, s[1], 0); var b: Vector3 = A * s[3] + Vector3(0, s[4], 0)
			var c: Vector3 = B * s[3] + Vector3(0, s[4], 0); var d: Vector3 = B * s[0] + Vector3(0, s[1], 0)
			k.tri([a, b, c], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(u0, s[2]), Vector2(u0, s[5]), Vector2(u1, s[5])])
			k.tri([a, c, d], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(u0, s[2]), Vector2(u1, s[5]), Vector2(u1, s[2])])
	return k

static func fx_disc() -> MeshKit:
	var k := MeshKit.new()
	var seg := 28
	for j in seg:
		var t0 := TAU * j / seg; var t1 := TAU * (j + 1) / seg
		var A := Vector3(sin(t0), 0, cos(t0)); var B := Vector3(sin(t1), 0, cos(t1))
		for q in [[0.0, .55, .25, .4], [.55, .9, .4, .55], [.9, 1.0, .9, 1.0]]:
			k.tri([A * q[0], A * q[1], B * q[1]], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(q[0] * 1.0, q[2]), Vector2(q[1], q[3]), Vector2(q[1], q[3])])
			if q[0] > 0: k.tri([A * q[0], B * q[1], B * q[0]], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(q[0], q[2]), Vector2(q[1], q[3]), Vector2(q[0], q[2])])
	return k

static func fx_burst() -> MeshKit:
	var k := MeshKit.new() # a spray of darts
	var r := RandomNumberGenerator.new(); r.seed = 3
	for j in 14:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-.35, 1), r.randf_range(-1, 1)).normalized()
		var s := d.cross(Vector3(.3, .9, .2)).normalized() * .07
		var u := r.randf()
		for q in [s, s.cross(d)]:
			k.tri([d * .35, d * .75 + q, d * 1.1], [d, d, d], [0, 0, 0], [0, 0, 0], [Vector2(u, .3), Vector2(u + .1, 1), Vector2(u + .3, 1)])
			k.tri([d * .35, d * .75 - q, d * 1.1], [d, d, d], [0, 0, 0], [0, 0, 0], [Vector2(u, .3), Vector2(u + .1, 1), Vector2(u + .3, 1)])
	return k

static func fx_column() -> MeshKit:
	var k := MeshKit.new() # open cylinder with streaks, 1 high
	var seg := 16
	for j in seg:
		var t0 := TAU * j / seg; var t1 := TAU * (j + .55) / seg
		for y in 4:
			var y0 := y / 4.0 + (j % 3) * .05; var y1 := y0 + .2
			var tw := y * .35
			var a := Vector3(sin(t0 + tw), y0, cos(t0 + tw)); var b := Vector3(sin(t1 + tw), y0, cos(t1 + tw))
			var c := Vector3(sin(t1 + tw + .3), y1, cos(t1 + tw + .3)); var d := Vector3(sin(t0 + tw + .3), y1, cos(t0 + tw + .3))
			var u := (y0 * -1.6)
			var e := (1.0 - y / 4.0) * .55
			k.tri([a, b, c], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(u, .0), Vector2(u, .0), Vector2(u - .3, e)])
			k.tri([a, c, d], [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(u, .0), Vector2(u - .3, e), Vector2(u - .3, e)])
	return k

static func fx_bolt() -> MeshKit:
	var k := MeshKit.new() # vertical lightning, 1 high, two crossed ribbons
	var r := RandomNumberGenerator.new(); r.seed = 9
	var prev := Vector3.ZERO
	for j in 9:
		var y := (j + 1) / 9.0
		var p := Vector3(r.randf_range(-.06, .06), y, r.randf_range(-.06, .06))
		for s in [Vector3(.022, 0, 0), Vector3(0, 0, .022)]:
			for q in [[prev - s, prev + s, p + s], [prev - s, p + s, p - s]]:
				k.tri(q, [Vector3.UP, Vector3.UP, Vector3.UP], [0, 0, 0], [0, 0, 0], [Vector2(y, 1), Vector2(y, 1), Vector2(y + .1, 1)])
		prev = p
	return k

static func fx_orb() -> MeshKit:
	var k := MeshKit.new()
	k.glow = 1
	var f := func(d: Vector3) -> int: return int(posmod(d.y * 4.0 + d.x * 2.0, 8.0))
	k.ball(Vector3.ZERO, Vector3.ONE, 0, 8, 6, false, f)
	return k
