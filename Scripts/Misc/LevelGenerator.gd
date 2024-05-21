class_name LevelGenerator extends Node

@export var walkers_amount: int = 1
@export var walker_distance: int = 100
@export var walker_start_position: Vector2i = Vector2i.ZERO
@export var world_size: int = 250

@export var world: TileMap

var walkers: Array[RhinoWalker]

var world_coordinates: Array[Vector2i]
var filling_coordinates: Array[Vector2i]

var walker_paths: Array[Vector2i]
var walker_bounds: Rect2i

signal done

func _ready() -> void:
	for walker in walkers_amount:
		walkers.append(RhinoWalker.new())
	create_world_coordinates()
	spawn_walkers()
	create_walker_bounding_box()
	place_floor()
	subtract_floor_from_map()
	add_filling_to_world()
	done.emit()
	
func create_world_coordinates() -> void:
	var coordinate = Vector2i.ZERO
	for x in world_size:
		for y in world_size:
			world_coordinates.append(Vector2i(x,y))
			world_coordinates.append(Vector2i(-x,y))
			world_coordinates.append(Vector2i(x,-y))
			world_coordinates.append(Vector2i(-x,-y))
	
func spawn_walkers() -> void:
	for walker in walkers:
		walker_paths.append_array(walker.walk(walker_distance, walker_start_position))

func create_walker_bounding_box() -> void:
	var min_bound: Vector2i = Vector2i.ZERO
	var max_bound: Vector2i = Vector2i.ZERO
	for coord in walker_paths:
		if coord.x > max_bound.x:
			max_bound.x = coord.x
		if coord.x < min_bound.x:
			min_bound.x = coord.x
		if coord.y > max_bound.y:
			max_bound.y = coord.y
		if coord.y < min_bound.y:
			min_bound.y = coord.y
	walker_bounds = Rect2i(min_bound, max_bound)

func place_floor() -> void:
	for coords in walker_paths:
		world.set_cell(0, coords, 1, Vector2i(3,3))

func subtract_floor_from_map() -> void:
	filling_coordinates = world_coordinates.filter(remove_floor_filter)

func remove_floor_filter(coordinate: Vector2i):
	return !walker_paths.has(coordinate)

func add_filling_to_world() -> void:
	world.set_cells_terrain_connect(0, filling_coordinates, 0, 0)

