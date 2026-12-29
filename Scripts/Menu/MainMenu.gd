class_name MainMenu extends Control

const MENU_TOP: float = 300.0
const MENU_STEP: float = 125.0
const MENU_BUTTON_HEIGHT: float = 105.0
const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

func _ready() -> void:
	Audio.play_music(&"menu")
	add_menu_buttons()

## Daily Run and Codex sit between the scene's own buttons
func add_menu_buttons() -> void:
	var play: Button = $"UI Pivot/PlayButton"
	# without its signals, or these would start a normal run too
	var daily: Button = play.duplicate(DUPLICATE_GROUPS | DUPLICATE_SCRIPTS)
	daily.name = "DailyButton"
	daily.text = "Daily Run"
	daily.pressed.connect(_on_daily_button_pressed)
	# today's best, next to the button so the button text stays short
	var best: int = SaveData.daily_best.get(RunState.get_today(), 0)
	if best > 0:
		var label := Label.new()
		label.text = "TODAY'S BEST: FLOOR %d" % best
		label.label_settings = LabelSettings.new()
		label.label_settings.font = FONT
		label.label_settings.font_size = 32
		label.label_settings.font_color = Color("#ffd36b")
		label.position = Vector2(play.size.x + 30, 30)
		daily.add_child(label)
	var codex: Button = play.duplicate(DUPLICATE_GROUPS | DUPLICATE_SCRIPTS)
	codex.name = "CodexButton"
	codex.text = "Codex"
	codex.pressed.connect(func(): LoadingManager.load_scene("res://Scenes/Menu/codex.tscn"))
	$"UI Pivot".add_child(daily)
	$"UI Pivot".add_child(codex)
	var order: Array[Button] = [play, daily, $"UI Pivot/PawnShopButton", codex, $"UI Pivot/ExitButton"]
	for i in order.size():
		order[i].offset_top = MENU_TOP + i * MENU_STEP
		order[i].offset_bottom = order[i].offset_top + MENU_BUTTON_HEIGHT

func _on_daily_button_pressed() -> void:
	RunState.start_daily()
	LoadingManager.load_scene("res://Scenes/Misc/main.tscn")

func _on_play_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Menu/character_select.tscn")
	
func _on_pawn_shop_button_pressed() -> void:
	LoadingManager.load_scene("res://Scenes/Menu/pawn_shop.tscn")

func _on_exit_button_pressed() -> void:
	get_tree().quit()
