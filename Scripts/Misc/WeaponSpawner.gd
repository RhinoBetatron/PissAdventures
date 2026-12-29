class_name WeaponSpawner extends Node

var weapon_pickups: Array[PackedScene] = [
	preload("res://Scenes/Weapons/RevolverWeapon/revolver_weapon_pickup.tscn") as PackedScene,
	preload("res://Scenes/Weapons/BeeWeapon/bee_weapon_pickup.tscn") as PackedScene,
	preload("res://Scenes/Weapons/FishWeapon/fish_weapon_pickup.tscn") as PackedScene,
	preload("res://Scenes/Weapons/PencilWeapon/pencil_weapon_pickup.tscn") as PackedScene,
	preload("res://Scenes/Weapons/CactusWeapon/cactus_weapon_pickup.tscn") as PackedScene,
	preload("res://Scenes/Weapons/SniperWeapon/sniper_weapon_pick_up.tscn") as PackedScene,
	preload("res://Scenes/Weapons/LeafBlower/leaf_blower_weapon_pickup.tscn") as PackedScene,
	preload("res://Scenes/Weapons/Stapler/stapler_weapon_pickup.tscn") as PackedScene,
	preload("res://Scenes/Weapons/Frisbee/frisbee_weapon_pickup.tscn") as PackedScene,
]

@export var spawn_positions: SpawnPositions

var is_spawn_enabled: bool = false
var spawn_counter = 5
var current_spawn_counter = 0

signal pick_up(weapon_type: int, player: Player)

func _on_experience_hook_lvl_up() -> void:
	spawn_weapon(spawn_positions.get_random_spawn_position_centered())

func spawn_weapon(_position: Vector2) -> void:
	var weapon = roll_weapon()
	get_parent().add_sibling.call_deferred(weapon)
	weapon.global_position = _position
	weapon.weapon_pick_up.connect(emit_pick_up)

func _on_spawn_positions_is_ready() -> void:
	is_spawn_enabled = true

## only weapons unlocked in the Pawn Shop can show up (index == WeaponType)
func roll_weapon() -> WeaponPickup:
	var pool: Array = range(weapon_pickups.size()).filter(func(i): return SaveData.is_weapon_unlocked(i))
	return weapon_pickups[pool.pick_random()].instantiate() as WeaponPickup

## the weapon goes into the backpack of whoever touched it
func emit_pick_up(weapon_type: int, player: Player) -> void:
	if is_instance_valid(player) and player.backpack != null:
		player.receive_item(InventoryItem.create(Catalog.get_weapon_item(weapon_type)))
	pick_up.emit(weapon_type, player)

