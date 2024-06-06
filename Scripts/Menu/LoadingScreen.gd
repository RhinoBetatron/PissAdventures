class_name LoadingScreen extends CanvasLayer

@onready var anim: AnimationPlayer = $AnimationPlayer

signal activated
signal deactivated

func activate() -> void:
	anim.play(&"show")
	await anim.animation_finished
	activated.emit()

func deactivate() -> void:
	anim.play(&"hide")
	await anim.animation_finished
	deactivated.emit()
