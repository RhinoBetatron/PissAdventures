class_name HitScanAttack extends RangedAttack

@export var ray: RayCast2D
@export var line: Line2D
@export var ray_length: float = 1000.0

var bullet_direction: Vector2

var shot_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	super()
	shot_position = global_position
	bullet_direction = Vector2.RIGHT.rotated(global_rotation)
	global_rotation = 0.0
	ray.enabled = true
	await cast_shot(0)
	ray.enabled = false

func cast_shot(index: int) -> void:
	if index > 0:
		await get_tree().create_timer(0.02).timeout
		damage *= 1.1
		crit_chance = 100.0
	ray.global_position = shot_position
	if index > 0 and EnemyStore.get_nearest_enemy(shot_position) != null:
		if is_homing and EnemyStore.get_nearest_enemy_distance(shot_position) < homing_distance:
			var direction: Vector2 = EnemyStore.get_nearest_enemy(shot_position).global_position - shot_position
			var angle: float = direction.angle()
			bullet_direction = Vector2.RIGHT.rotated(angle)
	ray.target_position = bullet_direction * ray_length
	ray.force_raycast_update()
	if ray.is_colliding():
		shot_position = ray.get_collision_point()
		line.add_point(to_local(shot_position))
		deal_damage(ray.get_collider() as Node2D)
		if index < ricochet_count:
			bullet_direction = bullet_direction.bounce(ray.get_collision_normal())
			cast_shot(index + 1)
			return
		if ray.get_collider() is Enemy and index < (ricochet_count + pierce_count):
			cast_shot(index + 1)
			return
	else:
		line.add_point(to_local(ray.to_global(ray.target_position)))
	

func deal_damage(target: Node2D) -> void:
	var collider: Node2D = ray.get_collider() as Node2D
	if target is Enemy:
		for node in target.get_children():
			if !(node is HitboxComponent): continue
			var hit_box: HitboxComponent = node as HitboxComponent
			hit_box.take_damage(self)
