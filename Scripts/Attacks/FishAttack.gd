class_name FishAttack extends RangedAttack

@export var flying_duration: float
@export var animation_player: AnimationPlayer
@export var aoe_scene: PackedScene
@export var fish_sprite: Sprite2D

var is_static: bool = false:
	set(value):
		if is_static == value: return
		is_static = value
		if is_static:
			spawn_aoe()
var child_damage_coefficient: float = 5.0

var elapsed: float = 0.0

func _ready() -> void:
	super()
	fish_sprite.flip_h = bool(randi()%2)
	await get_tree().create_timer(flying_duration).timeout
	is_static = true

func _physics_process(delta: float) -> void:
	fish_sprite.global_rotation = 0.0
	elapsed += delta
	elapsed = clampf(elapsed, 0.0, flying_duration)
	
	var offset: float = sin((elapsed / flying_duration) * PI)
	
	offset *= 15.0
	
	fish_sprite.offset.y = -offset
	
	check_wall_collision()
	if !is_static:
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


func spawn_aoe() -> void:
	animation_player.play("flap")
	var aoe = aoe_scene.instantiate() as FishAttackAoe
	aoe.set_damage((float) (damage / child_damage_coefficient))
	aoe.set_crit_chance(crit_chance)
	aoe.set_crit_modifier(crit_modifier)
	
	aoe.ended.connect(queue_free)
	
	add_child(aoe)
	
	aoe.global_position = global_position
	aoe.global_rotation = 0.0
	aoe.global_scale = Vector2.ONE
	
