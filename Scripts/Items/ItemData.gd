class_name ItemData extends Resource

## Something that lives in a backpack. Weapons fire; trinkets boost whatever
## they reach, so where you put them matters.

enum Kind {
	WEAPON,
	TRINKET,
}

## which items a trinket's weapon and potency modifiers reach.
## Player stats (move speed, max health...) work from anywhere.
enum Target {
	ADJACENT,
	ROW,
	COLUMN,
	ALL,
}

enum Condition {
	NONE,
	## only works with nothing next to it
	ISOLATED,
	## only works in a corner of the backpack
	CORNER,
	## counts once for every item next to it
	PER_NEIGHBOR,
	## only works when every row it sits in is full
	FULL_ROW,
	## only works along the edge of the backpack
	EDGE,
	## counts once for every empty cell next to it
	PER_EMPTY_NEIGHBOR,
}

enum Rarity {
	COMMON,
	RARE,
	LEGENDARY,
}

const RARITY_MULTIPLIER: Dictionary = {
	Rarity.COMMON: 1.0,
	Rarity.RARE: 1.5,
	Rarity.LEGENDARY: 2.5,
}

const RARITY_COLOR: Dictionary = {
	Rarity.COMMON: Color(0.203922, 0.203922, 0.203922, 1),
	Rarity.RARE: Color(0.16, 0.27, 0.45, 1),
	Rarity.LEGENDARY: Color(0.5, 0.36, 0.08, 1),
}

## brighter versions for outlines and text on dark backgrounds
const RARITY_HIGHLIGHT: Dictionary = {
	Rarity.COMMON: Color("#9a9a9a"),
	Rarity.RARE: Color("#639bff"),
	Rarity.LEGENDARY: Color("#fbb954"),
}

const RARITY_PREFIX: Dictionary = {
	Rarity.COMMON: "",
	Rarity.RARE: "RARE ",
	Rarity.LEGENDARY: "LEGENDARY ",
}

const TARGET_TEXT: Dictionary = {
	Target.ADJACENT: "Adjacent",
	Target.ROW: "Same row",
	Target.COLUMN: "Same column",
	Target.ALL: "All",
}

## effects that aren't stats, checked by the systems they change
const SPECIAL_TEXT: Dictionary = {
	&"reveal_map": "Shows the whole floor on the minimap.",
	&"discount": "Shop prices -25%.",
	&"extra_row": "Clip it on: +1 backpack row for the rest of the run.",
	&"piggy_bank": "Gains 2 coupons for every room cleared. Sell it to break it open.",
	&"snow_globe": "Dashing freezes enemies around you for a moment.",
	&"fortune_cookie": "Treasure rooms offer one more item.",
	&"smoke_alarm": "Enemies take +50% damage for a second after they appear.",
	&"rubber_duck": "Shows elite rooms, vaults and shops on the minimap.",
}

## items whose special is used up the moment you get them, instead of
## going into the backpack
const INSTANT_SPECIALS: Array[StringName] = [&"extra_row"]

## matching items touching each other (at least SET_SIZE in one connected
## group) give a bonus on top of their own effects
const SET_SIZE: int = 3
const SET_NAME: Dictionary = {
	&"office": "OFFICE SUPPLIES",
	&"kitchen": "KITCHEN",
	&"checkout": "CHECKOUT",
	&"gadgets": "GADGETS",
}
## [stat, amount, is_percent]; weapon stats go to every weapon
const SET_BONUS: Dictionary = {
	&"office": [StatModifier.Stat.DAMAGE, 0.2, true],
	&"kitchen": [StatModifier.Stat.MAX_HEALTH, 25.0, false],
	&"checkout": [StatModifier.Stat.ATTACK_SPEED, 0.15, true],
	&"gadgets": [StatModifier.Stat.PIERCE, 1.0, false],
}

static func get_set_bonus(set_id: StringName) -> StatModifier:
	var bonus: Array = SET_BONUS[set_id]
	return StatModifier.create(bonus[0], bonus[1], bonus[2])

const CONDITION_TEXT: Dictionary = {
	Condition.NONE: "",
	Condition.ISOLATED: "Only works with nothing next to it.",
	Condition.CORNER: "Only works in a corner.",
	Condition.PER_NEIGHBOR: "Counts once per item next to it.",
	Condition.FULL_ROW: "Only works when its row is full.",
	Condition.EDGE: "Only works along the edge.",
	Condition.PER_EMPTY_NEIGHBOR: "Counts once per empty cell next to it.",
}

@export var id: StringName
@export var name: String
@export_multiline var flavor: String
@export var texture: Texture2D
@export var kind: Kind = Kind.TRINKET
## only used by weapons
@export var weapon_type: Global.WeaponType
## cells the item covers, relative to its top-left cell
@export var shape: Array[Vector2i] = [Vector2i.ZERO]
@export var target: Target = Target.ADJACENT
@export var condition: Condition = Condition.NONE
@export var modifiers: Array[StatModifier] = []
## false for things that only come from pickups or characters (weapons)
@export var is_offered: bool = true
## can turn up lying around or dropped by enemies during a run
@export var is_found: bool = true
## a non-stat effect from SPECIAL_TEXT, empty for none
@export var special: StringName = &""
## a key of SET_NAME, empty for none
@export var item_set: StringName = &""

func is_weapon() -> bool:
	return kind == Kind.WEAPON

func has_weapon_stats() -> bool:
	return modifiers.any(func(m: StatModifier): return m.is_weapon_stat())

func has_potency() -> bool:
	return modifiers.any(func(m: StatModifier): return m.stat == StatModifier.Stat.POTENCY)

## flavour text plus one generated line per kind of effect
func get_description(rarity: Rarity = Rarity.COMMON) -> String:
	var multiplier: float = RARITY_MULTIPLIER[rarity]
	var lines: PackedStringArray = []
	if flavor != "":
		lines.append(flavor)
	var weapon_effects: PackedStringArray = []
	var item_effects: PackedStringArray = []
	var player_effects: PackedStringArray = []
	for modifier in modifiers:
		var text: String = modifier.describe(multiplier)
		if modifier.is_player_stat():
			player_effects.append(text)
		elif modifier.stat == StatModifier.Stat.POTENCY:
			item_effects.append(text)
		else:
			weapon_effects.append(text)
	if !weapon_effects.is_empty():
		lines.append("%s weapons: %s" % [TARGET_TEXT[target], ", ".join(weapon_effects)])
	if !item_effects.is_empty():
		lines.append("%s items: %s" % [TARGET_TEXT[target], ", ".join(item_effects)])
	if !player_effects.is_empty():
		lines.append("You: %s" % ", ".join(player_effects))
	if special != &"":
		lines.append(SPECIAL_TEXT[special])
	if condition != Condition.NONE:
		lines.append(CONDITION_TEXT[condition])
	if item_set != &"":
		lines.append("%s set: %d touching for %s" % [SET_NAME[item_set].capitalize(), SET_SIZE, get_set_bonus(item_set).describe()])
	return "\n".join(lines)
