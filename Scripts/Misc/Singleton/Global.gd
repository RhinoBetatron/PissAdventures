extends Node

enum WeaponType {
	REVOLVER = 0,
	BEE_GUN = 1,
	FISH_GUN = 2,
	PENCIL_GUN = 3,
	CACTUS_GUN = 4,
	SNIPER_GUN = 5,
	LEAF_BLOWER = 6,
	STAPLER = 7,
	FRISBEE = 8,
}

enum AttackType {
	REVOLVER_ATTACK = 0,
	BEE_ATTACK = 1,
	FISH_ATTACK = 2,
	FISH_ATTACK_MELEE = 3,
	PENCIL_ATTACK = 4,
	CACTUS_ATTACK = 5,
	SNIPER_ATTACK = 6,
}

func reset() -> void:
	PlayerRegistry.reset()
	Catalog.reset()
	EnemyStore.reset()
	GameFeel.reset()
	RunState.reset()
