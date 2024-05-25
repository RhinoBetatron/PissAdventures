class_name EnemyPlaceholder extends Node2D

var lifetime: float = 3.0
var index: int

signal expired(position: Vector2, index: int)

func _ready() -> void:
	await get_tree().create_timer(lifetime).timeout
	expired.emit(position, index)
	queue_free()
