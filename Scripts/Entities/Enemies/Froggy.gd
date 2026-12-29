class_name Froggy extends Enemy

## Hops at the nearest player in arcs. Can't be hit while airborne, and only
## deals contact damage on the ground, so the trick is to shoot it as it lands.

enum Phase {
	REST,
	WIND_UP,
	AIRBORNE,
}

@export var hop_distance: float = 40.0
@export var hop_duration: float = 0.45
@export var hop_height: float = 10.0
@export var wind_up_time: float = 0.35
@export var rest_time_range: Vector2 = Vector2(0.5, 1.0)
@export var aggro_distance: float = 140.0

var phase: Phase = Phase.REST
var phase_time: float = 0.0
var rest_time: float = 0.0
var hop_direction: Vector2 = Vector2.ZERO
var base_offset: Vector2
## squash and stretch are relative to this, so a scaled-up froggy stays big
var base_scale: Vector2
var hitbox: HitboxComponent
var contact_attack: AoeAttack

func _ready() -> void:
	super()
	base_offset = sprite.offset
	base_scale = sprite.scale
	# every froggy wears a random hat
	sprite.frame = randi() % sprite.hframes
	for child in get_children():
		if child is HitboxComponent:
			hitbox = child
		elif child is AoeAttack:
			contact_attack = child
	rest_time = randf_range(rest_time_range.x, rest_time_range.y)

func _physics_process(delta: float) -> void:
	phase_time += delta
	match phase:
		Phase.REST:
			velocity = Vector2.ZERO
			if phase_time >= rest_time:
				set_phase(Phase.WIND_UP)
		Phase.WIND_UP:
			velocity = Vector2.ZERO
			sprite.scale = base_scale * Vector2.ONE.lerp(Vector2(1.25, 0.75), minf(phase_time / wind_up_time, 1.0))
			if phase_time >= wind_up_time:
				start_hop()
		Phase.AIRBORNE:
			var progress: float = minf(phase_time / hop_duration, 1.0)
			velocity = hop_direction * hop_distance / hop_duration
			sprite.offset = base_offset - Vector2(0.0, sin(progress * PI) * hop_height)
			if progress >= 1.0:
				land()
	move_with_knockback(delta)

func set_phase(new_phase: Phase) -> void:
	phase = new_phase
	phase_time = 0.0

func start_hop() -> void:
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	if target != null and global_position.distance_to(target.global_position) < aggro_distance:
		hop_direction = global_position.direction_to(target.global_position)
	else:
		hop_direction = Vector2.RIGHT.rotated(randf() * TAU)
	sprite.flip_h = hop_direction.x > 0.0
	sprite.scale = base_scale * Vector2(0.85, 1.15)
	set_airborne(true)
	set_phase(Phase.AIRBORNE)

func land() -> void:
	Audio.play(&"froggy_land")
	sprite.offset = base_offset
	set_airborne(false)
	rest_time = randf_range(rest_time_range.x, rest_time_range.y)
	set_phase(Phase.REST)
	var squash: Tween = create_tween()
	sprite.scale = base_scale * Vector2(1.3, 0.7)
	squash.tween_property(sprite, "scale", base_scale, 0.15)

func set_airborne(value: bool) -> void:
	if hitbox != null:
		hitbox.is_intangible = value
	if contact_attack != null:
		contact_attack.area.monitoring = !value

func is_airborne() -> bool:
	return phase == Phase.AIRBORNE
