class_name Pickup extends Node2D

## Something dropped in the world that flies to the nearest player once
## they're within their pickup radius, then calls on_collect.

enum Kind {
	EXPERIENCE,
	COUPON,
}

const COLLECT_DISTANCE: float = 6.0
const ACCELERATION: float = 400.0
const COLOR: Dictionary = {
	Kind.EXPERIENCE: Color("#5fd3ff"),
	Kind.COUPON: Color("#9be35a"),
}

var kind: Kind = Kind.EXPERIENCE
var value: int = 1
var on_collect: Callable
var speed: float = 0.0
var is_attracted: bool = false

static func create(_kind: Kind, _value: int, _on_collect: Callable) -> Pickup:
	var pickup := Pickup.new()
	pickup.kind = _kind
	pickup.value = _value
	pickup.on_collect = _on_collect
	return pickup

func _ready() -> void:
	z_index = 1
	# pop out a little so drops from one enemy don't stack perfectly
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", position + Vector2(randf_range(-6, 6), randf_range(-6, 6)), 0.15)

func _physics_process(delta: float) -> void:
	var player: Player = PlayerRegistry.get_nearest_player(global_position)
	if player == null: return
	var distance: float = global_position.distance_to(player.global_position)
	if distance < COLLECT_DISTANCE:
		collect()
		return
	if is_attracted or distance < player.stats.pickup_radius:
		is_attracted = true
		speed += ACCELERATION * delta
		global_position = global_position.move_toward(player.global_position, speed * delta)

func collect() -> void:
	if is_queued_for_deletion(): return
	if on_collect.is_valid():
		on_collect.call(value)
	queue_free()

func _draw() -> void:
	match kind:
		Kind.EXPERIENCE:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -3), Vector2(2, 0), Vector2(0, 3), Vector2(-2, 0)]), COLOR[kind])
		Kind.COUPON:
			draw_rect(Rect2(-3, -2, 6, 4), COLOR[kind])
			draw_rect(Rect2(-1, -2, 1, 4), Color(0.2, 0.35, 0.1))
