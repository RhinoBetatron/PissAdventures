class_name PauseMenu extends CanvasLayer

## Esc (or Start for a player who has joined) pauses the run: resume, open
## your backpack, or quit to the main menu.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

var root: Control
var resume_button: Button
var stats_label: Label
var is_open: bool = false
var sfx_button: Button
var music_button: Button
## each press of a volume button steps up by this, wrapping round to off
const VOLUME_STEP: float = 0.2

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var background := ColorRect.new()
	background.color = Color(0.05, 0.04, 0.08, 0.8)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.label_settings = LabelSettings.new()
	title.label_settings.font = FONT
	title.label_settings.font_size = 120
	title.label_settings.font_color = Color("#ffd36b")
	column.add_child(title)
	stats_label = Label.new()
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.label_settings = LabelSettings.new()
	stats_label.label_settings.font = FONT
	stats_label.label_settings.font_size = 36
	column.add_child(stats_label)
	resume_button = make_button("RESUME", close)
	column.add_child(resume_button)
	column.add_child(make_button("BACKPACK", _on_backpack_pressed))
	sfx_button = make_button("", func(): cycle_volume(&"sfx"))
	column.add_child(sfx_button)
	music_button = make_button("", func(): cycle_volume(&"music"))
	column.add_child(music_button)
	update_volume_labels()
	column.add_child(make_button("MAIN MENU", func(): LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn")))
	root.hide()

func make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(600, 80)
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 48)
	button.pressed.connect(action)
	return button

func open() -> void:
	if is_open or get_tree().paused: return
	is_open = true
	stats_label.text = RunState.get_stats_text()
	root.show()
	get_tree().paused = true
	resume_button.grab_focus()

func close() -> void:
	if !is_open: return
	is_open = false
	root.hide()
	get_tree().paused = false

func cycle_volume(which: StringName) -> void:
	var current: float = SaveData.sfx_volume if which == &"sfx" else SaveData.music_volume
	var next: float = snappedf(current + VOLUME_STEP, VOLUME_STEP)
	if next > 1.0 + 0.001:
		next = 0.0
	if which == &"sfx":
		SaveData.sfx_volume = next
	else:
		SaveData.music_volume = next
	SaveData.save()
	Audio.apply_volumes()
	update_volume_labels()

func update_volume_labels() -> void:
	sfx_button.text = "SOUND %d%%" % roundi(SaveData.sfx_volume * 100)
	music_button.text = "MUSIC %d%%" % roundi(SaveData.music_volume * 100)

func _on_backpack_pressed() -> void:
	close()
	var flow: Node = get_tree().get_first_node_in_group(UpgradeUI.GROUP)
	if flow != null:
		flow.open_keyboard_backpack()

func _unhandled_input(event: InputEvent) -> void:
	if LoadingManager.is_loading: return
	var pressed: bool = BackpackUI.is_key(event, [KEY_ESCAPE]) or (BackpackUI.is_joy_button(event, [JOY_BUTTON_START]) and is_joined(event.device))
	if !pressed: return
	if is_open:
		close()
	elif !get_tree().paused and !PlayerRegistry.get_living_players().is_empty():
		open()
	else:
		return
	get_viewport().set_input_as_handled()

## Start on a gamepad nobody plays with means "join", not "pause"
static func is_joined(device: int) -> bool:
	return PlayerRegistry.players.any(func(p): return is_instance_valid(p) and p.controller.device == device)
