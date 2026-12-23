class_name PlayerController extends Node

## Input source for one player.
## device -1 = keyboard and mouse, 0+ = that gamepad
## (left stick moves, right stick aims, right trigger fires, A dashes)

const KEYBOARD_AND_MOUSE: int = -1

@export var device: int = KEYBOARD_AND_MOUSE
@export var stick_deadzone: float = 0.25

var last_aim_direction: Vector2 = Vector2.RIGHT

func uses_mouse() -> bool:
	return device == KEYBOARD_AND_MOUSE

func get_direction() -> Vector2:
	if uses_mouse():
		return Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return read_stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)

## move_and_slide() already applies delta, so velocity is in pixels per second
func get_velocity(_delta: float, movement_speed: float) -> Vector2:
	return get_direction() * movement_speed

## direction from `from` towards where this player is aiming
func get_aim_direction(from: Vector2, mouse_position: Vector2) -> Vector2:
	if uses_mouse():
		var to_mouse: Vector2 = mouse_position - from
		if to_mouse != Vector2.ZERO:
			last_aim_direction = to_mouse.normalized()
	else:
		var stick: Vector2 = read_stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		if stick != Vector2.ZERO:
			last_aim_direction = stick.normalized()
		elif get_direction() != Vector2.ZERO:
			# no right stick input: aim where we're walking
			last_aim_direction = get_direction().normalized()
	return last_aim_direction

func is_attack_held() -> bool:
	if uses_mouse():
		return Input.is_action_pressed("attack")
	return Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER)

## true if this event belongs to this player and is a dash press
func is_dash_event(event: InputEvent) -> bool:
	if uses_mouse():
		return !(event is InputEventJoypadButton or event is InputEventJoypadMotion) and event.is_action_pressed("dash")
	return event is InputEventJoypadButton and event.device == device and event.pressed \
		and (event.button_index == JOY_BUTTON_A or event.button_index == JOY_BUTTON_LEFT_SHOULDER)

func read_stick(x_axis: JoyAxis, y_axis: JoyAxis) -> Vector2:
	var stick := Vector2(Input.get_joy_axis(device, x_axis), Input.get_joy_axis(device, y_axis))
	if stick.length() < stick_deadzone:
		return Vector2.ZERO
	return stick.limit_length(1.0)
