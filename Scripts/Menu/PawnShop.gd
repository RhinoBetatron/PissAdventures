class_name PawnShop extends Control

## Between-run shop: spend banked coupons on permanent buffs and weapon
## unlocks, and pick a Debt (difficulty) level.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

var coupons_label: Label
var buff_buttons: Dictionary = {}
var weapon_buttons: Dictionary = {}
var debt_label: Label
var debt_rules_label: Label
var back_button: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.1, 0.09, 0.12)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# the container keeps the column centred however wide the button texts get
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	center.add_child(column)

	column.add_child(make_label("PAWN SHOP", 80, Color("#ffd36b")))
	coupons_label = make_label("", 44, Color("#9be35a"))
	column.add_child(coupons_label)

	column.add_child(make_label("UPGRADES", 36, Color("#aaa")))
	for buff in SaveData.Buff.values():
		var button := make_button()
		button.pressed.connect(func(): SaveData.buy_buff(buff))
		buff_buttons[buff] = button
		column.add_child(button)

	column.add_child(make_label("WEAPONS", 36, Color("#aaa")))
	for weapon_type in SaveData.WEAPON_PRICE:
		var button := make_button()
		button.pressed.connect(func(): SaveData.buy_weapon(weapon_type))
		weapon_buttons[weapon_type] = button
		column.add_child(button)

	column.add_child(make_label("DEBT LEVEL", 36, Color("#aaa")))
	var debt_row := HBoxContainer.new()
	debt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var lower := make_button()
	lower.text = "<"
	lower.custom_minimum_size = Vector2(120, 0)
	lower.pressed.connect(func(): SaveData.set_debt_level(SaveData.debt_level - 1))
	debt_label = make_label("", 40, Color.WHITE)
	debt_label.custom_minimum_size = Vector2(300, 0)
	var higher := make_button()
	higher.text = ">"
	higher.custom_minimum_size = Vector2(120, 0)
	higher.pressed.connect(func(): SaveData.set_debt_level(SaveData.debt_level + 1))
	debt_row.add_child(lower)
	debt_row.add_child(debt_label)
	debt_row.add_child(higher)
	column.add_child(debt_row)
	debt_rules_label = make_label("", 24, Color("#f66"))
	debt_rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	debt_rules_label.custom_minimum_size = Vector2(1200, 0)
	column.add_child(debt_rules_label)

	back_button = make_button()
	back_button.text = "BACK"
	back_button.pressed.connect(func(): LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn"))
	column.add_child(back_button)

	SaveData.changed.connect(refresh)
	refresh()
	buff_buttons.values()[0].grab_focus()

func refresh() -> void:
	coupons_label.text = "%d COUPONS" % SaveData.banked_coupons
	for buff in buff_buttons:
		var info: Dictionary = SaveData.BUFF_INFO[buff]
		var rank: int = SaveData.get_buff_rank(buff)
		var button: Button = buff_buttons[buff]
		if SaveData.is_buff_maxed(buff):
			button.text = "%s  %s  (MAX)" % [info.name, info.description]
			button.disabled = true
		else:
			button.text = "%s  %s  %d/%d  -  %d" % [info.name, info.description, rank, info.max_rank, SaveData.get_buff_cost(buff)]
			button.disabled = SaveData.banked_coupons < SaveData.get_buff_cost(buff)
	for weapon_type in weapon_buttons:
		var button: Button = weapon_buttons[weapon_type]
		if SaveData.is_weapon_unlocked(weapon_type):
			button.text = "%s  (OWNED)" % SaveData.WEAPON_NAME[weapon_type]
			button.disabled = true
		else:
			button.text = "UNLOCK %s  -  %d" % [SaveData.WEAPON_NAME[weapon_type], SaveData.WEAPON_PRICE[weapon_type]]
			button.disabled = SaveData.banked_coupons < SaveData.WEAPON_PRICE[weapon_type]
	var locked_hint: String = "" if SaveData.max_unlocked_debt >= SaveData.MAX_DEBT else "  (reach floor %d to unlock more)" % SaveData.DEBT_UNLOCK_FLOOR
	debt_label.text = "%d / %d" % [SaveData.debt_level, SaveData.max_unlocked_debt]
	debt_label.tooltip_text = locked_hint
	debt_rules_label.text = SaveData.get_debt_rules_text(SaveData.debt_level)

func make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = size
	label.label_settings.font_color = color
	return label

func make_button() -> Button:
	var button := Button.new()
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 32)
	button.custom_minimum_size = Vector2(1000, 44)
	return button
