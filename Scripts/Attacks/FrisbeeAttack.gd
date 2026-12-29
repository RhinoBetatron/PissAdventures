class_name FrisbeeAttack extends ProjectileAttack

## Flies out, then comes back to whoever threw it, hitting enemies on the
## way out and again on the way back. A wall sends it back early.

## seconds before it turns back on its own
@export var out_time: float = 0.45
## gives up and vanishes after this long
@export var max_time: float = 3.0
@export var spin_speed: float = 18.0

const CATCH_DISTANCE: float = 8.0

## set by the Weapon that threw it
var thrower: Node2D
var time: float = 0.0
var is_returning: bool = false

func _physics_process(delta: float) -> void:
	time += delta
	sprite.rotation += spin_speed * delta
	if time > max_time:
		queue_free()
		return
	if !is_returning:
		if time >= out_time:
			turn_back()
		super(delta)
		return
	if !is_instance_valid(thrower):
		queue_free()
		return
	var to_thrower: Vector2 = thrower.global_position - global_position
	if to_thrower.length() < CATCH_DISTANCE:
		queue_free()
		return
	# flies straight home, over walls if it has to
	directional_speed = to_thrower.normalized() * speed
	var from: Vector2 = global_position
	move_projectile(delta)
	check_hurtboxes(from, global_position)

func turn_back() -> void:
	is_returning = true
	# everything can be hit again on the way back
	hit_hurtboxes.clear()

func check_wall(motion: Vector2) -> bool:
	if motion == Vector2.ZERO: return false
	var query := PhysicsRayQueryParameters2D.create(
		global_position, global_position + motion + motion.normalized() * hit_radius, CollisionLayers.TERRAIN)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return false
	global_position = hit.position - motion.normalized() * hit_radius
	turn_back()
	return true

## never stops at an enemy
func inflict(hurtbox: HitboxComponent) -> void:
	if hit_hurtboxes.has(hurtbox) or !hurtbox.can_take_damage(): return
	hit_hurtboxes.append(hurtbox)
	hurtbox.take_damage(self)

## it spins instead
func calculate_sprite_direction() -> void:
	pass
