class_name Models
## Original hero, enemy and prop models built with MeshKit.

static func _hero_base(k: MeshKit, s: Dictionary) -> void:
	k.skinned = true
	var skin: int = k.col(s.skin)
	var a: int = k.col(s.a); var b: int = k.col(s.b); var c: int = k.col(s.c)
	var dark := k.col("leather0")
	# torso, blended between hips and chest
	k.bone = Rig.HIPS; k.bone2 = Rig.CHEST
	k.loft([Vector3(0, .58, 0), Vector3(0, .66, 0), Vector3(0, .76, 0), Vector3(0, .88, .005), Vector3(0, 1.0, 0), Vector3(0, 1.06, -.005), Vector3(0, 1.1, 0)],
		[Vector2(.11, .09), Vector2(.13, .1), Vector2(.105, .085), Vector2(.125, .1), Vector2(.15, .1), Vector2(.115, .085), Vector2(.055, .055)],
		[a, a, a, s.chest_i, s.chest_i, c], 12, true, true, [0, 0, .3, .9, 1, 1, 1])
	k.bone2 = -1
	# belt and buckle
	k.bone = Rig.HIPS
	k.loft([Vector3(0, .69, 0), Vector3(0, .74, 0)], [Vector2(.135, .11), Vector2(.125, .102)], dark, 12)
	k.box(Vector3(0, .715, .11), Vector3(.055, .05, .02), k.col("brass1"))
	# neck
	k.bone = Rig.CHEST
	k.loft([Vector3(0, 1.06, 0), Vector3(0, 1.16, .0)], [.05, .046], skin, 8)
	# head
	k.bone = Rig.HEAD
	k.loft([Vector3(0, 1.115, .035), Vector3(0, 1.14, .03), Vector3(0, 1.19, .018), Vector3(0, 1.26, .005), Vector3(0, 1.33, 0), Vector3(0, 1.41, 0), Vector3(0, 1.47, 0)],
		[Vector2(.035, .035), Vector2(.085, .085), Vector2(.14, .142), Vector2(.17, .172), Vector2(.175, .178), Vector2(.14, .14), Vector2(.05, .05)], skin, 16)
	for sx in [1.0, -1.0]: # ears
		k.ball(Vector3(.172 * sx, 1.27, -.01), Vector3(.022, .04, .03), skin, 6, 4)
		k.glow = .3
		k.ball(Vector3(.1 * sx, 1.213, .142), Vector3(.024, .011, .008), k.col("blush"), 6, 4)
		k.glow = 0
	k.box(Vector3(0, 1.185, .165), Vector3(.036, .007, .008), k.col("vesk_hair0") if s.skin != "skin2" else k.col("black"))
	# eyes
	k.bone = Rig.EYES
	for sx in [1.0, -1.0]:
		var e := Vector3(.068 * sx, 1.272, .158)
		k.xf = Transform3D(Basis(Vector3.UP, .34 * sx), e)
		k.glow = .3
		k.ball(Vector3.ZERO, Vector3(.037, .046, .012), k.col("white"), 10, 6)
		k.ball(Vector3(-.003 * sx, -.003, .006), Vector3(.027, .041, .011), k.col(s.eye), 10, 6)
		k.ball(Vector3(-.003 * sx, .004, .011), Vector3(.014, .024, .009), k.col("black"), 8, 5)
		k.glow = .6
		k.ball(Vector3(.009, .018, .019), Vector3(.0085, .011, .004), k.col("white"), 6, 4)
		k.glow = 0
		k.box(Vector3(0, .046, .01), Vector3(.08, .013, .012), k.col("black"), Vector3(0, 0, .1 * sx))
		k.xf = Transform3D.IDENTITY
	k.bone = Rig.HEAD
	for sx in [1.0, -1.0]:
		k.box(Vector3(.07 * sx, 1.352, .162), Vector3(.06, .012, .012), k.col(s.hair0), Vector3(-.1, .34 * sx, s.brow * sx))
	# arms
	for side in [[1.0, Rig.ARM_L, Rig.FORE_L, Rig.HAND_L], [-1.0, Rig.ARM_R, Rig.FORE_R, Rig.HAND_R]]:
		var x: float = side[0]
		k.bone = side[1]; k.bone2 = side[2]
		k.loft([Vector3(.135 * x, 1.05, 0), Vector3(.165 * x, 1.03, 0), Vector3(.17 * x, .94, 0), Vector3(.174 * x, .85, 0), Vector3(.176 * x, .80, 0), Vector3(.18 * x, .70, 0)],
			[.045, .056, .048, .043, .041, .036], [s.sleeve_i, s.sleeve_i, s.sleeve_i, s.fore_i, s.fore_i], 9, true, true, [0, 0, 0, .4, 1, 1])
		k.bone2 = -1
		k.bone = side[2]
		k.loft([Vector3(.177 * x, .78, 0), Vector3(.18 * x, .67, 0)], [.045, .056 if not s.robe else .085], [s.cuff_i], 9)
		k.loft([Vector3(.18 * x, .685, 0), Vector3(.18 * x, .665, 0)], [.06 if not s.robe else .09, .06 if not s.robe else .092], [k.col("brass1")], 9)
		k.bone = side[3]
		k.ball(Vector3(.18 * x, .615, .005), Vector3(.034, .048, .04), s.hand_i, 8, 6)
		k.ball(Vector3(.155 * x, .625, .03), Vector3(.014, .026, .016), s.hand_i, 6, 4)
	# legs
	for side in [[1.0, Rig.LEG_L, Rig.SHIN_L], [-1.0, Rig.LEG_R, Rig.SHIN_R]]:
		var x: float = side[0]
		k.bone = side[1]; k.bone2 = side[2]
		k.loft([Vector3(.075 * x, .66, 0), Vector3(.08 * x, .56, 0), Vector3(.082 * x, .42, .004), Vector3(.082 * x, .35, .006), Vector3(.082 * x, .29, 0), Vector3(.082 * x, .12, -.004)],
			[.075, .076, .06, .054, .052, .04], s.leg_i, 9, true, true, [0, 0, .1, .5, 1, 1])
		k.bone2 = -1
		k.bone = side[2]
		k.loft([Vector3(.082 * x, .31, 0), Vector3(.082 * x, .28, 0), Vector3(.082 * x, .16, -.004), Vector3(.082 * x, .07, 0)], [.068, .064, .05, .055], [s.trim_i, s.boot_i, s.boot_i], 9)
		k.loft([Vector3(.082 * x, .045, -.055), Vector3(.082 * x, .05, 0), Vector3(.084 * x, .045, .07), Vector3(.086 * x, .03, .115)], [Vector2(.045, .04), Vector2(.052, .048), Vector2(.05, .04), Vector2(.03, .02)], s.boot_i, 8)
		k.box(Vector3(.083 * x, .008, .02), Vector3(.1, .018, .19), dark)

static func _shell(k: MeshKit, hi: int, lo: int, cut: float, back_y: float) -> void:
	k.bone = Rig.HEAD
	var f := func(d: Vector3) -> int:
		if d.z > cut and d.y < .42: return -1
		if d.z > -.1 and absf(d.x) > .8 and d.y < -.15: return -1
		if d.y < back_y: return -1
		return hi if d.y > .3 else lo
	k.ball(Vector3(0, 1.32, -.012), Vector3(.2, .192, .205), hi, 18, 12, true, f)

static func _spike(k: MeshKit, a: Vector3, m: Vector3, e: Vector3, r: float, idx: int, thin := .5) -> void:
	k.loft([a, a.lerp(m, .55) + (m - a.lerp(e, .5)) * .3, m, m.lerp(e, .6), e], [Vector2(r * .7, r * thin), Vector2(r, r * thin), Vector2(r * .85, r * thin), Vector2(r * .45, r * thin * .6), Vector2(.001, .001)], idx, 6)

static func _weapon_space(k: MeshKit) -> void:
	k.bone = Rig.WEAPON
	# local +Y of the weapon points forward (+Z) from the fist
	k.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Rig.HERO[Rig.WEAPON][2])

static func rook() -> MeshKit:
	var k := MeshKit.new()
	var A := k.col("rook_a"); var B := k.col("rook_b"); var C := k.col("rook_c")
	_hero_base(k, {skin = "skin1", a = "rook_a", b = "rook_b", c = "rook_c", eye = "eye_r", hair0 = "rook_hair0", brow = .2, robe = false,
		chest_i = A, sleeve_i = A, fore_i = C, cuff_i = k.col("leather1"), hand_i = k.col("leather0"), leg_i = k.col("leather0"), boot_i = k.col("leather1"), trim_i = C})
	# coat tails, split at front and back
	k.bone = Rig.HIPS
	for sx in [1.0, -1.0]:
		for q in [[.35, 1.35, .44], [1.5, 2.9, .36]]:
			var pts := []
			for j in 4:
				var t: float = lerpf(q[0], q[1], j / 3.0)
				pts.append([Vector3(sin(t) * .128 * sx, .71, cos(t) * .105), Vector3(sin(t) * .2 * sx, q[2], cos(t) * .18)])
			for j in 3:
				var mid: Vector3 = (pts[j][0] + pts[j + 1][1]) * Vector3(1, 0, 1)
				var lo0: Vector3 = pts[j][0].lerp(pts[j][1], .86); var lo1: Vector3 = pts[j + 1][0].lerp(pts[j + 1][1], .86)
				k.quad(pts[j][0], pts[j + 1][0], lo1, lo0, mid, A)
				k.quad(lo0, lo1, pts[j + 1][1], pts[j][1], mid, B)
				k.quad(pts[j][0] * .97, pts[j + 1][0] * .97, pts[j + 1][1] - mid * .03, pts[j][1] - mid * .03, -mid, B)
	k.bone = Rig.CHEST
	# lapel lines and collar
	for sx in [1.0, -1.0]:
		k.box(Vector3(.045 * sx, .93, .1), Vector3(.018, .2, .012), C, Vector3(-.05, .3 * sx, .18 * sx))
	k.loft([Vector3(0, 1.04, -.005), Vector3(0, 1.09, -.01), Vector3(0, 1.115, -.012)], [Vector2(.1, .09), Vector2(.105, .1), Vector2(.09, .085)], B, 12)
	k.ball(Vector3(.05, 1.05, .09), Vector3(.035, .03, .025), B, 7, 5)
	# pauldron
	k.bone = Rig.ARM_R
	k.ball(Vector3(-.175, 1.045, 0), Vector3(.075, .06, .078), k.col("metal1"), 9, 6, false)
	k.loft([Vector3(-.178, 1.0, 0), Vector3(-.182, .975, 0)], [.07, .074], k.col("brass1"), 9)
	# scarf trailing in place of a cape
	k.bone = Rig.CAPE; k.bone2 = Rig.CAPE2
	for q in [[-.05, .0, B], [.05, .06, B]]:
		k.loft([Vector3(q[0] * .6, 1.08, -.09), Vector3(q[0], .97, -.15), Vector3(q[0] * 1.2, .8 + q[1], -.18), Vector3(q[0] * 1.4, .62 + q[1], -.2), Vector3(q[0] * 1.5, .5 + q[1], -.21)],
			[Vector2(.035, .02), Vector2(.05, .012), Vector2(.055, .01), Vector2(.058, .01), Vector2(.05, .008)], [B, B, B, C], 6, true, true, [0, 0, .5, 1, 1])
	k.bone2 = -1
	# hair: windswept spikes
	var h0 := k.col("rook_hair0"); var h1 := k.col("rook_hair1")
	_shell(k, h1, h0, .3, -.55)
	k.bone = Rig.HEAD
	for q in [[-.13, .03, .26], [-.07, .05, .235], [0.0, .055, .225], [.06, .05, .25], [.12, .03, .27]]:
		_spike(k, Vector3(q[0] * .7 + .03, 1.475, .07), Vector3(q[0] * 1.05, 1.43, .175), Vector3(q[0] * 1.15 - .035, 1.475 - q[2] * .55, .2 - absf(q[0]) * .25), .05, h1)
	for sx in [1.0, -1.0]:
		_spike(k, Vector3(.15 * sx, 1.42, .05), Vector3(.195 * sx, 1.34, .06), Vector3(.18 * sx, 1.2, .07), .045, h0)
	for q in [[0, 1.5, -.02, 0, 1.6, -.16], [.09, 1.47, -.04, .19, 1.56, -.18], [-.09, 1.47, -.04, -.19, 1.55, -.17], [.13, 1.4, -.1, .27, 1.43, -.22], [-.13, 1.4, -.1, -.27, 1.42, -.22],
			[0, 1.42, -.15, 0, 1.44, -.34], [.08, 1.32, -.17, .16, 1.28, -.31], [-.08, 1.32, -.17, -.16, 1.28, -.31], [0, 1.24, -.17, 0, 1.14, -.28]]:
		var a := Vector3(q[0], q[1], q[2]); var e := Vector3(q[3], q[4], q[5])
		_spike(k, a, a.lerp(e, .5) + Vector3(0, .02, 0), e, .075, h1 if q[1] > 1.38 else h0, .8)
	# broad blade with a flame core
	_weapon_space(k)
	k.loft([Vector3(0, -.13, 0), Vector3(0, .1, 0)], [.018, .018], k.col("leather0"), 6)
	k.ball(Vector3(0, -.15, 0), Vector3(.03, .03, .03), k.col("brass1"), 6, 4, false)
	k.box(Vector3(0, .115, 0), Vector3(.22, .035, .05), k.col("brass1"), Vector3.ZERO, .8)
	k.blade(Vector3(0, .13, 0), .86, .15, .035, k.col("metal0"), k.col("metal2"))
	k.glow = 1
	for j in 7:
		k.box(Vector3(0, .2 + j * .085, 0), Vector3(.026, .07, .04 - j * .001), k.col("flame%d" % j))
	return k

static func nerin() -> MeshKit:
	var k := MeshKit.new()
	var A := k.col("nerin_a"); var B := k.col("nerin_b"); var C := k.col("nerin_c")
	_hero_base(k, {skin = "skin0", a = "nerin_a", b = "nerin_b", c = "nerin_c", eye = "eye_n", hair0 = "nerin_hair0", brow = -.04, robe = true,
		chest_i = C, sleeve_i = C, fore_i = B, cuff_i = B, hand_i = k.col("skin0"), leg_i = C, boot_i = A, trim_i = k.col("brass1")})
	# layered skirt
	k.bone = Rig.HIPS
	k.loft([Vector3(0, .73, 0), Vector3(0, .62, 0), Vector3(0, .46, -.005), Vector3(0, .3, -.012), Vector3(0, .27, -.012)], [Vector2(.12, .1), Vector2(.165, .145), Vector2(.21, .195), Vector2(.255, .24), Vector2(.262, .247)], [B, B, B, k.col("brass1")], 14, false)
	for j in 7:
		var t := TAU * (j + .5) / 7.0
		if absf(wrapf(t, -PI, PI)) < .5: continue
		k.xf = Transform3D(Basis(Vector3.UP, t), Vector3.ZERO)
		k.quad(Vector3(-.05, .735, .108), Vector3(.05, .735, .108), Vector3(.085, .5, .222), Vector3(-.085, .5, .222), Vector3(0, .3, 1), A)
		k.flat(Vector3(.085, .5, .222), Vector3(-.085, .5, .222), Vector3(0, .43, .245), Vector3(0, .3, 1), A)
	k.xf = Transform3D.IDENTITY
	k.glow = .8
	k.quad(Vector3(-.03, .68, .125), Vector3(.03, .68, .125), Vector3(.04, .33, .262), Vector3(-.04, .33, .262), Vector3(0, .3, 1), k.col("tide1"))
	k.glow = 0
	k.bone = Rig.CHEST
	# capelet and brooch
	k.loft([Vector3(0, 1.1, -.005), Vector3(0, 1.05, -.005), Vector3(0, .97, -.005), Vector3(0, .95, -.005)], [Vector2(.07, .07), Vector2(.15, .115), Vector2(.2, .145), Vector2(.206, .15)], [A, A, k.col("brass1")], 14, false)
	k.glow = 1
	k.ball(Vector3(0, 1.03, .125), Vector3(.022, .028, .014), k.col("tide3"), 6, 4, false)
	k.glow = 0
	# long hair
	var h0 := k.col("nerin_hair0"); var h1 := k.col("nerin_hair1")
	_shell(k, h1, h0, .32, -.7)
	k.bone = Rig.HEAD
	for q in [[-.14, .3], [-.095, .2], [-.045, .165], [.01, .15], [.065, .18], [.115, .24], [.15, .32]]:
		_spike(k, Vector3(q[0] * .5, 1.49, .06), Vector3(q[0] * 1.05, 1.44, .17 - absf(q[0]) * .25), Vector3(q[0] * 1.2, 1.49 - q[1], .195 - absf(q[0]) * .45), .042, h1)
	for sx in [1.0, -1.0]: # side locks
		k.loft([Vector3(.16 * sx, 1.4, .06), Vector3(.195 * sx, 1.28, .075), Vector3(.185 * sx, 1.1, .09), Vector3(.165 * sx, .95, .11), Vector3(.17 * sx, .88, .115)], [.03, .038, .034, .024, .001], h0, 6)
		k.loft([Vector3(.183 * sx, 1.12, .092), Vector3(.18 * sx, 1.09, .094)], [.04, .04], k.col("brass1"), 6)
	k.bone = Rig.TAIL; k.bone2 = Rig.CAPE2
	k.bone2 = -1
	k.loft([Vector3(0, 1.42, -.13), Vector3(0, 1.28, -.2), Vector3(0, 1.1, -.215), Vector3(0, .9, -.225), Vector3(0, .7, -.22), Vector3(0, .52, -.2)], [Vector2(.1, .06), Vector2(.17, .07), Vector2(.165, .06), Vector2(.15, .05), Vector2(.11, .04), Vector2(.002, .002)], [h1, h0, h0, h0, k.col("nerin_b")], 10)
	for sx in [1.0, -1.0]:
		k.loft([Vector3(.09 * sx, 1.35, -.15), Vector3(.15 * sx, 1.1, -.2), Vector3(.17 * sx, .85, -.23), Vector3(.13 * sx, .62, -.21)], [.05, .06, .05, .001], h0, 6)
	# circlet
	k.bone = Rig.HEAD
	k.glow = 1
	k.ball(Vector3(0, 1.425, .198), Vector3(.018, .026, .012), k.col("tide3"), 6, 4, false)
	k.glow = 0
	for sx in [1.0, -1.0]: # fin ornaments
		k.xf = Transform3D(Basis.from_euler(Vector3(-.3, 1.25 * sx, 0)), Vector3(.205 * sx, 1.36, -.02))
		k.plate([Vector2(-.02, -.03), Vector2(.03, -.02), Vector2(.02, .03), Vector2(.05, .09), Vector2(.0, .07), Vector2(-.01, .13), Vector2(-.04, .05)], .014, k.col("nerin_b"), k.col("tide3"))
		k.xf = Transform3D.IDENTITY
	# crescent staff
	_weapon_space(k)
	k.loft([Vector3(0, -.62, 0), Vector3(0, -.58, 0), Vector3(0, .5, 0)], [.004, .016, .016], [k.col("brass1"), k.col("wood2")], 6)
	k.loft([Vector3(0, .46, 0), Vector3(0, .52, 0), Vector3(0, .55, 0)], [.018, .034, .014], k.col("brass1"), 6)
	var cres := []
	for j in 9:
		var t := lerpf(-2.35, 2.35, j / 8.0)
		cres.append(Vector2(sin(t) * .14, .69 - cos(t) * .14))
	for j in range(8, -1, -1):
		var t := lerpf(-2.35, 2.35, j / 8.0)
		cres.append(Vector2(sin(t) * .108, .705 - cos(t) * (.095 + .015 * absf(sin(t)))))
	k.plate(cres, .03, k.col("brass1"), k.col("brass2"))
	k.glow = 1
	k.ball(Vector3(0, .7, 0), Vector3(.062, .062, .062), 0, 8, 6, false, func(d: Vector3) -> int: return Pal.i("tide%d" % int(posmod(d.y * 4.0 + d.x * 2.0, 8.0))))
	return k

static func vesk() -> MeshKit:
	var k := MeshKit.new()
	var A := k.col("vesk_a"); var B := k.col("vesk_b"); var C := k.col("vesk_c")
	_hero_base(k, {skin = "skin2", a = "vesk_a", b = "vesk_b", c = "vesk_c", eye = "eye_v", hair0 = "vesk_hair0", brow = .26, robe = false,
		chest_i = A, sleeve_i = B, fore_i = k.col("skin2"), cuff_i = k.col("vesk_hair0"), hand_i = k.col("vesk_hair0"), leg_i = k.col("vesk_hair0"), boot_i = A, trim_i = C})
	k.bone = Rig.CHEST
	# crossed sash and high collar
	k.box(Vector3(0, .9, .1), Vector3(.035, .3, .014), C, Vector3(-.03, 0, .72))
	k.box(Vector3(0, .9, -.1), Vector3(.035, .3, .014), C, Vector3(.03, 0, .72))
	k.loft([Vector3(0, 1.05, -.01), Vector3(0, 1.1, -.015), Vector3(0, 1.17, -.03)], [Vector2(.1, .085), Vector2(.088, .085), Vector2(.11, .105)], B, 10, false)
	k.bone = Rig.HIPS
	# asymmetric waist cloth
	for q in [[-.5, .5, .42, B], [2.2, 4.0, .3, A], [1.0, 2.0, .5, B], [4.3, 5.3, .5, B]]:
		for j in 3:
			var t0: float = lerpf(q[0], q[1], j / 3.0); var t1: float = lerpf(q[0], q[1], (j + 1) / 3.0)
			var p0 := Vector3(sin(t0), 0, cos(t0)); var p1 := Vector3(sin(t1), 0, cos(t1))
			var r0 := .128; var r1 := .195
			var y1: float = q[2] + (.03 if j != 1 else -.02)
			for s in [1.0, -1.0]:
				k.quad(p0 * (r0 + .004 * s) + Vector3(0, .72, 0), p1 * (r0 + .004 * s) + Vector3(0, .72, 0), p1 * (r1 + .004 * s) + Vector3(0, y1, 0), p0 * (r1 + .004 * s) + Vector3(0, y1, 0), (p0 + p1) * s, q[3])
			k.quad(p0 * (r1 + .007) + Vector3(0, y1 + .03, 0), p1 * (r1 + .007) + Vector3(0, y1 + .03, 0), p1 * (r1 + .009) + Vector3(0, y1, 0), p0 * (r1 + .009) + Vector3(0, y1, 0), p0 + p1, C)
	k.glow = 1
	for sx in [1.0, -1.0]:
		k.bone = Rig.ARM_L if sx > 0 else Rig.ARM_R
		k.box(Vector3(.218 * sx, .97, 0), Vector3(.008, .1, .02), k.col("storm2"))
		k.bone = Rig.SHIN_L if sx > 0 else Rig.SHIN_R
		k.box(Vector3(.082 * sx, .22, .056), Vector3(.018, .1, .01), k.col("storm3"))
	k.glow = 0
	# short cape on one shoulder
	k.bone = Rig.CAPE; k.bone2 = Rig.CAPE2
	k.loft([Vector3(.07, 1.06, -.09), Vector3(.08, .95, -.145), Vector3(.085, .8, -.175), Vector3(.09, .62, -.2), Vector3(.09, .56, -.205)], [Vector2(.09, .02), Vector2(.12, .014), Vector2(.135, .012), Vector2(.15, .01), Vector2(.15, .008)], [B, B, B, C], 8, false, true, [0, 0, .5, 1, 1])
	k.bone2 = -1
	# hair: swept fringe and high tail with a glowing tip
	var h0 := k.col("vesk_hair0"); var h1 := k.col("vesk_hair1")
	_shell(k, h1, h0, .3, -.45)
	k.bone = Rig.HEAD
	for q in [[-.12, .17, -.15], [-.06, .14, -.1], [.0, .13, -.04], [.06, .2, .04], [.11, .27, .1], [.14, .34, .14]]:
		_spike(k, Vector3(-.05, 1.495, .07), Vector3(q[0], 1.45, .165 - absf(q[0]) * .2), Vector3(q[2] * 1.25, 1.49 - q[1], .195 - absf(q[2]) * .4), .05, h1)
	for sx in [1.0, -1.0]:
		_spike(k, Vector3(.16 * sx, 1.42, .03), Vector3(.198 * sx, 1.32, .04), Vector3(.18 * sx, 1.16, .05), .04, h0)
		k.loft([Vector3(.11 * sx, 1.46, -.02), Vector3(.17 * sx, 1.54, -.04), Vector3(.2 * sx, 1.63, -.02), Vector3(.19 * sx, 1.7, .02)], [.026, .024, .015, .001], [C, C, k.col("brass2")], 6, false)
	k.bone = Rig.TAIL
	k.loft([Vector3(0, 1.43, -.16), Vector3(0, 1.45, -.21)], [.05, .055], C, 8)
	k.loft([Vector3(0, 1.44, -.19), Vector3(0, 1.49, -.27), Vector3(0, 1.43, -.36), Vector3(0, 1.26, -.41), Vector3(0, 1.06, -.4)], [.045, .075, .085, .07, .045], h1, 8)
	k.glow = .8
	k.loft([Vector3(0, 1.06, -.4), Vector3(0, .98, -.385), Vector3(0, .86, -.34)], [.045, .042, .001], [k.col("storm1"), k.col("storm3")], 8)
	k.glow = 0
	# spear
	_weapon_space(k)
	k.loft([Vector3(0, -.75, 0), Vector3(0, -.68, 0), Vector3(0, .62, 0)], [.003, .015, .015], [k.col("brass1"), k.col("vesk_hair0")], 6)
	k.loft([Vector3(0, .55, 0), Vector3(0, .61, 0), Vector3(0, .65, 0)], [.016, .032, .02], k.col("brass1"), 6)
	k.blade(Vector3(0, .63, 0), .4, .1, .03, k.col("vesk_b"), k.col("metal2"), .5)
	for sx in [1.0, -1.0]:
		k.plate([Vector2(.02 * sx, .66), Vector2(.1 * sx, .7), Vector2(.12 * sx, .82), Vector2(.075 * sx, .74), Vector2(.02 * sx, .72)], .02, k.col("metal2"), k.col("brass1"))
	k.glow = 1
	for j in 5:
		k.box(Vector3(0, .69 + j * .055, 0), Vector3(.02, .045, .034), k.col("storm%d" % j))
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
	k.ball(bend + Vector3(0, 3.0, 0), Vector3(1.25, .95, 1.2), 0, 9, 6, false, f, .13)
	for j in 3:
		var t := TAU * j / 3.0 + r.randf() * .9
		k.ball(bend + Vector3(sin(t) * .85, 2.45 + r.randf() * .7, cos(t) * .85), Vector3(.8, .62, .8), 0, 8, 5, false, f, .12)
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
	k.ball(Vector3(0, .32, 0), Vector3(.55, .42, .5), 0, 7, 4, false, f, .15)
	k.ball(Vector3(.42, .22, .15), Vector3(.36, .3, .36), 0, 6, 4, false, f, .15)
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
	for j in 6: k.ball(Vector3(j * 3.0 - 7.5, r.randf() * 1.2, r.randf_range(-1.5, 1.5)), Vector3(3.4, 1.4 + r.randf(), 2.6), k.col("cloud0"), 8, 4, false)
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
