class_name BlobBot extends Enemy

## Slow armoured robot. Shots that hit its face deal reduced damage and it
## turns slowly, so flanking it (or a teammate distracting it) is the answer.

@export var front_damage_multiplier: float = 0.5
## how wide the armoured front is: hits within acos(front_arc) of head-on
@export var front_arc: float = 0.3
## radians per second it can turn to face its target
@export var turn_speed: float = 2.0
@export var idle_frames: int = 4
@export var aggro_frame: int = 4
@export var animation_fps: float = 8.0

## the art fills the left half of each 32px frame, so the sprite is nudged
## this far right to centre it; flipping mirrors the frame, so the nudge
## has to mirror too or the body jumps off its shadow and hitbox
const ART_OFFSET_X: float = 8.0

var facing: Vector2 = Vector2.LEFT
var animation_time: float = 0.0
var state_machine: StateMachine

func _ready() -> void:
	super()
	state_machine = $StateMachine

func _process(delta: float) -> void:
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	if target != null:
		var desired: float = global_position.direction_to(target.global_position).angle()
		facing = Vector2.RIGHT.rotated(rotate_toward(facing.angle(), desired, turn_speed * delta))
	# the art faces left
	sprite.flip_h = facing.x > 0.0
	sprite.offset.x = -ART_OFFSET_X if sprite.flip_h else ART_OFFSET_X
	animation_time += delta
	if state_machine.current_state is FollowState:
		sprite.frame = aggro_frame
	else:
		sprite.frame = int(animation_time * animation_fps) % idle_frames

func _physics_process(delta: float) -> void:
	move_with_knockback(delta)

func modify_incoming_damage(amount: float, attack: Attack) -> float:
	if attack.is_splash or !attack.is_inside_tree():
		return amount
	var incoming: Vector2 = attack.get_knockback_direction(global_position)
	if incoming.dot(facing) < -front_arc:
		return amount * front_damage_multiplier
	return amount
