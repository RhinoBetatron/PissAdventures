class_name DeathMenu extends CanvasLayer

@export var try_again_button: Button
@export var back_to_menu_button: Button

func _ready() -> void:
	try_again_button.pressed.connect(register_try_again_button_pressed)
	back_to_menu_button.pressed.connect(register_back_to_menu_button_pressed)

func register_try_again_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Misc/main.tscn")
	
func register_back_to_menu_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn")

func _on_player_on_death() -> void:
	visible = true
	$AnimationPlayer.play("fade_in")
