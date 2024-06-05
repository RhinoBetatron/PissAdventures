class_name LoadingScreen extends CanvasLayer

signal is_ready

@export var animationPlayer : AnimationPlayer
	
func handle_finished_loading() -> void:
	queue_free()
