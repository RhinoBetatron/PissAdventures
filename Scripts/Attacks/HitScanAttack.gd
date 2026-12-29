class_name HitScanAttack extends RangedAttack

## kept for scene compatibility, collision is queried directly from the physics space
@export var ray: RayCast2D
@export var line: Line2D
@export var ray_length: float = 1000.0
@export var ricochet_search_distance: float = 200.0
## the first segment starts this far behind the muzzle, so an enemy pressed
## up against the shooter (between them and the muzzle) still gets hit
const MUZZLE_BACKTRACK: float = 8.0

var bullet_direction: Vector2

var shot_position: Vector2 = Vector2.ZERO
## hurtboxes already hit, excluded from later segments of the shot
var excluded: Array[RID] = []
var hit_enemies: Array = []

func _ready() -> void:
	super()
	shot_position = global_position
	bullet_direction = Vector2.RIGHT.rotated(global_rotation)
	global_rotation = 0.0
	if ray != null:
		ray.enabled = false
	fire()

func fire() -> void:
	# space queries are only reliable during the physics step
	await get_tree().physics_frame
	if !is_inside_tree(): return
	var pierces_left: int = pierce_count
	var ricochets_left: int = ricochet_count
	for segment in pierce_count + ricochet_count + 1:
		if segment > 0:
			await get_tree().physics_frame
			if !is_inside_tree(): return
			# every follow-up segment hits harder and always crits
			damage = int(damage * 1.1)
			crit_chance = 1.0
		var from: Vector2 = shot_position
		if segment == 0:
			from -= bullet_direction * MUZZLE_BACKTRACK
		# the first segment also counts a hurtbox it starts inside; later ones
		# start on the thing they just hit and must not hit it again
		var hit: Dictionary = cast(from, shot_position + bullet_direction * ray_length, segment == 0)
		if hit.is_empty():
			line.add_point(to_local(shot_position + bullet_direction * ray_length))
			return
		shot_position = hit.position
		line.add_point(to_local(shot_position))
		var hurtbox := hit.collider as HitboxComponent
		if hurtbox != null:
			hurtbox.take_damage(self)
			excluded.append(hurtbox.get_rid())
			hit_enemies.append(hurtbox.get_parent())
			if pierces_left > 0:
				pierces_left -= 1
			elif ricochets_left > 0:
				ricochets_left -= 1
				retarget_from_enemy()
			else:
				return
		else:
			if ricochets_left <= 0: return
			ricochets_left -= 1
			bullet_direction = bullet_direction.bounce(hit.normal)
			shot_position += hit.normal * 0.5
			retarget_homing()

func get_knockback_direction(_target_position: Vector2) -> Vector2:
	return bullet_direction

func cast(from: Vector2, to: Vector2, hit_from_inside: bool = false) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(
		from, to, CollisionLayers.TERRAIN | CollisionLayers.ENEMY_HURTBOX, excluded)
	query.collide_with_areas = true
	query.hit_from_inside = hit_from_inside
	return get_world_2d().direct_space_state.intersect_ray(query)

func retarget_from_enemy() -> void:
	var next: Enemy = EnemyStore.get_nearest_enemy(shot_position, hit_enemies)
	if next != null and shot_position.distance_to(next.global_position) < ricochet_search_distance:
		bullet_direction = (next.global_position - shot_position).normalized()

func retarget_homing() -> void:
	if !is_homing: return
	var next: Enemy = EnemyStore.get_nearest_enemy(shot_position, hit_enemies)
	if next != null and shot_position.distance_to(next.global_position) < homing_distance:
		bullet_direction = (next.global_position - shot_position).normalized()
