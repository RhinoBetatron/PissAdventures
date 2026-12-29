class_name VictoryScreen extends CanvasLayer

## Shown when the final boss falls: the run is won. Shows the run's stats
## and what got banked, then lets you keep going or head back to the menu.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

var keep_going_button: Button
var menu_button: Button

signal keep_going

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	var background := ColorRect.new()
	background.color = Color(0.05, 0.04, 0.08, 0.88)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	center.add_child(column)
	column.add_child(make_label("YOU WON", 140, Color("#ffd36b")))
	column.add_child(make_label("The stores are safe. For now.", 44, Color("#ccc")))
	column.add_child(make_label(RunState.get_stats_text(), 40, Color.WHITE))
	column.add_child(make_label("+%d COUPONS BANKED    %d WINS" % [SaveData.last_banked, SaveData.wins], 48, Color("#9be35a")))
	keep_going_button = make_button("KEEP GOING (ENDLESS)")
	keep_going_button.pressed.connect(_on_keep_going)
	column.add_child(keep_going_button)
	menu_button = make_button("MAIN MENU")
	menu_button.pressed.connect(func(): LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn"))
	column.add_child(menu_button)
	keep_going_button.grab_focus()

func _on_keep_going() -> void:
	keep_going.emit()
	queue_free()

func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = font_size
	label.label_settings.font_color = color
	label.label_settings.outline_size = 10
	label.label_settings.outline_color = Color.BLACK
	return label

func make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(700, 80)
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 44)
	return button
