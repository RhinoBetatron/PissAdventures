class_name RangedAttack extends Attack

@export var speed: int
@export var is_sticky: bool = false
var directional_speed: Vector2

@export var is_ricochet: bool = false
@export var ricochet_count: int = 0

@export var pierce_count: int = 0

@export var is_homing: bool = false
@export var homing_force: float = 200.0
@export var homing_distance: float = 60.0
@export var ray: RayCast2D

var velocity: Vector2 = Vector2.ZERO
var acceleration: Vector2 = Vector2.ZERO
var target: Enemy = null

var projectile_count: int = 1

signal wall_hit

func _ready() -> void:
	velocity = transform.x * speed
	directional_speed = Vector2.RIGHT.rotated(global_rotation) * speed
	if is_ricochet:
		pierce_count += 1
	super()

func _physics_process(delta: float) -> void:
	check_for_collision(delta)
	calculate_sprite_direction()
	if is_homing && target != null && is_player_attack:
		home(delta)
	else:
		set_homing_enemy()
		move_projectile(delta) 

func check_for_collision(delta: float) -> void:
	if ray != null:
		ray.target_position = Vector2.RIGHT * speed * delta * 2
		if ray.is_colliding():
			if ray.get_collider() is TileMap:
				if is_sticky:
					wall_hit.emit()
				elif ricochet_count > 0:
					directional_speed = directional_speed.bounce(ray.get_collision_normal())
					global_rotation = directional_speed.angle() 
					ricochet_count -= 1
				else:
					queue_free()
			if ray.get_collider() is Area2D:
				if ricochet_count > 0:
					directional_speed = directional_speed.bounce(ray.get_collision_normal())
					global_rotation = directional_speed.angle()
					ricochet_count -= 1
				inflict(ray.get_collider())

func inflict(area: Area2D) -> void:
	if area is HitboxComponent:
		area.take_damage(self)
		if pierce_count > 0:
			pierce_count -= 1
		else:
			queue_free()

func set_homing_enemy() -> void:
	var distance = EnemyStore.get_nearest_enemy_distance(global_position)
	if distance < homing_distance && target == null:
		target = EnemyStore.get_nearest_enemy(global_position) as Enemy
		if is_instance_valid(target) && target != null:
			if !target.die_no_args.is_connected(set_enemy_null):
				target.die_no_args.connect(set_enemy_null)
		else:
			target = null
	else:
		target = null

func set_enemy_null() -> void:
	target = null

func home(delta: float) -> void:
	if target != null:
		var desired = (target.global_position - global_position).normalized() * speed
		var home = (desired - velocity).normalized() * homing_force
		acceleration += home
		velocity += acceleration * delta
		velocity = velocity.clamp(velocity, Vector2(speed, speed))
		rotation = velocity.angle()
		global_position += velocity * delta
	
func calculate_sprite_direction() -> void:
	sprite_direction = get_sprite_direction(last_position - global_position)
	apply_sprite_direction(sprite_direction)
	last_position = global_position

func move_projectile(delta: float) -> void:
	global_position += directional_speed * delta

func update_pierce_count(_pierce_count: int) -> void:
	pierce_count += _pierce_count

func set_is_ricochet() -> void:
	is_ricochet = true

func update_ricochet_count(modifier: float):
	if modifier == 0:
		return
	elif is_ricochet:
		ricochet_count += roundi(modifier)
	else:
		is_ricochet = true
		
func update_homing(modifier: float):
	if modifier == 0:
		return
	elif is_homing:
		homing_distance += modifier
	else:
		is_homing = true
