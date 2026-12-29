class_name DoorBarrier extends Node2D

## Pulsing red glow over a locked room's doors, so it's clear why you
## can't leave yet.

const COLOR := Color(1.0, 0.25, 0.25)

var doors: Array[Vector2i] = []
var time: float = 0.0

static func create(_doors: Array[Vector2i]) -> DoorBarrier:
	var barrier := DoorBarrier.new()
	barrier.doors = _doors
	barrier.z_index = 2
	return barrier

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	var alpha: float = 0.35 + 0.2 * sin(time * 6.0)
	for door in doors:
		var rect := Rect2(Vector2(door) * SpawnPositions.TILE_SIZE, Vector2.ONE * SpawnPositions.TILE_SIZE)
		draw_rect(rect, Color(COLOR, alpha))
		draw_rect(rect.grow(-1.0), Color(COLOR, alpha + 0.3), false, 1.0)
