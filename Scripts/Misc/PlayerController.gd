class_name PlayerController extends Node

func get_velocity(delta: float, movement_speed: float) -> Vector2:
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return delta * direction * movement_speed
