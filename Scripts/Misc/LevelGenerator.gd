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

## matches the source ids in new_world_tileset.tres
enum Tileset {
	STONE,
	WOOD,
	LANDFILL,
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
## solid wall painted around the floor plan so the camera never sees void
@export var wall_margin: int = 24
@export var tileset: Tileset = Tileset.STONE
## floor number used when generating from the editor
@export var editor_floor: int = 3


@export_group("References")
@export var tilemap: TileMap
@export var shadow_map: TileMap

var plan: FloorPlan

var map: Array[Vector2i] = []
## same coords as map, used for fast lookups
var map_lookup: Dictionary = {}

signal done

func _ready() -> void:
	if Engine.is_editor_hint(): return
	generate_level()

func generate_level() -> void:
	if Engine.is_editor_hint():
		plan = FloorPlan.generate(randi(), editor_floor)
	else:
		plan = FloorPlan.generate(RunState.get_floor_seed(), RunState.current_floor, RunState.is_boss_floor())
		RunState.floor_event = FloorEvent.pick(RunState.get_floor_seed(), RunState.current_floor, RunState.is_boss_floor())
		tileset = Biome.TILESET[Biome.current()]
	map_lookup = plan.tiles.duplicate()
	map.assign(map_lookup.keys())
	populate_tilemap()
	done.emit()

func populate_tilemap() -> void:
	tilemap.clear()
	shadow_map.clear()
	var bounds: Rect2i = plan.get_bounds().grow(wall_margin)
	for x in range(bounds.position.x, bounds.end.x):
		for y in range(bounds.position.y, bounds.end.y):
			var coord := Vector2i(x, y)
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

## walls a set of floor tiles off (locked doors), or opens them again
func set_blocked(coords: Array[Vector2i], blocked: bool) -> void:
	for coord in coords:
		if blocked:
			create_tile(coord, Tile.WALL)
			create_tile(coord, Tile.WALL_TOP)
		else:
			tilemap.erase_cell(Layer.WALLS, coord)
			tilemap.erase_cell(Layer.WALLS_TOP, coord)

func create_tile(coord: Vector2i, tile: Tile) -> void:
	var layer: Layer = tile as Layer
	var atlas_coords: Array = (tile_coords[tile] as Array).duplicate()
	atlas_coords.shuffle()
	tilemap.set_cell(layer, coord, tileset, atlas_coords[0] as Vector2i)


