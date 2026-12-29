class_name CharacterSelect extends Control

## Pick who to play before a run. Shows each character next to their
## starting backpack, so you can see the weapon and items they bring.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const SPRITE_SCALE: float = 16.0
const FRAME_SIZE: int = 16

var buttons: Dictionary = {}
var shown: CharacterData
var portrait: TextureRect
var name_label: Label
var description_label: Label
var grid: BackpackGridView
var items_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.1, 0.09, 0.12)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# the container keeps everything centred whatever the text sizes are
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 40)
	center.add_child(page)
	page.add_child(make_label("CHOOSE YOUR CHARACTER", 72, Color("#ffd36b"), HORIZONTAL_ALIGNMENT_CENTER))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 60)
	page.add_child(columns)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	columns.add_child(list)
	for character in Catalog.characters:
		var button := make_button(character.name if character.is_unlocked() else "LOCKED")
		button.custom_minimum_size = Vector2(320, 64)
		button.focus_entered.connect(show_character.bind(character))
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(start_run.bind(character))
		buttons[character] = button
		list.add_child(button)
	var back := make_button("BACK")
	back.custom_minimum_size = Vector2(320, 64)
	back.pressed.connect(func(): LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn"))
	list.add_child(back)

	var profile := VBoxContainer.new()
	profile.custom_minimum_size = Vector2(440, 0)
	profile.add_theme_constant_override("separation", 16)
	columns.add_child(profile)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2.ONE * FRAME_SIZE * SPRITE_SCALE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	profile.add_child(portrait)
	name_label = make_label("", 56, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	profile.add_child(name_label)
	description_label = make_label("", 32, Color("#ccc"), HORIZONTAL_ALIGNMENT_CENTER)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	description_label.custom_minimum_size = Vector2(440, 0)
	profile.add_child(description_label)

	var pack := VBoxContainer.new()
	pack.add_theme_constant_override("separation", 16)
	columns.add_child(pack)
	pack.add_child(make_label("STARTING BACKPACK", 40, Color("#aaa"), HORIZONTAL_ALIGNMENT_LEFT))
	grid = BackpackGridView.new()
	grid.cell_size = 88.0
	pack.add_child(grid)
	items_label = make_label("", 30, Color("#ccc"), HORIZONTAL_ALIGNMENT_LEFT)
	items_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	items_label.custom_minimum_size = Vector2(540, 0)
	pack.add_child(items_label)

	var selected: CharacterData = Catalog.get_selected_character()
	show_character(selected)
	buttons[selected].grab_focus()

func show_character(character: CharacterData) -> void:
	shown = character
	var unlocked: bool = character.is_unlocked()
	var frame := AtlasTexture.new()
	frame.atlas = character.sprite_sheet
	frame.region = Rect2(0, character.sprite_row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
	portrait.texture = frame
	portrait.modulate = Color.WHITE if unlocked else Color(0, 0, 0, 0.8)
	var weapon: ItemData = Catalog.get_weapon_item(character.starting_weapon)
	if unlocked:
		name_label.text = character.name
		var lines: PackedStringArray = [character.description]
		if !character.modifiers.is_empty():
			lines.append(character.get_perk_text())
		description_label.text = "\n".join(lines)
	else:
		name_label.text = "???"
		description_label.text = "Unlock the %s in the Pawn Shop to play this character." % weapon.name
	var backpack: Backpack = character.create_backpack()
	grid.set_backpack(backpack)
	grid.modulate = Color.WHITE if unlocked else Color(1, 1, 1, 0.3)
	var item_lines: PackedStringArray = ["%dx%d backpack" % [backpack.width, backpack.height]]
	for item in backpack.items:
		item_lines.append("%s: %s" % [item.data.name, item.data.get_description().get_slice("\n", 1) if !item.is_weapon() else "starting weapon"])
	items_label.text = "\n".join(item_lines)

func start_run(character: CharacterData) -> void:
	if !character.is_unlocked(): return
	SaveData.select_character(character.id)
	RunState.start_normal()
	LoadingManager.load_scene("res://Scenes/Misc/main.tscn")

func make_label(text: String, font_size: int, color: Color, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = font_size
	label.label_settings.font_color = color
	return label

func make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 40)
	return button
