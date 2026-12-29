class_name Pickup extends Node2D

## Something dropped in the world that flies to the nearest player once
## they're within their pickup radius, then calls on_collect.

enum Kind {
	EXPERIENCE,
	COUPON,
	## heals whoever picks it up
	HEART,
	## opens a vault
	KEY,
}

## every pickup lying in the world, so Roombas can find them
const GROUP: StringName = &"pickups"
const COLLECT_DISTANCE: float = 6.0
const ACCELERATION: float = 400.0
const TEXTURE: Dictionary = {
	Kind.EXPERIENCE: preload("res://Assets/Entities/Pickups/experience_gem.png"),
	Kind.COUPON: preload("res://Assets/Entities/Pickups/coupon.png"),
	Kind.HEART: preload("res://Assets/Entities/Pickups/heart.png"),
	Kind.KEY: preload("res://Assets/Entities/Pickups/key.png"),
}
const SOUND: Dictionary = {
	Kind.EXPERIENCE: &"xp",
	Kind.COUPON: &"coupon",
	Kind.HEART: &"heart",
	Kind.KEY: &"key",
}
## share of max health a heart pickup restores
const HEART_HEAL: float = 0.2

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
	add_to_group(GROUP)
	var sprite := Sprite2D.new()
	sprite.texture = TEXTURE[kind]
	add_child(sprite)
	# pop out a little so drops from one enemy don't stack perfectly; relative,
	# so it works from wherever the pickup is placed after being added
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", Vector2(randf_range(-6, 6), randf_range(-6, 6)), 0.15).as_relative()

func _physics_process(delta: float) -> void:
	var player: Player = PlayerRegistry.get_nearest_player(global_position)
	if player == null: return
	var distance: float = global_position.distance_to(player.global_position)
	if distance < COLLECT_DISTANCE:
		collect(player)
		return
	if is_attracted or distance < player.stats.pickup_radius:
		is_attracted = true
		speed += ACCELERATION * delta
		global_position = global_position.move_toward(player.global_position, speed * delta)

## `player` is who picked it up; hearts heal them
func collect(player: Player = null) -> void:
	if is_queued_for_deletion(): return
	Audio.play(SOUND[kind])
	if kind == Kind.HEART:
		if player == null:
			player = PlayerRegistry.get_nearest_player(global_position)
		if player != null:
			var health: HealthComponent = player.hitbox.health_component
			health.heal(health.MAX_HEALTH * HEART_HEAL)
	elif kind == Kind.KEY:
		RunState.add_key()
		DamageNumbers.display_text("+KEY", global_position + Vector2(0, -12), Color("#fbf236"))
	elif on_collect.is_valid():
		on_collect.call(value)
	queue_free()
