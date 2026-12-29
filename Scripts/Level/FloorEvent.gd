class_name FloorEvent extends RefCounted

## A twist some floors get: bigger waves, a sale, darkness... Picked from the
## floor's seed, so the same run always gets the same events.

enum Type {
	NONE,
	## bigger waves, more coupons
	RUSH_HOUR,
	## everything in the shop is half price
	CLEARANCE,
	## more XP, tougher enemies
	OVERTIME,
	## rooms drop items more often, and rarer ones
	LUCKY_DAY,
	## the lights are out; you only see around players
	POWER_CUT,
}

const NAME: Dictionary = {
	Type.NONE: "",
	Type.RUSH_HOUR: "RUSH HOUR",
	Type.CLEARANCE: "CLEARANCE SALE",
	Type.OVERTIME: "OVERTIME",
	Type.LUCKY_DAY: "LUCKY DAY",
	Type.POWER_CUT: "POWER CUT",
}

const DESCRIPTION: Dictionary = {
	Type.NONE: "",
	Type.RUSH_HOUR: "Bigger waves, more coupons.",
	Type.CLEARANCE: "Everything in the shop is half price.",
	Type.OVERTIME: "More XP, tougher enemies.",
	Type.LUCKY_DAY: "Rooms drop more items, and rarer ones.",
	Type.POWER_CUT: "The lights are out.",
}

## chance for a floor (from floor 2, not boss floors) to have an event
const CHANCE: float = 0.5

## no event on floor 1 or boss floors
static func pick(floor_seed: int, floor_number: int, is_boss_floor: bool) -> Type:
	if floor_number < 2 or is_boss_floor:
		return Type.NONE
	var rng := RandomNumberGenerator.new()
	# offset so the event doesn't move in lockstep with the layout's first rolls
	rng.seed = floor_seed + 7919
	if rng.randf() >= CHANCE:
		return Type.NONE
	return rng.randi_range(1, Type.size() - 1) as Type

static func wave_multiplier(type: Type) -> float:
	return 1.4 if type == Type.RUSH_HOUR else 1.0

static func coupon_multiplier(type: Type) -> float:
	return 1.5 if type == Type.RUSH_HOUR else 1.0

static func shop_price_multiplier(type: Type) -> float:
	return 0.5 if type == Type.CLEARANCE else 1.0

static func xp_multiplier(type: Type) -> float:
	return 1.5 if type == Type.OVERTIME else 1.0

static func enemy_health_multiplier(type: Type) -> float:
	return 1.25 if type == Type.OVERTIME else 1.0

static func item_chance(type: Type, base: float) -> float:
	return maxf(base, 0.6) if type == Type.LUCKY_DAY else base
