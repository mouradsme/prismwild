class_name Rig
## Bone layouts. Each entry: name, parent, rest position in model space. Models face +Z.

enum { HIPS, CHEST, HEAD, EYES, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R, LEG_L, SHIN_L, LEG_R, SHIN_R, CAPE, CAPE2, TAIL, WEAPON }

const HERO := [
	["hips", -1, Vector3(0, 0.66, 0)],
	["chest", 0, Vector3(0, 0.80, 0)],
	["head", 1, Vector3(0, 1.12, 0)],
	["eyes", 2, Vector3(0, 1.275, 0.17)],
	["arm_l", 1, Vector3(0.165, 1.04, 0)],
	["fore_l", 4, Vector3(0.175, 0.83, 0)],
	["hand_l", 5, Vector3(0.18, 0.64, 0)],
	["arm_r", 1, Vector3(-0.165, 1.04, 0)],
	["fore_r", 7, Vector3(-0.175, 0.83, 0)],
	["hand_r", 8, Vector3(-0.18, 0.64, 0)],
	["leg_l", 0, Vector3(0.08, 0.64, 0)],
	["shin_l", 10, Vector3(0.082, 0.35, 0)],
	["leg_r", 0, Vector3(-0.08, 0.64, 0)],
	["shin_r", 12, Vector3(-0.082, 0.35, 0)],
	["cape", 1, Vector3(0, 1.04, -0.11)],
	["cape2", 14, Vector3(0, 0.74, -0.17)],
	["tail", 2, Vector3(0, 1.36, -0.2)],
	["weapon", 9, Vector3(-0.18, 0.59, 0.02)],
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
