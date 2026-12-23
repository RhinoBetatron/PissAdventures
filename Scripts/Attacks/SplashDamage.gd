class_name SplashDamage extends Node2D

## Instant area damage, e.g. crit explosions. Also draws a quick expanding ring.

var radius: float = 20.0
var color: Color = Color(1.0, 0.67, 0.0, 0.9)

## damages every hurtbox on `mask` within `radius` of `position`, except `source`
static func deal(source: HitboxComponent, position: Vector2, amount: float, radius: float, mask: int) -> void:
	var attack := Attack.new()
	attack.damage = maxi(int(amount), 1)
	attack.is_splash = true
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, position)
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in source.get_world_2d().direct_space_state.intersect_shape(query, 32):
		var hurtbox := result.collider as HitboxComponent
		if hurtbox != null and hurtbox != source:
			hurtbox.take_damage(attack)
	attack.free()
	var ring := SplashDamage.new()
	ring.radius = radius
	source.get_tree().current_scene.add_child(ring)
	ring.global_position = position

func _ready() -> void:
	z_index = 5
	scale = Vector2.ONE * 0.3
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)

func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, color, 1.0)
