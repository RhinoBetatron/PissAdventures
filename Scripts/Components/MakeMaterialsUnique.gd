class_name MakeMaterialsUnique extends Node

@export var items: Array[CanvasItem]

func _ready() -> void:
	if items:
		for item in items:
			item.material = item.material.duplicate()


