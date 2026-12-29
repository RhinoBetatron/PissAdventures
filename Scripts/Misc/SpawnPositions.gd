class_name SpawnPositions extends Node

signal is_ready

const TILE_SIZE: int = 16

var rng = RandomNumberGenerator.new()

@export var tile_map: TileMap
@export var level_generator: LevelGenerator
var spawnable_tiles: Array[Vector2i]
var plan: FloorPlan

func _on_level_generator_done() -> void:
	spawnable_tiles.clear()
	for coord in level_generator.map:
		spawnable_tiles.append(coord)
	plan = level_generator.plan
	is_ready.emit()

static func tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile) * TILE_SIZE + Vector2.ONE * TILE_SIZE / 2.0

static func world_to_tile(position: Vector2) -> Vector2i:
	return Vector2i((position / TILE_SIZE).floor())

func get_random_spawn_position() -> Vector2i:
	var tile = rng.randi_range(0, spawnable_tiles.size() - 1)
	return spawnable_tiles[tile]

func get_random_spawn_position_centered() -> Vector2:
	return get_random_spawn_position() as Vector2 * 16 + Vector2(8.0,8.0)

## middle of the start room, where every floor begins
func get_player_spawn_position() -> Vector2:
	return tile_to_world(plan.start_room.get_center())

## a random floor tile of `room`, at least `min_distance` from every point
## in `avoid`; falls back to the room's middle
func get_random_position_in_room(room: FloorPlan.Room, avoid: Array = [], min_distance: float = 0.0) -> Vector2:
	var tiles: Array = room.tiles.keys()
	for attempt in 30:
		var position: Vector2 = tile_to_world(tiles[rng.randi_range(0, tiles.size() - 1)])
		if avoid.all(func(point: Vector2): return point.distance_to(position) >= min_distance):
			return position
	return tile_to_world(room.get_center())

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
