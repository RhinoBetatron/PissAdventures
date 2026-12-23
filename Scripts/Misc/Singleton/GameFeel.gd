extends Node

## Screen shake and hit-stop, usable from anywhere:
## GameFeel.shake(0.4) / GameFeel.hit_stop(0.05)

## max camera offset in world pixels at full trauma
@export var max_shake_offset: float = 3.0
## trauma lost per second
@export var shake_decay: float = 2.0

var trauma: float = 0.0
var is_hit_stopped: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	trauma = maxf(trauma - shake_decay * delta, 0.0)
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null: return
	# squared so small shakes stay subtle and big ones punch
	var strength: float = trauma * trauma
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * max_shake_offset * strength

func shake(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)

## briefly slows time to near zero, ignores calls while already stopped
func hit_stop(duration: float, time_scale: float = 0.05) -> void:
	if is_hit_stopped: return
	is_hit_stopped = true
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	is_hit_stopped = false

func reset() -> void:
	trauma = 0.0
	Engine.time_scale = 1.0
	is_hit_stopped = false
