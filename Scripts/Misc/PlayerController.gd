class_name PlayerController extends Node

func get_direction() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")

## move_and_slide() already applies delta, so velocity is in pixels per second
func get_velocity(_delta: float, movement_speed: float) -> Vector2:
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return direction * movement_speed
