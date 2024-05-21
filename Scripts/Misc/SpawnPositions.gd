class_name SpawnPositions extends Node

signal is_ready

var rng = RandomNumberGenerator.new()

@export var tile_map: TileMap
var spawnable_tiles: Array[Vector2i]

func _on_walker_generator_generation_finished() -> void:
	var spawnable_tile_count: int = 0
	for coord in tile_map.get_used_cells(0):
		var tile_data: TileData = tile_map.get_cell_tile_data(0, coord, false)
		if tile_data.get_custom_data("spawnable"):
			spawnable_tiles.append(coord)
			spawnable_tile_count += 1
			is_ready.emit()
	print(str(spawnable_tile_count))

func get_random_spawn_position() -> Vector2i:
	var tile = rng.randi_range(0, spawnable_tiles.size() - 1)
	return spawnable_tiles[tile]
