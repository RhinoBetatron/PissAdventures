class_name LevelGenerator extends Node

@export var walkers_amount: int = 1
@export var tile_map: TileMap

var walkers: Array[RhinoWalker]

var world_coordinates: Array[Vector2i]

func _ready() -> void:
	for walker in walkers_amount:
		walkers.append(RhinoWalker.new())
	spawn_walkers()
	generate_world()
	
func spawn_walkers() -> void:
	for walker in walkers:
		world_coordinates.append_array(walker.walk())

func generate_world() -> void:
	for coord in world_coordinates:
		pass

	
