class_name UpgradeData extends Resource

@export var name: String
@export_multiline var description: String
@export var texture: Texture
@export var type: UpgradeType
@export var amount: float

enum UpgradeType {
	MoveSpeed,
	AttackDuration,
	AttackDamage,
	CritChance,
	ProjectileCount,
	PierceCount,
	Ricochet,
	Homing,
	DuctTape,
	ExpiredCoupon,
	BuyOneGetOne,
	PriceTag,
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

const RARITY_PREFIX: Dictionary = {
	Rarity.COMMON: "",
	Rarity.RARE: "RARE ",
	Rarity.LEGENDARY: "LEGENDARY ",
}
