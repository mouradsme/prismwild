class_name Pal
## The master palette. Models store an index into this table in COLOR.r.
## Entries 0-159 are fixed colours, 160-247 are cycling ranges, 248-255 are light and sky.

const FIXED := [
	["black", "14121f"], ["white", "fff8ec"],
	["grass0", "4f9b4a"], ["grass1", "62ad4e"], ["grass2", "78bd55"],
	["gold0", "b98a3a"], ["gold1", "cfa045"], ["gold2", "deb757"],
	["teal0", "3a8c7c"], ["teal1", "4a9f88"], ["teal2", "62b397"],
	["dusk0", "5d5597"], ["dusk1", "6f63a8"], ["dusk2", "8574ba"],
	["ash0", "39323f"], ["ash1", "473d4a"], ["ash2", "574a55"],
	["sand0", "dcc288"], ["sand1", "ead49c"], ["seabed", "5f9c94"],
	["dirt0", "b08a5c"], ["dirt1", "bf9a68"],
	["rock0", "77707f"], ["rock1", "8b8390"], ["rock2", "a0979f"], ["rock3", "675f73"],
	["warm0", "9a6d5a"], ["warm1", "b08168"], ["warm2", "c29778"], ["warm3", "855c51"],
	["basalt0", "2f2936"], ["basalt1", "3d3543"], ["basalt2", "4a404d"],
	["bark0", "6b4a3a"], ["bark1", "7f5a45"], ["bark2", "d9cbb8"],
	["leaf0", "2f7d4f"], ["leaf1", "3f9455"], ["leaf2", "5bab5b"],
	["pine0", "24635a"], ["pine1", "2f7768"], ["pine2", "41907a"],
	["autumn0", "c2603a"], ["autumn1", "d97e42"], ["autumn2", "eba24f"],
	["petal0", "f26d85"], ["petal1", "ffd166"], ["petal2", "8fb8ff"], ["petal3", "fff1e0"],
	["stone0", "a79f98"], ["stone1", "beb6aa"], ["stone2", "d5ccbb"], ["moss", "7f9a5a"],
	["wood0", "8a5f3f"], ["wood1", "a67850"], ["wood2", "c0935f"],
	["metal0", "6a7488"], ["metal1", "9aa6b8"], ["metal2", "d6deea"],
	["brass0", "b4802f"], ["brass1", "e2b04a"], ["brass2", "ffd877"],
	["skin0", "f3c5a0"], ["skin1", "d99a75"], ["skin2", "a9694b"], ["blush", "ee9a86"],
	["rook_hair0", "7d2430"], ["rook_hair1", "b5373a"], ["rook_a", "33303f"], ["rook_b", "c9453b"], ["rook_c", "f1e3cd"],
	["nerin_hair0", "b9d5e8"], ["nerin_hair1", "e8f5fb"], ["nerin_a", "24507c"], ["nerin_b", "3f8dbd"], ["nerin_c", "f4efe2"],
	["vesk_hair0", "34264f"], ["vesk_hair1", "513a78"], ["vesk_a", "403a63"], ["vesk_b", "9a66d8"], ["vesk_c", "f0d060"],
	["leather0", "5a3d33"], ["leather1", "7a5442"],
	["eye_r", "e07a2e"], ["eye_n", "2f8fd0"], ["eye_v", "b478ff"],
	["puff0", "d8654f"], ["puff1", "ef8a64"], ["puff2", "ffe2c0"], ["puff3", "8b3e47"],
	["husk0", "4f5a63"], ["husk1", "69757a"], ["husk2", "86938f"],
	["wisp0", "2c2748"], ["wisp1", "463c6e"], ["cloth0", "a83f48"], ["cloth1", "c95b55"],
	["cloud0", "e8eef7"], ["cloud1", "ffffff"], ["hit", "ffffff"],
	["water_deep", "1f6d9c"], ["lava_crust", "3a1a1c"],
	# main character: rewritten at run time from the player's choices
	["mc_skin", "f6c9a4"], ["mc_hair0", "7d2430"], ["mc_hair1", "b5373a"], ["mc_eye", "e07a2e"], ["mc_eye2", "f4b98a"],
	["mc_a", "33303f"], ["mc_a2", "7a7688"], ["mc_b", "c9453b"],
	["eye_n2", "9fd4f5"], ["eye_v2", "dcc0ff"], ["lip", "c2675f"],
	["grass3", "a5d968"], ["gold3", "f2d27a"], ["teal3", "8fd3b0"], ["dusk3", "a99bdc"],
]

## name: [first index, steps per second, colours]
const CYCLES := {
	"water": [160, 2.6, ["2f9dbb","2f9dbb","36a6c0","36a6c0","3fb0c6","4dbccd","6fd0d8","c9f3ee","8bdcdf","4dbccd","3fb0c6","36a6c0","36a6c0","2f9dbb","2f9dbb","2c96b6"]],
	"lava": [176, 3.0, ["8f1f1c","a82a1c","c43a1c","dd4f1d","f06a20","fb8a2a","ffb03c","ffd860","fff0a0","ffd860","ffb03c","fb8a2a","f06a20","dd4f1d","c43a1c","a82a1c"]],
	"crystal": [192, 2.4, ["5fd4ff","7ab4ff","a48dff","d17cf5","f57ccf","d17cf5","a48dff","7ab4ff"]],
	"prism": [200, 0.7, ["ff8fb1","ffb38a","ffe08a","b4ea9a","8fe3d0","8fc4ff","b0a0ff","e39af0"]],
	"flame": [208, 9.0, ["ffef9a","ffd34f","ffa92f","ff7a22","ea4a1f","ff7a22","ffa92f","ffd34f"]],
	"rune": [216, 3.5, ["2a6a86","2f8ba2","46b8c4","8af0e6","e4fffb","8af0e6","46b8c4","2f8ba2"]],
	"tide": [224, 8.0, ["1f6fd6","2f93ea","4ab8f7","86dcff","d6f6ff","86dcff","4ab8f7","2f93ea"]],
	"storm": [232, 14.0, ["6a35c8","8a4fe8","b07bff","dcb8ff","ffffff","dcb8ff","b07bff","8a4fe8"]],
	"wind": [240, 6.0, ["bfeedd","a5e4d2","8fd8c8","a5e4d2","d8f8ea","ffffff","d8f8ea","a5e4d2"]],
}

const SUN := 248
const SHADE := 249
const FOG := 250
const SKY := 251 # five entries, zenith to horizon

## Time of day keyframes: hour, sun, shade, fog, sky[5]
const DAY := [
	[0.0, "7f93d6", "3a4180", "2c3a73", ["0d1238","16205a","22307a","33468f","4a63a6"]],
	[5.0, "8d93d0", "454284", "4a4a86", ["161a4c","2a2e70","50488e","8a629c","c4839c"]],
	[6.8, "ffd0a0", "8a719f", "e9b6a6", ["3a62ad","6f86c4","b79ac2","f0b3a4","ffd9a8"]],
	[9.5, "fff3d8", "8a93bd", "bfe0ec", ["1f6fd6","3f92ea","6fb8f2","a4d8f6","d6f0f2"]],
	[15.0, "fff0cf", "8b92ba", "c2e1e8", ["1e6bd0","3e8ee6","70b6ee","a8d6f0","def0e6"]],
	[18.2, "ffbf80", "866a9c", "f0ab8c", ["34509c","6d64ac","bd78a4","f59a80","ffcf8a"]],
	[20.0, "a69ada", "4c4688", "5a4f90", ["1a2058","2f3278","554c96","8b67a2","c0829c"]],
	[24.0, "7f93d6", "3a4180", "2c3a73", ["0d1238","16205a","22307a","33468f","4a63a6"]],
]

static var _index := {}

static func i(name: String) -> int:
	if _index.is_empty():
		for n in FIXED.size():
			_index[FIXED[n][0]] = n
		for c in CYCLES:
			for k in CYCLES[c][2].size():
				_index["%s%d" % [c, k]] = CYCLES[c][0] + k
	assert(_index.has(name), "Unknown palette entry " + name)
	return _index.get(name, 0)

static func color(name: String) -> Color:
	var n := i(name)
	if n < FIXED.size():
		return Color(FIXED[n][1])
	for c in CYCLES:
		var k: int = n - CYCLES[c][0]
		if k >= 0 and k < CYCLES[c][2].size():
			return Color(CYCLES[c][2][k])
	return Color.MAGENTA
