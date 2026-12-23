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

## centre of the spawnable tile closest to `target`
func get_spawn_position_near(target: Vector2) -> Vector2:
	var best: Vector2i = spawnable_tiles[0]
	var best_distance: float = INF
	for tile in spawnable_tiles:
		var distance: float = (Vector2(tile) * 16 + Vector2(8, 8)).distance_squared_to(target)
		if distance < best_distance:
			best_distance = distance
			best = tile
	return Vector2(best) * 16 + Vector2(8.0, 8.0)
