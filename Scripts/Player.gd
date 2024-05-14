class_name Player extends CharacterBody2D

@export var movement_speed: float
@export var sprite: Sprite2D
@export var base_damage: int
@export var base_health: int
@export var base_attack_duration: float

var direction: Vector2

func _ready() -> void:
	Global.player = self
	$BodyAnimator.play("walk")

func _physics_process(delta: float) -> void:
	direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = delta * direction * movement_speed
	move_and_slide()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		sprite.flip_h = true
	if event.is_action_pressed("move_right"):
		sprite.flip_h = false
