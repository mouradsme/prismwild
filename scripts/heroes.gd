class_name Heroes
## Party data. The first hero is the player's own: its look and name come from Game.avatar.
## Companion names are placeholders until the story is written.

const LIST := [
	{
		id = "mc", name = "Hero", element = Elements.EMBER, color = Color("ff8a45"), hp = 620.0, atk = 46.0, ranged = false,
		combo = [["slash_r", .42, .16, .95], ["slash_l", .42, .16, 1.0], ["overhead", .62, .28, 1.6]], reach = 2.7,
		skill = "Cinder Arc", skill_cd = 6.0, burst = "Kiln Breaker", burst_cost = 60.0,
	},
	{
		id = "nerin", name = "Nerin", element = Elements.TIDE, color = Color("56b8ff"), hp = 500.0, atk = 40.0, ranged = true,
		combo = [["cast_r", .4, .16, .8], ["cast_l", .4, .16, .8], ["raise", .62, .26, 1.4]], reach = 13.0,
		skill = "Mending Pool", skill_cd = 10.0, burst = "Moonwell", burst_cost = 60.0,
	},
	{
		id = "vesk", name = "Vesk", element = Elements.STORM, color = Color("b98aff"), hp = 540.0, atk = 43.0, ranged = false,
		combo = [["thrust", .32, .12, .7], ["thrust", .3, .12, .75], ["slash_r", .4, .15, .9], ["spin", .6, .22, 1.4]], reach = 3.2,
		skill = "Skylance", skill_cd = 7.0, burst = "Thunderhead", burst_cost = 60.0,
	},
]

static func label(def: Dictionary) -> String:
	return Game.avatar.name if def.id == "mc" else def.name

static func xp_needed(level: int) -> int:
	return 60 + 45 * (level - 1)

static func scale(level: int) -> float:
	return 1.0 + 0.12 * (level - 1)
