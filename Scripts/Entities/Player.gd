class_name Player extends CharacterBody2D

@export var stats: PlayerStats
@export var controller: PlayerController
@export var sprite: Sprite2D
@export var hitbox: HitboxComponent
@export var spawn_positions: SpawnPositions
@export var weapon: Weapon
@export var weapon_orbit: Node2D

var alive: bool = true

func _ready() -> void:
	Global.player = self
	spawn_positions.is_ready.connect(move_player_to_spawnable_position)
	$BodyAnimator.play("walk")

func _physics_process(delta: float) -> void:
	handle_movement(delta)
	orbit_weapon()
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
		
func move_player_to_spawnable_position() -> void:
	global_position = spawn_positions.get_random_spawn_position_centered()

func attack() -> void:
	weapon.spawn_attack(stats)
	
func orbit_weapon() -> void:
	var angle = (get_global_mouse_position() - weapon_orbit.global_position).angle()
	weapon_orbit.rotation = angle

func set_weapon(_weapon: Weapon) -> void:
	print('test')
	if weapon != null:
		weapon.queue_free()
	weapon = _weapon
