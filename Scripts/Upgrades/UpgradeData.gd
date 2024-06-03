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
}
