class_name RangedAttack extends Attack

@export var speed: int
@export var is_ricochet: bool = false
@export var is_homing: bool = false
@export var pierce_count: int = 0
@export var homing_force: float = 200.0
@export var homing_distance: float = 60.0

var velocity: Vector2 = Vector2.ZERO
var acceleration: Vector2 = Vector2.ZERO
var target: Enemy = null

var projectile_count: int = 1

func _ready() -> void:
	super()
	velocity = transform.x * speed
	area.area_entered.connect(inflict)
	if is_ricochet:
		pierce_count += 1

## Override this if your attack doesnt use regular bullet behaviour
func _physics_process(delta: float) -> void:
	super(delta)
	calculate_sprite_direction()
	if is_homing && target != null && is_player_attack:
		home(delta)
	else:
		set_homing_enemy()
		move_projectile(delta) 

func inflict(area: Area2D) -> void:
	if area is HitboxComponent:
		area.take_damage(self)
		if is_ricochet:
			var distance = EnemyStore.get_nearest_enemy_position(global_position) - global_position
			global_rotation = distance.angle()
		if pierce_count <= 0:
			queue_free()
		if pierce_count > 0:
			pierce_count -= 1
	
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
		position += velocity * delta
	
func calculate_sprite_direction() -> void:
	sprite_direction = get_sprite_direction(last_position - global_position)
	apply_sprite_direction(sprite_direction)
	last_position = global_position

func move_projectile(delta: float) -> void:
	global_position += Vector2.RIGHT.rotated(global_rotation) * speed * delta

func set_pierce(_pierce_count: int) -> void:
	pierce_count += _pierce_count

func set_ricochet(_is_ricochet: bool) -> void:
	is_ricochet = _is_ricochet
