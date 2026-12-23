class_name ProjectileAttack extends RangedAttack

@export var speed: int
@export var is_sticky: bool = false
## radius of the swept circle used to detect hurtboxes
@export var hit_radius: float = 2.0
## how far a ricochet off an enemy looks for the next target
@export var ricochet_search_distance: float = 120.0

## kept for scene compatibility, collision is queried directly from the physics space
@export var ray: RayCast2D

var directional_speed: Vector2
var target: Enemy = null
var is_stuck: bool = false

var projectile_count: int = 1
## number of fragments to split into when breaking on a wall (Duct Tape)
var wall_split_count: int = 0
var is_fragment: bool = false
const FRAGMENT_SPREAD: float = 0.6

## hurtboxes this projectile already damaged, so it never hits the same one twice
var hit_hurtboxes: Array[HitboxComponent] = []
var hit_shape: CapsuleShape2D = CapsuleShape2D.new()

signal wall_hit

func _ready() -> void:
	directional_speed = Vector2.RIGHT.rotated(global_rotation) * speed
	if ray != null:
		ray.enabled = false
	super()

func _physics_process(delta: float) -> void:
	if is_stuck: return
	calculate_sprite_direction()
	if is_homing and is_player_attack:
		if target == null:
			set_homing_enemy()
		if target != null:
			home(delta)
	var from: Vector2 = global_position
	if check_wall(directional_speed * delta):
		return
	move_projectile(delta)
	check_hurtboxes(from, global_position)

## returns true if the projectile stopped or was freed
func check_wall(motion: Vector2) -> bool:
	if motion == Vector2.ZERO: return false
	var query := PhysicsRayQueryParameters2D.create(
		global_position, global_position + motion + motion.normalized() * hit_radius, CollisionLayers.TERRAIN)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return false
	if ricochet_count > 0:
		ricochet_count -= 1
		global_position = hit.position + hit.normal * hit_radius
		set_direction(directional_speed.bounce(hit.normal))
		return true
	if is_sticky:
		global_position = hit.position - motion.normalized() * hit_radius
		stick()
		return true
	if wall_split_count > 0 and !is_fragment:
		spawn_fragments(hit.position, hit.normal)
	queue_free()
	return true

## fans out smaller copies of this projectile away from the wall
func spawn_fragments(at: Vector2, normal: Vector2) -> void:
	var scene: PackedScene = load(scene_file_path)
	var bounce_angle: float = directional_speed.bounce(normal).angle()
	for i in wall_split_count:
		var fragment := scene.instantiate() as ProjectileAttack
		fragment.is_fragment = true
		fragment.damage = maxi(damage / 2, 1)
		fragment.damage_coefficient = damage_coefficient
		fragment.crit_chance = crit_chance
		fragment.crit_modifier = crit_modifier
		fragment.crit_explosion_ratio = crit_explosion_ratio
		fragment.price_tag_bonus = price_tag_bonus
		fragment.is_player_attack = is_player_attack
		fragment.scale = scale * 0.7
		var offset: float = 0.0 if wall_split_count == 1 else lerpf(-FRAGMENT_SPREAD, FRAGMENT_SPREAD, float(i) / (wall_split_count - 1))
		fragment.rotation = bounce_angle + offset
		fragment.global_position = at + normal * hit_radius * 2.0
		add_sibling(fragment)

## sweeps a circle from the previous to the current position so fast
## projectiles can't tunnel through small hurtboxes
func check_hurtboxes(from: Vector2, to: Vector2) -> void:
	var motion: Vector2 = to - from
	hit_shape.radius = hit_radius
	hit_shape.height = motion.length() + hit_radius * 2.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = hit_shape
	query.transform = Transform2D(motion.angle() + PI / 2.0, (from + to) / 2.0)
	query.collision_mask = CollisionLayers.hurtbox_mask_for(is_player_attack)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var results: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 16)
	# hit the closest hurtboxes first
	results.sort_custom(func(a, b): return from.distance_squared_to(a.collider.global_position) < from.distance_squared_to(b.collider.global_position))
	for result in results:
		if is_stuck or is_queued_for_deletion(): return
		var hurtbox := result.collider as HitboxComponent
		if hurtbox != null:
			inflict(hurtbox)

func inflict(hurtbox: HitboxComponent) -> void:
	if hit_hurtboxes.has(hurtbox) or !hurtbox.can_take_damage(): return
	hit_hurtboxes.append(hurtbox)
	hurtbox.take_damage(self)
	if pierce_count > 0:
		pierce_count -= 1
	elif ricochet_count > 0:
		ricochet_count -= 1
		ricochet_from(hurtbox)
	elif is_sticky:
		stick()
	else:
		queue_free()

func ricochet_from(hurtbox: HitboxComponent) -> void:
	var exclude: Array = hit_hurtboxes.map(func(h): return h.get_parent() if is_instance_valid(h) else null)
	var next: Enemy = EnemyStore.get_nearest_enemy(global_position, exclude)
	if next != null and global_position.distance_to(next.global_position) < ricochet_search_distance:
		set_direction(next.global_position - global_position)
	else:
		set_direction(directional_speed.bounce((global_position - hurtbox.global_position).normalized()))

func stick() -> void:
	is_stuck = true
	directional_speed = Vector2.ZERO
	wall_hit.emit()

func set_direction(direction: Vector2) -> void:
	directional_speed = direction.normalized() * speed
	global_rotation = directional_speed.angle()

func set_homing_enemy() -> void:
	if EnemyStore.get_nearest_enemy_distance(global_position) >= homing_distance:
		return
	target = EnemyStore.get_nearest_enemy(global_position)
	if target != null and !target.die_no_args.is_connected(set_enemy_null):
		target.die_no_args.connect(set_enemy_null)

func set_enemy_null() -> void:
	target = null

## turns towards the target while keeping a constant speed; turning gets sharper
## up close so the turning circle always fits and it can't orbit the target.
## when the target dies the projectile just keeps flying in its current heading
func home(delta: float) -> void:
	if !is_instance_valid(target):
		target = null
		return
	var to_target: Vector2 = target.global_position - global_position
	var desired_angle: float = to_target.angle()
	var turn_rate: float = maxf(homing_force / maxf(speed, 1.0), 2.0 * speed / maxf(to_target.length(), 1.0))
	var angle: float = rotate_toward(directional_speed.angle(), desired_angle, turn_rate * delta)
	set_direction(Vector2.RIGHT.rotated(angle))

func calculate_sprite_direction() -> void:
	sprite_direction = get_sprite_direction(last_position - global_position)
	apply_sprite_direction(sprite_direction)
	last_position = global_position

func get_knockback_direction(target_position: Vector2) -> Vector2:
	if directional_speed != Vector2.ZERO:
		return directional_speed.normalized()
	return super(target_position)

func move_projectile(delta: float) -> void:
	global_position += directional_speed * delta
