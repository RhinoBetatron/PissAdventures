class_name UpgradeUI extends CanvasLayer

@export var rerolls_per_run: int = 2
## coupon price of a reroll once the free ones are used, rises each purchase
@export var reroll_base_cost: int = 10
@export var reroll_cost_increase: int = 5

var reroll_cost: int

var is_paused = false
var rerolls_left: int
var reroll_button: Button

signal on_pause

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

func _ready() -> void:
	rerolls_per_run += SaveData.get_bonus_rerolls()
	rerolls_left = rerolls_per_run
	reroll_cost = reroll_base_cost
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
	if !is_paused:
		update_reroll_button()
	is_paused = !is_paused
	if is_paused: 
		show()
		on_pause.emit()
		# lets gamepad players pick with the d-pad / stick and A
		$Control/ColorRect/UpgradeContainer/Content1.button.grab_focus()
	else: hide()
	get_tree().paused = is_paused

## rolls new upgrade cards, limited per run
func reroll() -> void:
	if !is_paused: return
	if rerolls_left <= 0:
		buy_reroll()
		return
	rerolls_left -= 1
	on_pause.emit()
	update_reroll_button()

## once the free rerolls are gone, more can be bought with coupons
func buy_reroll() -> void:
	if !is_paused or rerolls_left > 0: return
	if !RunState.spend_coupons(reroll_cost): return
	reroll_cost += reroll_cost_increase
	on_pause.emit()
	update_reroll_button()

func update_reroll_button() -> void:
	if rerolls_left > 0:
		reroll_button.text = "REROLL (%d)" % rerolls_left
		reroll_button.disabled = false
	else:
		reroll_button.text = "REROLL (%d COUPONS)" % reroll_cost
		reroll_button.disabled = RunState.coupons < reroll_cost
