class_name Player extends CharacterBody2D

@export var stats: PlayerStats
@export var controller: PlayerController
@export var sprite: Sprite2D
@export var hitbox: HitboxComponent
@export var spawn_positions: SpawnPositions
@export var weapon: Weapon
@export var weapon_slot: Node2D

var is_attacking: bool = false
var is_on_cooldown: bool = false
var alive: bool = true
var active: bool = true

var is_moving: bool = false
var right: bool
var left: bool
var up: bool
var down: bool

signal on_death

func _ready() -> void:
	Global.player = self
	spawn_positions.is_ready.connect(move_player_to_spawnable_position)

func _physics_process(delta: float) -> void:
	if active:
		handle_movement(delta)
		point_weapon()
		move_and_slide()

func _process(_delta: float) -> void:
	animate()
	if	(is_attacking and !is_on_cooldown):
		attack()

func handle_movement(delta: float) -> void:
	velocity = controller.get_velocity(delta, stats.move_speed)

func _input(event: InputEvent) -> void:
	if alive:
		check_attack_input(event)
		flip_sprite(event)
		check_for_movement(event)

func flip_sprite(event: InputEvent) -> void:
	if event.is_action_pressed(&"move_left"):
		sprite.flip_h = true
	if event.is_action_pressed(&"move_right"):
		sprite.flip_h = false

func check_for_movement(event: InputEvent) -> void:
	if event.is_action_pressed(&"move_left"):
		left = true
	if event.is_action_pressed(&"move_right"):
		right = true
	if event.is_action_pressed(&"move_up"):
		up = true
	if event.is_action_pressed(&"move_down"):
		down = true
	if event.is_action_released(&"move_left"):
		left = false
	if event.is_action_released(&"move_right"):
		right = false
	if event.is_action_released(&"move_up"):
		up = false
	if event.is_action_released(&"move_down"):
		down = false
	is_moving = left || right || up || down

func animate() -> void:
	if active:
		if alive:
			if is_moving:
				$BodyAnimator.play(&"walk")
			else:
				$BodyAnimator.play(&"idle")
		else:
			if $BodyAnimator.current_animation != &"die":
				$BodyAnimator.play(&"die")

func check_attack_input(event: InputEvent) -> void:
	if	event.is_action_pressed(&"attack"):
		is_attacking = true
	if	event.is_action_released(&"attack"):
		is_attacking = false
		
func move_player_to_spawnable_position() -> void:
	global_position = spawn_positions.get_random_spawn_position_centered()

func attack() -> void:
	await weapon.spawn_attack(stats)
	
func point_weapon() -> void:
	if active:
		var angle = (get_global_mouse_position() - weapon_slot.global_position).angle()
		weapon_slot.rotation = angle

func set_weapon(_weapon: Weapon) -> void:
	if weapon != null:
		weapon.queue_free()
	weapon = _weapon
	weapon.cooldown.connect(set_cooldown)

func set_cooldown(value: bool) -> void:
	is_on_cooldown = value

func _on_weapon_manager_is_picking_up(value: bool) -> void:
	is_on_cooldown = value

func emit_death_signal() -> void:
	on_death.emit()
	active = false

func die() -> void:
	if alive:
		alive = false
