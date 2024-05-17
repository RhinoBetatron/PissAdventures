class_name DamageNumber extends Node2D

@export var label: Label
@export var visible_duration: float
@export var drift: float

func _physics_process(delta: float) -> void:
	global_position.y -= drift * delta

func set_damage_number(damage: int) -> void:
	label.text = str(damage)

func despawn() -> void:
	await get_tree().create_timer(visible_duration, false).timeout
	queue_free()
