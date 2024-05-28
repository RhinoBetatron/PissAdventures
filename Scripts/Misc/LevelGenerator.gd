class_name LevelGenerator extends Node

@export var walkers_amount: int = 1
@export var walker_distance: int = 100
@export var walker_spray: int = 0
@export var world_size: int = 250

@export var world: TileMap

var walkers: Array[RhinoWalker]

var world_coordinates: Array[Vector2i]
var filling_coordinates: Array[Vector2i]
var connected_wall_coordinates: Array[Vector2i]
var single_wall_coordinates: Array[Vector2i]

var walker_paths: Array[Vector2i]

signal done

func _ready() -> void:
	for walker in walkers_amount:
		walkers.append(RhinoWalker.new())
	create_world_coordinates()
	spawn_walkers()
	subtract_floor_from_map()
	post_processing()
	set_tiles()
	done.emit()
	
#region Coordinate Processing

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
		var walker_start_position: Vector2i = Vector2i(randi() % walker_spray, randi() % walker_spray)
		walker_paths.append_array(walker.walk(walker_distance, walker_start_position))

func subtract_floor_from_map() -> void:
	filling_coordinates = world_coordinates.filter(remove_floor_filter)

func remove_floor_filter(coordinate: Vector2i):
	return !walker_paths.has(coordinate)

func post_processing() -> void:
	remove_islands()
	set_minimum_floor_path()
	fill_wall_coordinates()

func remove_islands() -> void:
	var buffer: Array[Vector2i]
	for coords in filling_coordinates:
		if walker_paths.has(coords + Vector2i.DOWN):
			if walker_paths.has(coords + Vector2i.UP):
				buffer.append(coords)
	walker_paths.append_array(buffer)
	for coords in buffer:
		if filling_coordinates.has(coords):
			filling_coordinates.erase(coords)

func fill_wall_coordinates() -> void:
	var buffer: Array[Vector2i]
	var single_wall_buffer: Array[Vector2i]
	
	for coords in filling_coordinates:
		if walker_paths.has(coords + Vector2i.DOWN):
			buffer.append(coords)
	for coords in buffer:
		if !has_neighbours(buffer, coords):
			single_wall_buffer.append(coords)
	
	connected_wall_coordinates.append_array(buffer)
	single_wall_coordinates.append_array(single_wall_buffer)
	
	for coords in buffer:
		if filling_coordinates.has(coords):
			filling_coordinates.erase(coords)
	for coords in single_wall_buffer:
		if filling_coordinates.has(coords):
			filling_coordinates.erase(coords)

func set_minimum_floor_path() -> void:
	## FIXME 
	## Maybe do a deep copy of the walker paths beforehand so we can ensure 
	## that the array doesn't expand in size during the operations
	var floor_buffer: Array[Vector2i]
	for floor in walker_paths:
		var tile_above: Vector2i = floor + Vector2i.UP
		## Check if tile above floor is wall / filling
		if filling_coordinates.has(tile_above) or connected_wall_coordinates.has(tile_above) or single_wall_coordinates.has(tile_above):
			var tile_below: Vector2i = floor + Vector2i.DOWN
			if filling_coordinates.has(tile_below):
				filling_coordinates.erase(tile_below)
				floor_buffer.append(tile_below)
				var tile_below_below = tile_below + Vector2i.DOWN
				if connected_wall_coordinates.has(tile_below_below):
					floor_buffer.append(tile_below_below)
					connected_wall_coordinates.erase(tile_below_below)
				if single_wall_coordinates.has(tile_below_below):
					floor_buffer.append(tile_below_below)
					single_wall_coordinates.erase(tile_below_below)
			if single_wall_coordinates.has(tile_below):
				single_wall_coordinates.erase(tile_below)
				floor_buffer.append(tile_below)
			if connected_wall_coordinates.has(tile_below):
				connected_wall_coordinates.erase(tile_below)
				floor_buffer.append(tile_below)
	walker_paths.append_array(floor_buffer)

func has_neighbours(buffer: Array[Vector2i], coords: Vector2i):
	if buffer.has(coords + Vector2i.LEFT) || buffer.has(coords + Vector2i.RIGHT):
		return true
	return false
#endregion

#region Setting Tiles

func add_floor_to_world() -> void:
	for coords in walker_paths:
		world.set_cell(0, coords, 1, Vector2i(3,3))

func add_filling_to_world() -> void:
	world.set_cells_terrain_connect(0, filling_coordinates, 0, 0)

func add_connected_walls_to_world() -> void:
	world.set_cells_terrain_connect(0, connected_wall_coordinates, 0, 1)

func add_single_walls_to_world() -> void:
	for coords in single_wall_coordinates:
		world.set_cell(0, coords, 1, Vector2i(0,4))

func set_tiles() -> void:
	add_floor_to_world()
	add_filling_to_world()
	add_connected_walls_to_world()
	add_single_walls_to_world()

#endregion
