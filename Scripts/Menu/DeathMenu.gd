class_name DeathMenu extends CanvasLayer

@export var try_again_button: Button
@export var back_to_menu_button: Button

var is_shown: bool = false

func _ready() -> void:
	# above the floor banner and boss bar, so nothing covers "you died"
	layer = 30
	try_again_button.pressed.connect(register_try_again_button_pressed)
	back_to_menu_button.pressed.connect(register_back_to_menu_button_pressed)
	PlayerRegistry.all_players_down.connect(_on_player_on_death)

func register_try_again_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Misc/main.tscn")
	
func register_back_to_menu_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn")

func _on_player_on_death() -> void:
	if is_shown: return
	is_shown = true
	visible = true
	Audio.stop_music()
	Audio.play(&"game_over")
	$AnimationPlayer.play("fade_in")
	try_again_button.grab_focus()
	show_banked_coupons()

func show_banked_coupons() -> void:
	var label := Label.new()
	label.text = "+%d COUPONS BANKED" % SaveData.last_banked
	label.label_settings = LabelSettings.new()
	label.label_settings.font = preload("res://Assets/Font/tinypixel.otf")
	label.label_settings.font_size = 56
	label.label_settings.font_color = Color("#9be35a")
	label.label_settings.outline_size = 8
	label.label_settings.outline_color = Color.BLACK
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.anchor_right = 1.0
	label.offset_top = 760.0
	$Control.add_child(label)
	var stats := Label.new()
	stats.text = RunState.get_stats_text()
	stats.label_settings = LabelSettings.new()
	stats.label_settings.font = label.label_settings.font
	stats.label_settings.font_size = 36
	stats.label_settings.outline_size = 8
	stats.label_settings.outline_color = Color.BLACK
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.anchor_right = 1.0
	stats.offset_top = 840.0
	$Control.add_child(stats)
