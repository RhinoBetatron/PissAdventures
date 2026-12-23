class_name Player extends CharacterBody2D

@export var stats: PlayerStats
@export var controller: PlayerController
@export var sprite: Sprite2D
@export var hitbox: HitboxComponent
@export var spawn_positions: SpawnPositions
@export var weapon: Weapon
@export var weapon_slot: Node2D

@export_group("Dash")
@export var dash_speed: float = 160.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 1.0
@export var afterimage_interval: float = 0.03

var is_attacking: bool = false
var is_on_cooldown: bool = false
var alive: bool = true
var active: bool = true

var is_moving: bool = false
var weapon_manager: WeaponManager

var is_dashing: bool = false
var is_dash_ready: bool = true
var dash_direction: Vector2 = Vector2.ZERO

signal on_death
signal dashed

func _ready() -> void:
	PlayerRegistry.register(self)
	spawn_positions.is_ready.connect(move_player_to_spawnable_position)
	hitbox.damaged.connect(_on_damaged)

func _physics_process(delta: float) -> void:
	if active:
		if is_dashing:
			velocity = dash_direction * dash_speed
		else:
			handle_movement(delta)
		point_weapon()
		move_and_slide()

func _process(_delta: float) -> void:
	read_input()
	animate()
	if	(is_attacking and !is_on_cooldown):
		attack()

func handle_movement(delta: float) -> void:
	velocity = controller.get_velocity(delta, stats.move_speed)

## continuous input is polled from this player's controller so several
## players on different devices never read each other's input
func read_input() -> void:
	if !alive:
		is_attacking = false
		is_moving = false
		return
	is_attacking = controller.is_attack_held()
	var direction: Vector2 = controller.get_direction()
	is_moving = direction != Vector2.ZERO
	if direction.x < 0.0:
		sprite.flip_h = true
	elif direction.x > 0.0:
		sprite.flip_h = false

func _input(event: InputEvent) -> void:
	if alive and controller.is_dash_event(event):
		try_dash()

## world position this player is aiming at
func get_aim_position() -> Vector2:
	var origin: Vector2 = weapon_slot.global_position
	return origin + controller.get_aim_direction(origin, get_global_mouse_position()) * 100.0

func try_dash() -> void:
	if !is_dash_ready or is_dashing or !active or !alive: return
	var direction: Vector2 = controller.get_direction()
	if direction == Vector2.ZERO:
		direction = global_position.direction_to(get_aim_position())
	if direction == Vector2.ZERO:
		direction = Vector2.LEFT if sprite.flip_h else Vector2.RIGHT
	dash(direction)

func dash(direction: Vector2) -> void:
	is_dashing = true
	is_dash_ready = false
	dash_direction = direction.normalized()
	hitbox.is_intangible = true
	dashed.emit()
	spawn_afterimages()
	await get_tree().create_timer(dash_duration, false).timeout
	is_dashing = false
	hitbox.is_intangible = false
	await get_tree().create_timer(maxf(dash_cooldown - dash_duration, 0.0), false).timeout
	is_dash_ready = true

func spawn_afterimages() -> void:
	while is_dashing:
		var ghost := Sprite2D.new()
		ghost.texture = sprite.texture
		ghost.hframes = sprite.hframes
		ghost.vframes = sprite.vframes
		ghost.frame = sprite.frame
		ghost.flip_h = sprite.flip_h
		ghost.offset = sprite.offset
		ghost.modulate = Color(1.0, 1.0, 1.0, 0.5)
		ghost.z_index = z_index - 1
		get_parent().add_child(ghost)
		ghost.global_position = sprite.global_position
		var tween: Tween = ghost.create_tween()
		tween.tween_property(ghost, "modulate:a", 0.0, 0.2)
		tween.tween_callback(ghost.queue_free)
		await get_tree().create_timer(afterimage_interval, false).timeout

func _on_damaged(_amount: int, _is_critical: bool, _attack: Attack) -> void:
	GameFeel.shake(0.4)
	GameFeel.hit_stop(0.05)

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

func move_player_to_spawnable_position() -> void:
	global_position = spawn_positions.get_random_spawn_position_centered()

func attack() -> void:
	await weapon.spawn_attack(stats)
	
func point_weapon() -> void:
	if active:
		weapon_slot.rotation = (get_aim_position() - weapon_slot.global_position).angle()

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
