class_name ReviveRing extends Node2D

## Progress ring drawn over a downed player while they're being revived.

var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()

func _ready() -> void:
	position = Vector2(0, -18)
	z_index = 5

func _draw() -> void:
	if progress <= 0.0: return
	draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 24, Color(0, 0, 0, 0.5), 2.0)
	draw_arc(Vector2.ZERO, 5.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 24, Color("#6f6"), 2.0)
