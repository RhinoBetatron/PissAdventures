class_name Biome extends RefCounted

## What each act looks and plays like: its floor tiles, music, the mix of
## enemies that turn up and the boss at the end. Endless mode cycles
## through them again.

enum Type {
	## act 1: blobs, caterpillars and roombas between the shelves
	STOCKROOM,
	## act 2: froggies, eye bats and raccoons going through the stalls
	FLEA_MARKET,
	## act 3: armoured bots and runaway carts on the rubbish heaps
	LANDFILL,
}

const NAME: Dictionary = {
	Type.STOCKROOM: "THE STOCKROOM",
	Type.FLEA_MARKET: "THE FLEA MARKET",
	Type.LANDFILL: "THE LANDFILL",
}

const TILESET: Dictionary = {
	Type.STOCKROOM: LevelGenerator.Tileset.STONE,
	Type.FLEA_MARKET: LevelGenerator.Tileset.WOOD,
	Type.LANDFILL: LevelGenerator.Tileset.LANDFILL,
}

const MUSIC: Dictionary = {
	Type.STOCKROOM: &"act1",
	Type.FLEA_MARKET: &"act2",
	Type.LANDFILL: &"act3",
}

const BOSS: Dictionary = {
	Type.STOCKROOM: preload("res://Scenes/Entities/Enemies/boss.tscn"),
	Type.FLEA_MARKET: preload("res://Scenes/Entities/Enemies/king_froggy.tscn"),
	Type.LANDFILL: preload("res://Scenes/Entities/Enemies/final_bill.tscn"),
}

const BOSS_NAME: Dictionary = {
	Type.STOCKROOM: "THE REGIONAL MANAGER",
	Type.FLEA_MARKET: "KING FROGGY",
	Type.LANDFILL: "THE FINAL BILL",
}

const BLOB: PackedScene = preload("res://Scenes/Entities/Enemies/blob.tscn")
const RAUPI: PackedScene = preload("res://Scenes/Entities/Enemies/raupi.tscn")
const EYE_BAT: PackedScene = preload("res://Scenes/Entities/Enemies/eye_bat_enemy.tscn")
const FROGGY: PackedScene = preload("res://Scenes/Entities/Enemies/froggy.tscn")
const BLOB_BOT: PackedScene = preload("res://Scenes/Entities/Enemies/blob_bot.tscn")
const ROOMBA: PackedScene = preload("res://Scenes/Entities/Enemies/roomba.tscn")
const RACCOON: PackedScene = preload("res://Scenes/Entities/Enemies/raccoon.tscn")
const RUNAWAY_CART: PackedScene = preload("res://Scenes/Entities/Enemies/runaway_cart.tscn")

## each act's enemies and how often each turns up relative to the others
static func get_enemy_weights(type: Type) -> Dictionary:
	match type:
		Type.FLEA_MARKET:
			return {FROGGY: 3, EYE_BAT: 2, RACCOON: 2, BLOB: 1, RAUPI: 1}
		Type.LANDFILL:
			return {BLOB_BOT: 3, RUNAWAY_CART: 2, EYE_BAT: 2, FROGGY: 1, RACCOON: 1}
	return {BLOB: 3, RAUPI: 2, ROOMBA: 2, FROGGY: 1, EYE_BAT: 1}

static func for_act(act: int) -> Type:
	return (act % Type.size()) as Type

static func current() -> Type:
	return for_act(RunState.get_act())

## a weighted random pick from the act's enemies; `allow` filters the pool
static func pick_enemy_scene(type: Type, allow: Callable = Callable()) -> PackedScene:
	var weights: Dictionary = get_enemy_weights(type)
	var total: int = 0
	for scene in weights:
		if !allow.is_valid() or allow.call(scene):
			total += weights[scene]
	if total == 0:
		return weights.keys()[0]
	var roll: int = randi() % total
	for scene in weights:
		if allow.is_valid() and !allow.call(scene): continue
		roll -= weights[scene]
		if roll < 0:
			return scene
	return weights.keys()[0]
