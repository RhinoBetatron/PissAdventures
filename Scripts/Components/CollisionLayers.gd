class_name CollisionLayers

## Physics layer bits, matching Project Settings > Layer Names > 2D Physics.
## Attacks only ever look for hurtboxes (and terrain), never for bodies,
## so movement colliders can't block or swallow hits.
const TERRAIN: int = 1 << 0
const PLAYER: int = 1 << 1
const ENEMY: int = 1 << 2
const UPGRADES: int = 1 << 3
const WEAPONS: int = 1 << 4
const ATTACKS: int = 1 << 5
const PLAYER_HURTBOX: int = 1 << 6
const ENEMY_HURTBOX: int = 1 << 7

static func hurtbox_mask_for(is_player_attack: bool) -> int:
	return ENEMY_HURTBOX if is_player_attack else PLAYER_HURTBOX
