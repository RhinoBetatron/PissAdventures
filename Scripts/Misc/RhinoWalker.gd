class_name RhinoWalker extends Node

var directions: Array[Vector2i] = [Vector2i.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

func walk(distance: int = 100, start_position: Vector2i = Vector2i.ZERO) -> Array[Vector2i]:
	var walker_steps: Array[Vector2i]
	var position: Vector2i
	for tile in distance:
		if tile == 0:
			position = start_position
		var random_direction: Vector2i = directions[randi() % directions.size()]
		position += random_direction
		walker_steps.append(position)
	return walker_steps
