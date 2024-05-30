class_name UpgradeUI extends CanvasLayer

var is_paused = false
signal on_pause

func _on_experience_hook_lvl_up() -> void:
	pause()

func pause():
	is_paused = !is_paused
	if is_paused: 
		show()
		on_pause.emit()
	else: hide()
	get_tree().paused = is_paused
