class_name DamageNumberSpawner extends Node

@export var target: Node2D

func spawn_damage_number(damage: int) -> void:
	var damage_number_scene: PackedScene = load("res://Scenes/damage_number.tscn") as PackedScene
	var damage_number : DamageNumber = damage_number_scene.instantiate() as DamageNumber
	damage_number.set_damage_number(damage)
	add_sibling(damage_number)
	damage_number.global_position = target.global_position
	damage_number.despawn()
