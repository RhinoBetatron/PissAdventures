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

func _ready() -> void:
	Global.player = self
	spawn_positions.is_ready.connect(move_player_to_spawnable_position)
	$BodyAnimator.play("walk")

func _physics_process(delta: float) -> void:
	handle_movement(delta)
	point_weapon()
	move_and_slide()

func _process(delta: float) -> void:
	if	(is_attacking and !is_on_cooldown):
		attack()

func handle_movement(delta: float) -> void:
	velocity = controller.get_velocity(delta, stats.move_speed)

func _input(event: InputEvent) -> void:
	check_attack_input(event)
	flip_sprite(event)

func flip_sprite(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		sprite.flip_h = true
	if event.is_action_pressed("move_right"):
		sprite.flip_h = false

func check_attack_input(event: InputEvent) -> void:
	if	event.is_action_pressed("piss"):
		is_attacking = true
	if	event.is_action_released("piss"):
		is_attacking = false

func die() -> void:
	if alive:
		alive = false
		
func move_player_to_spawnable_position() -> void:
	global_position = spawn_positions.get_random_spawn_position_centered()

func attack() -> void:
	await weapon.spawn_attack(stats)
	
func point_weapon() -> void:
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
