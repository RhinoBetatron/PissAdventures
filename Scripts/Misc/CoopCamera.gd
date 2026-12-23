class_name CoopCamera extends Camera2D

## Follows the middle of the group and zooms out to keep every player on screen.

@export var max_zoom: float = 6.0
@export var min_zoom: float = 3.0
## world pixels of space kept around the outermost players
@export var margin: float = 40.0
@export var zoom_speed: float = 3.0

func _process(delta: float) -> void:
	var players: Array[Player] = PlayerRegistry.players.filter(func(p): return is_instance_valid(p))
	if players.is_empty(): return
	var bounds := Rect2(players[0].global_position, Vector2.ZERO)
	for player in players:
		bounds = bounds.expand(player.global_position)
	global_position = bounds.get_center()
	var viewport_size: Vector2 = get_viewport_rect().size
	var needed: Vector2 = bounds.size + Vector2.ONE * margin * 2.0
	var target_zoom: float = clampf(minf(viewport_size.x / needed.x, viewport_size.y / needed.y), min_zoom, max_zoom)
	zoom = zoom.lerp(Vector2.ONE * target_zoom, minf(zoom_speed * delta, 1.0))
