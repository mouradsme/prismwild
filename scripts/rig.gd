class_name Rig
## Bone layouts. Each entry: name, parent, rest position in model space. Models face +Z.

enum { HIPS, CHEST, HEAD, EYES, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R, LEG_L, SHIN_L, LEG_R, SHIN_R, CAPE, CAPE2, TAIL, WEAPON }

const HERO := [
	["hips", -1, Vector3(0, 0.9, 0)],
	["chest", 0, Vector3(0, 1.06, 0)],
	["head", 1, Vector3(0, 1.4, 0)],
	["eyes", 2, Vector3(0, 1.487, 0.1)],
	["arm_l", 1, Vector3(0.15, 1.32, 0)],
	["fore_l", 4, Vector3(0.178, 1.08, 0)],
	["hand_l", 5, Vector3(0.188, 0.86, 0)],
	["arm_r", 1, Vector3(-0.15, 1.32, 0)],
	["fore_r", 7, Vector3(-0.178, 1.08, 0)],
	["hand_r", 8, Vector3(-0.188, 0.86, 0)],
	["leg_l", 0, Vector3(0.075, 0.86, 0)],
	["shin_l", 10, Vector3(0.078, 0.47, 0)],
	["leg_r", 0, Vector3(-0.075, 0.86, 0)],
	["shin_r", 12, Vector3(-0.078, 0.47, 0)],
	["cape", 1, Vector3(0, 1.32, -0.08)],
	["cape2", 14, Vector3(0, 1.0, -0.13)],
	["tail", 2, Vector3(0, 1.6, -0.1)],
	["weapon", 9, Vector3(-0.19, 0.8, 0.02)],
]

enum { H_BODY, H_HEAD, H_ARM_L, H_ARM_R, H_LEG_L, H_LEG_R }
const HUSK := [
	["body", -1, Vector3(0, 0.75, 0)],
	["head", 0, Vector3(0, 1.45, 0.12)],
	["arm_l", 0, Vector3(0.58, 1.3, 0)],
	["arm_r", 0, Vector3(-0.58, 1.3, 0)],
	["leg_l", -1, Vector3(0.26, 0.55, 0)],
	["leg_r", -1, Vector3(-0.26, 0.55, 0)],
]

static func build(bones: Array) -> Skeleton3D:
	var s := Skeleton3D.new()
	for bn in bones:
		var k := s.add_bone(bn[0])
		var o: Vector3 = bn[2]
		if bn[1] >= 0:
			s.set_bone_parent(k, bn[1])
			o -= bones[bn[1]][2]
		s.set_bone_rest(k, Transform3D(Basis.IDENTITY, o))
		s.set_bone_pose_position(k, o)
	return s

static func skin(bones: Array) -> Skin:
	var s := Skin.new()
	for k in bones.size():
		s.add_bind(k, Transform3D(Basis.IDENTITY, -bones[k][2]))
	return s
