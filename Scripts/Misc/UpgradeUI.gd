class_name UpgradeUI extends CanvasLayer

@export var rerolls_per_run: int = 2

var is_paused = false
var rerolls_left: int
var reroll_button: Button

signal on_pause

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

func _ready() -> void:
	rerolls_left = rerolls_per_run
	reroll_button = Button.new()
	reroll_button.add_theme_font_override("font", FONT)
	reroll_button.add_theme_font_size_override("font_size", 64)
	reroll_button.anchor_left = 0.5
	reroll_button.anchor_right = 0.5
	reroll_button.anchor_top = 1.0
	reroll_button.anchor_bottom = 1.0
	reroll_button.offset_left = -200.0
	reroll_button.offset_right = 200.0
	reroll_button.offset_top = -160.0
	reroll_button.offset_bottom = -60.0
	reroll_button.pressed.connect(reroll)
	$Control.add_child(reroll_button)
	update_reroll_button()

func _on_experience_hook_lvl_up() -> void:
	pause()

func pause():
	is_paused = !is_paused
	if is_paused: 
		show()
		on_pause.emit()
	else: hide()
	get_tree().paused = is_paused

## rolls new upgrade cards, limited per run
func reroll() -> void:
	if rerolls_left <= 0 or !is_paused: return
	rerolls_left -= 1
	on_pause.emit()
	update_reroll_button()

func update_reroll_button() -> void:
	reroll_button.text = "REROLL (%d)" % rerolls_left
	reroll_button.disabled = rerolls_left <= 0
