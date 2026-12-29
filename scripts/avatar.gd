class_name Avatar
## The player's own hero: the choices on offer and how they reach the palette.

const BUILDS := ["Slim", "Broad"]
const HAIRS := ["Windswept", "Long", "Ponytail", "Bob", "Twin tails", "Short"]
const SKIN := ["ffe3cf", "f6c9a4", "e3a982", "bd7d5c", "8c5742", "613c30"]
const HAIR := ["b5373a", "2e2833", "75492f", "ecc86a", "f4f0e6", "f590b4", "4f8fe0", "3fa77a", "8c62d8", "f2893a"]
const EYES := ["e07a2e", "2f8fd0", "3fa56a", "a66cf0", "8a5a3c", "e0506a", "d9b23a", "6f7f95"]
## [main colour, accent]
const OUTFIT := [["33303f", "c9453b"], ["f1e9dc", "2f6fb5"], ["2f4a3c", "e2b04a"], ["4a2f5e", "f08fb0"], ["8c2f3a", "f1e3cd"], ["2d5a78", "ff9a4a"]]

static func default() -> Dictionary:
	return {name = "Rook", build = 0, hair = 0, skin = 1, hair_col = 0, eyes = 0, outfit = 0}

static func random() -> Dictionary:
	return {name = "Rook", build = randi() % BUILDS.size(), hair = randi() % HAIRS.size(), skin = randi() % SKIN.size(),
		hair_col = randi() % HAIR.size(), eyes = randi() % EYES.size(), outfit = randi() % OUTFIT.size()}

## Makes a saved avatar safe to use, whatever the file held.
static func clean(src) -> Dictionary:
	var a := default()
	if not src is Dictionary: return a
	var limit := {build = BUILDS.size(), hair = HAIRS.size(), skin = SKIN.size(), hair_col = HAIR.size(), eyes = EYES.size(), outfit = OUTFIT.size()}
	for k in limit:
		if (src.get(k) is float or src.get(k) is int): a[k] = clampi(int(src[k]), 0, limit[k] - 1)
	if src.get("name") is String:
		var n: String = src.name.strip_edges().substr(0, 12)
		if n != "": a.name = n
	return a

static func apply(a: Dictionary) -> void:
	var hair := Color(HAIR[a.hair_col]); var eye := Color(EYES[a.eyes]); var main := Color(OUTFIT[a.outfit][0])
	var set_ := func(n: String, c: Color) -> void: Palette.set_fixed(Pal.i(n), c)
	set_.call("mc_skin", Color(SKIN[a.skin]))
	set_.call("mc_hair1", hair); set_.call("mc_hair0", hair.darkened(.26))
	set_.call("mc_eye", eye); set_.call("mc_eye2", eye.lightened(.5))
	set_.call("mc_a", main); set_.call("mc_a2", main.lightened(.4) if main.v < .6 else main.darkened(.25)); set_.call("mc_b", Color(OUTFIT[a.outfit][1]))
	Palette.refresh()
