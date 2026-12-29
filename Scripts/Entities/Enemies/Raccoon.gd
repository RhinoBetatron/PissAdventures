class_name Raccoon extends Enemy

## Runs at you and, if it gets a paw on you, grabs a handful of coupons and
## legs it. Catch it within a few seconds and you get them back with
## interest; otherwise it escapes with them.

enum Phase {
	CHASE,
	FLEE,
}

@export var chase_speed: float = 46.0
@export var flee_speed: float = 60.0
## how long you have to catch it before it gets away
@export var flee_time: float = 5.0
@export var steal_base: int = 3
@export var steal_per_floor: int = 1
## catching it pays back this many times what it took
@export var payback_multiplier: float = 2.0
@export var walk_fps: float = 8.0

const GRAB_DISTANCE: float = 9.0

var phase: Phase = Phase.CHASE
var phase_time: float = 0.0
var stolen: int = 0
var animation_time: float = 0.0

signal escaped

func _physics_process(delta: float) -> void:
	phase_time += delta
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	match phase:
		Phase.CHASE:
			if target != null:
				velocity = global_position.direction_to(target.global_position) * chase_speed
				if global_position.distance_to(target.global_position) < GRAB_DISTANCE and RunState.coupons > 0:
					steal()
			else:
				velocity = Vector2.ZERO
		Phase.FLEE:
			if target != null:
				velocity = target.global_position.direction_to(global_position) * flee_speed
			if phase_time >= flee_time:
				escape()
				return
	move_with_knockback(delta)
	animate(delta)

func get_steal_amount() -> int:
	return mini(RunState.coupons, steal_base + steal_per_floor * (RunState.current_floor - 1))

func steal() -> void:
	stolen = get_steal_amount()
	RunState.spend_coupons(stolen)
	DamageNumbers.display_text("-%d COUPONS" % stolen, global_position + Vector2(0, -16), Color("#f66"))
	Audio.play(&"steal")
	phase = Phase.FLEE
	phase_time = 0.0

## gets away with the coupons: gone, with no XP or loot
func escape() -> void:
	DamageNumbers.display_text("GOT AWAY", global_position + Vector2(0, -16), Color("#f66"))
	Audio.play(&"dash")
	stolen = 0
	escaped.emit()
	_on_death()
	die_no_args.emit()
	queue_free()

func die() -> void:
	if stolen > 0:
		var payback: int = roundi(stolen * payback_multiplier)
		DamageNumbers.display_text("+%d COUPONS" % payback, global_position + Vector2(0, -16), Color("#9be35a"))
		for i in payback:
			var coupon := Pickup.create(Pickup.Kind.COUPON, 1, RunState.add_coupons)
			coupon.position = global_position
			get_parent().add_child.call_deferred(coupon)
		stolen = 0
	super()

func animate(delta: float) -> void:
	# the art faces left; frames 2-3 carry the stolen coupons
	if absf(velocity.x) > 1.0:
		sprite.flip_h = velocity.x > 0.0
	animation_time += delta
	sprite.frame = int(animation_time * walk_fps) % 2 + (2 if phase == Phase.FLEE else 0)
