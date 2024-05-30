class_name FishAttack extends RangedAttack

@export var flying_duration: float
@export var animation_player: AnimationPlayer
@export var aoe_scene: PackedScene

var last_position: Vector2
var is_static: bool = false
var aoe_spawned: bool = false
var child_damage_coefficient: float = 5.0

func _physics_process(delta: float) -> void:
	lock_position()
	check_wall_collision()
	if !is_static:
		flip_sprite()
		move_projectile(delta)


func check_wall_collision() -> void:
	var colliding_bodies = area.get_overlapping_bodies()
	for body in colliding_bodies:
		if body is TileMap:
			is_static = true

func flip_sprite() -> void:
	sprite_direction = get_sprite_direction(last_position - global_position)
	apply_sprite_direction(sprite_direction)
	last_position = global_position

func lock_position() -> void:
	await get_tree().create_timer(flying_duration).timeout
	is_static = true
	animation_player.play("flap")
	if !aoe_spawned:
		spawn_aoe()
	aoe_spawned = true

func spawn_aoe() -> void:
	var aoe = aoe_scene.instantiate() as FishAttackAoe
	aoe.set_damage((float) (damage / child_damage_coefficient))
	aoe.set_crit_chance(crit_chance)
	aoe.set_crit_modifier(crit_modifier)
	aoe.lifetime = lifetime - flying_duration
	aoe.global_position = global_position
	aoe.position = position
	get_parent().add_child(aoe)
