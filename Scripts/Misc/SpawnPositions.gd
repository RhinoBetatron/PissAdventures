class_name SpawnPositions extends Node

signal is_ready

var rng = RandomNumberGenerator.new()

@export var tile_map: TileMap
@export var level_generator: LevelGenerator
var spawnable_tiles: Array[Vector2i]

func _on_level_generator_done() -> void:
	spawnable_tiles.clear()
	for coord in level_generator.map:
		spawnable_tiles.append(coord)
	is_ready.emit()

func get_random_spawn_position() -> Vector2i:
	var tile = rng.randi_range(0, spawnable_tiles.size() - 1)
	return spawnable_tiles[tile]

func get_random_spawn_position_centered() -> Vector2:
	return get_random_spawn_position() as Vector2 * 16 + Vector2(8.0,8.0)
