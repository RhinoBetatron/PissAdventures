class_name RunawayCart extends Enemy

## Lines up on you, rattles, then charges in a straight line until it hits a
## wall, where it's stunned for a moment. It hits hard while charging, so dash
## out of the way; the stun after a crash is the time to shoot it.

enum Phase {
	REST,
	WIND_UP,
	CHARGE,
	STUNNED,
}

@export var charge_speed: float = 140.0
## stops charging after this long even without hitting a wall
@export var max_charge_time: float = 1.6
@export var wind_up_time: float = 0.7
@export var stun_time: float = 1.2
@export var rest_time_range: Vector2 = Vector2(0.6, 1.2)
## creeping speed between charges
@export var roll_speed: float = 14.0
## contact damage while charging, instead of the usual
@export var charge_damage: int = 14
@export var wheel_fps: float = 10.0

const AIM_LINE_LENGTH: float = 64.0

var phase: Phase = Phase.REST
var phase_time: float = 0.0
var rest_time: float = 0.0
var charge_direction: Vector2 = Vector2.RIGHT
var contact_attack: AoeAttack
var base_damage: int
var base_offset: Vector2
var animation_time: float = 0.0

func _ready() -> void:
	super()
	base_offset = sprite.offset
	for child in get_children():
		if child is AoeAttack:
			contact_attack = child
	base_damage = contact_attack.damage
	rest_time = randf_range(rest_time_range.x, rest_time_range.y)

func _physics_process(delta: float) -> void:
	phase_time += delta
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	match phase:
		Phase.REST:
			if target != null:
				charge_direction = global_position.direction_to(target.global_position)
			velocity = charge_direction * roll_speed
			if phase_time >= rest_time and target != null:
				set_phase(Phase.WIND_UP)
				Audio.play(&"charge", 0.1, -6.0)
		Phase.WIND_UP:
			velocity = Vector2.ZERO
			if target != null:
				charge_direction = global_position.direction_to(target.global_position)
			# rattles in place before it goes
			sprite.offset = base_offset + Vector2(sin(phase_time * 70.0), 0.0)
			if phase_time >= wind_up_time:
				sprite.offset = base_offset
				contact_attack.damage = charge_damage
				set_phase(Phase.CHARGE)
		Phase.CHARGE:
			velocity = charge_direction * charge_speed
		Phase.STUNNED:
			velocity = Vector2.ZERO
			if phase_time >= stun_time:
				rest_time = randf_range(rest_time_range.x, rest_time_range.y)
				set_phase(Phase.REST)
	move_with_knockback(delta)
	if phase == Phase.CHARGE and (get_slide_collision_count() > 0 or phase_time >= max_charge_time):
		crash()
	animate(delta)
	queue_redraw()

func set_phase(new_phase: Phase) -> void:
	phase = new_phase
	phase_time = 0.0

func crash() -> void:
	contact_attack.damage = base_damage
	set_phase(Phase.STUNNED)
	GameFeel.shake(0.15)
	Audio.play(&"crash")

func animate(delta: float) -> void:
	# the art faces right
	sprite.flip_h = charge_direction.x < 0.0
	if velocity.length() > 1.0:
		animation_time += delta * (3.0 if phase == Phase.CHARGE else 1.0)
	sprite.frame = int(animation_time * wheel_fps) % sprite.hframes

## a faint line shows where it's about to charge
func _draw() -> void:
	if phase != Phase.WIND_UP: return
	var alpha: float = 0.2 + 0.3 * phase_time / wind_up_time
	draw_line(Vector2(0, -4), Vector2(0, -4) + charge_direction * AIM_LINE_LENGTH, Color(1.0, 0.35, 0.35, alpha), 1.0)
