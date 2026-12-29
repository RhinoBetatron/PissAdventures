class_name MainMenu extends Control

func _ready() -> void:
	Audio.play_music(&"menu")

func _on_play_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Menu/character_select.tscn")
	
func _on_pawn_shop_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Menu/pawn_shop.tscn")

func _on_exit_button_pressed() -> void:
	get_tree().quit()
