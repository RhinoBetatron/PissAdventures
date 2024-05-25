class_name HomingBeeAttack extends RangedAttack

@export var homing_force: float = 100.0

var last_position: Vector2
var velocity: Vector2 = Vector2.ZERO
var acceleration: Vector2 = Vector2.ZERO
var target: Area2D = null
var target_queue: Array[Area2D]

func _ready() -> void:
	velocity = transform.x * speed
	last_position = global_position

func _physics_process(delta: float) -> void:
	super(delta)
	inflict(self)
	if target == null:
		move_projectile(delta)
	else:
		home_on_target(delta)
	sprite_direction = get_sprite_direction(last_position - global_position)
	apply_sprite_direction(sprite_direction)
	last_position = global_position

func _on_homing_area_area_entered(area: Area2D) -> void:
	if area is HitboxComponent:
		if area.get_parent() is Enemy:
			var enemy: Enemy = area.get_parent() as Enemy
			if !enemy.die_no_args.is_connected(get_new_target):
				enemy.die_no_args.connect(get_new_target)
			target_queue.append(area)
			if target == null:
				target = target_queue.pop_front()
	
func home_on_target(delta: float) -> void:
	var desired = (target.global_position - position).normalized() * speed
	var home = (desired - velocity).normalized() * homing_force
	acceleration += home
	velocity += acceleration * delta
	velocity = velocity.clamp(velocity, Vector2(speed, speed))
	rotation = velocity.angle()
	position += velocity * delta

func get_new_target() -> void:
	if target_queue.size() >= 1:
		var new_target = target_queue.pop_front()
		if is_instance_valid(new_target):
			target = new_target
