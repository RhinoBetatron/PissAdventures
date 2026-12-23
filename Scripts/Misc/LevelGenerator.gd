@tool
class_name LevelGenerator extends Node

enum Layer {
	GROUND,
	WALLS,
	WALLS_TOP,
}

enum Tile {
	GROUND,
	WALL,
	WALL_TOP,
}

enum Tileset {
	STONE,
	WOOD,
}

const tile_coords: Dictionary = {
	Tile.GROUND: [
		Vector2i(0, 0),
		Vector2i(1, 0),
		Vector2i(0, 1),
		Vector2i(1, 1),
	],
	Tile.WALL: [
		Vector2i(3, 0)
	],
	Tile.WALL_TOP: [
		Vector2i(4, 0)
	],
}

@export var generate: bool = false:
	set(value):
		if Engine.is_editor_hint():
			generate_level()

@export var clear: bool = false:
	set(value):
		if Engine.is_editor_hint():
			tilemap.clear()
			shadow_map.clear()

@export_group("Map Settings")
@export var size: int = 12
@export var distance: int = 100
@export var iterations: int = 5
@export var start_position: Vector2i = Vector2i.ZERO

@export var map_size: int = 50
@export var tileset: Tileset = Tileset.STONE


@export_group("References")
@export var tilemap: TileMap
@export var shadow_map: TileMap

var walker: Walker

var map: Array[Vector2i] = []
## same coords as map, used for fast lookups
var map_lookup: Dictionary = {}

signal done

func _ready() -> void:
	if Engine.is_editor_hint(): return
	generate_level()

func generate_level() -> void:
	walker = create_walker()
	map = walker.get_map()
	map_lookup.clear()
	for coord in map:
		map_lookup[coord] = true
	populate_tilemap()
	done.emit()

func create_walker() -> Walker:
	return Walker.new(size, distance, iterations, start_position)

func populate_tilemap() -> void:
	tilemap.clear()
	shadow_map.clear()
	for x in (map_size * 2) + 1:
		for y in (map_size * 2) + 1:
			var coord: Vector2i = Vector2i(x - map_size, y - map_size)
			if map_lookup.has(coord):
				create_tile(coord, Tile.GROUND)
			else:
				create_tile(coord, Tile.WALL)
				create_tile(coord, Tile.WALL_TOP)
			create_shadow(coord)

func create_shadow(coord: Vector2i) -> void:
	for x in 3:
		for y in 3:
			var adjacent: Vector2i = Vector2i(x - 1, y - 1)
			if adjacent == Vector2i.ZERO: continue
			if map_lookup.has(coord + adjacent): return
	shadow_map.set_cell(0, coord, 0, Vector2i(0, 0))

func create_tile(coord: Vector2i, tile: Tile) -> void:
	var layer: Layer = tile as Layer
	var atlas_coords: Array = (tile_coords[tile] as Array).duplicate()
	atlas_coords.shuffle()
	tilemap.set_cell(layer, coord, tileset, atlas_coords[0] as Vector2i)


