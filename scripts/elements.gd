class_name Elements
## Element and reaction rules. No nodes, so it can be tested alone.

enum { NONE, EMBER, TIDE, STORM }

const NAMES := ["Physical", "Ember", "Tide", "Storm"]
const FX := ["wind", "flame", "tide", "storm"]
const COLORS := [Color("fff4e0"), Color("ff9a4a"), Color("6fc4ff"), Color("c79bff")]
const AURA_TIME := 7.0

## Applies an element to a target that already carries `aura`.
## Returns {aura, mult, reaction}; reaction is "" when nothing happens.
static func react(aura: int, element: int) -> Dictionary:
	if element == NONE:
		return {aura = aura, mult = 1.0, reaction = ""}
	if aura == NONE or aura == element:
		return {aura = element, mult = 1.0, reaction = ""}
	var pair := aura + element
	if pair == EMBER + TIDE: # one hit, much harder
		return {aura = NONE, mult = 1.9, reaction = "Steamburst"}
	if pair == EMBER + STORM: # damage around the target and knockback
		return {aura = NONE, mult = 1.2, reaction = "Overblast"}
	# Tide + Storm jumps to nearby enemies, stuns, and leaves the target wet
	return {aura = TIDE, mult = 1.25, reaction = "Chainshock"}

static func damage(attack: float, mult: float, defense: float) -> int:
	return maxi(1, int(round(attack * mult * 100.0 / (100.0 + defense))))
