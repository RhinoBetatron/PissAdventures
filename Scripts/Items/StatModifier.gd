class_name StatModifier extends Resource

## One stat change an item (or character) gives. Flat amounts add to the
## stat, percent amounts add up and then multiply it, so two +10% items make
## +20%, not +21%.

enum Stat {
	DAMAGE,
	ATTACK_SPEED,
	CRIT_CHANCE,
	CRIT_DAMAGE,
	PROJECTILES,
	PIERCE,
	RICOCHET,
	HOMING,
	WALL_SPLIT,
	CRIT_EXPLOSION,
	BUY_ONE_GET_ONE,
	PRICE_TAG,
	MOVE_SPEED,
	PICKUP_RADIUS,
	MAX_HEALTH,
	## makes the trinkets it reaches stronger
	POTENCY,
}

const PLAYER_STATS: Array = [Stat.MOVE_SPEED, Stat.PICKUP_RADIUS, Stat.MAX_HEALTH]

const STAT_NAME: Dictionary = {
	Stat.DAMAGE: "damage",
	Stat.ATTACK_SPEED: "attack speed",
	Stat.CRIT_CHANCE: "crit chance",
	Stat.CRIT_DAMAGE: "crit damage",
	Stat.PROJECTILES: "projectile",
	Stat.PIERCE: "pierce",
	Stat.RICOCHET: "ricochet",
	Stat.HOMING: "homing",
	Stat.WALL_SPLIT: "wall split",
	Stat.CRIT_EXPLOSION: "crit splash",
	Stat.BUY_ONE_GET_ONE: "free volley",
	Stat.PRICE_TAG: "price tag",
	Stat.MOVE_SPEED: "move speed",
	Stat.PICKUP_RADIUS: "pickup radius",
	Stat.MAX_HEALTH: "max health",
	Stat.POTENCY: "effect",
}

## flat stats that are fractions and read better as percentages
const SHOWN_AS_PERCENT: Array = [Stat.CRIT_CHANCE, Stat.CRIT_DAMAGE, Stat.CRIT_EXPLOSION, Stat.PRICE_TAG, Stat.POTENCY]
## stats that get rounded to whole numbers when a weapon uses them
const WHOLE_NUMBER_STATS: Array = [Stat.PROJECTILES, Stat.PIERCE, Stat.RICOCHET, Stat.WALL_SPLIT, Stat.BUY_ONE_GET_ONE]

@export var stat: Stat
@export var amount: float
@export var is_percent: bool = false

static func create(_stat: Stat, _amount: float, _is_percent: bool = false) -> StatModifier:
	var modifier := StatModifier.new()
	modifier.stat = _stat
	modifier.amount = _amount
	modifier.is_percent = _is_percent
	return modifier

func is_player_stat() -> bool:
	return PLAYER_STATS.has(stat)

func is_weapon_stat() -> bool:
	return stat != Stat.POTENCY and !is_player_stat()

func describe(multiplier: float = 1.0) -> String:
	var value: float = amount * multiplier
	var sign: String = "+" if value >= 0.0 else "-"
	value = absf(value)
	if is_percent or SHOWN_AS_PERCENT.has(stat):
		return "%s%s%% %s" % [sign, format_number(value * 100.0), STAT_NAME[stat]]
	if WHOLE_NUMBER_STATS.has(stat):
		value = roundf(value)
	var name: String = STAT_NAME[stat]
	if stat == Stat.PROJECTILES and value != 1.0:
		name += "s"
	return "%s%s %s" % [sign, format_number(value), name]

static func format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return "%.1f" % value
