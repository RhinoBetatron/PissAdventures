class_name DeathMenu extends CanvasLayer

var is_paused = false
signal on_pause

func pause():
	is_paused = !is_paused
	if is_paused: 
		show()
		on_pause.emit()
	else: hide()
	get_tree().paused = is_paused

func _ready() -> void:
	pass

func _on_try_again_button_pressed() -> void:
	get_tree().paused = false
	LoadingManager.load_scene("res://Scenes/Misc/main.tscn")

func _on_back_to_menu_button_pressed() -> void:
	get_tree().paused = false
	LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn")

func _on_player_on_death() -> void:
	pause()
	$AnimationPlayer.play("fade_in")
