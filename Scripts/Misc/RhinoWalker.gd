class_name RhinoWalker extends Node

var directions: Array[Vector2i] = [Vector2i.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

var distance: int = 100
var start_position: Vector2i

func walk() -> Array[Vector2i]:
	var walker_steps: Array[Vector2i]
	var position: Vector2i
	for tile in distance:
		if tile == 0:
			position = start_position
		var random_direction: Vector2i = directions[randi() % directions.size()]
		position += random_direction
		walker_steps.append(position)
	return walker_steps

func set_start_position(_start_position: Vector2i) -> void:
	start_position = _start_position

func set_distance(_distance: int) -> void:
	distance = _distance
