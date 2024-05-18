class_name Player extends CharacterBody2D

@export var stats: PlayerStats
@export var controller: PlayerController
@export var sprite: Sprite2D
@export var hitbox: HitboxComponent

var alive: bool = true

func _ready() -> void:
	Global.player = self
	$BodyAnimator.play("walk")

func _physics_process(delta: float) -> void:
	handle_movement(delta)s
	move_and_slide()	

func handle_movement(delta: float) -> void:
	velocity = controller.get_velocity(delta, stats.move_speed)

func _input(event: InputEvent) -> void:
	flip_sprite(event)

func flip_sprite(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		sprite.flip_h = true
	if event.is_action_pressed("move_right"):
		sprite.flip_h = false

func die() -> void:
	if alive:
		alive = false
