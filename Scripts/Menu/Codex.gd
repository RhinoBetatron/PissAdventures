class_name Codex extends Control

## Every item and enemy, filled in as you come across them in runs.
## Unseen ones show as dark silhouettes.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const CELL_SIZE: float = 72.0
const ITEM_COLUMNS: int = 17

## scene name -> [display name, what to know about it]
const ENEMIES: Dictionary = {
	"blob": ["BLOB", "Wobbles at you. Not much else."],
	"raupi": ["RAUPI", "A caterpillar with a lot of health."],
	"roomba": ["ROOMBA", "Hoovers up anything on the floor. Kill it and it all spills out."],
	"froggy": ["FROGGY", "Hops at you. Can't be hit in the air: shoot it as it lands."],
	"eye_bat_enemy": ["EYE BAT", "Keeps its distance and shoots."],
	"raccoon": ["RACCOON", "Steals coupons and runs. Catch it for double back."],
	"blob_bot": ["BLOB BOT", "Armoured from the front. Go round the side."],
	"runaway_cart": ["RUNAWAY CART", "Lines up, then charges until it hits a wall."],
	"boss": ["THE REGIONAL MANAGER", "Act 1 boss. Rings, charges and blobs."],
	"king_froggy": ["KING FROGGY", "Act 2 boss. Every landing sends out a shockwave."],
	"final_bill": ["THE FINAL BILL", "Act 3 boss. Reads its line items out before it hits you."],
}

var info_name: Label
var info_text: Label
var counts_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.1, 0.09, 0.12)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 20)
	center.add_child(page)
	page.add_child(make_label("CODEX", 72, Color("#ffd36b")))
	counts_label = make_label("", 32, Color("#aaa"))
	page.add_child(counts_label)

	page.add_child(make_label("ITEMS", 36, Color("#aaa")))
	var items := GridContainer.new()
	items.columns = ITEM_COLUMNS
	page.add_child(items)
	var first: Button = null
	var seen_items: int = 0
	var all_items: Array = Catalog.TRINKETS + Catalog.WEAPONS
	for id in all_items:
		var data: ItemData = Catalog.get_item(StringName(id))
		var seen: bool = SaveData.has_seen("item:" + id)
		seen_items += 1 if seen else 0
		var cell: Button = make_cell(data.texture, seen, data.name, data.get_description() if !data.is_weapon() else "A weapon.")
		items.add_child(cell)
		if first == null: first = cell

	page.add_child(make_label("ENEMIES", 36, Color("#aaa")))
	var enemies := GridContainer.new()
	enemies.columns = ITEM_COLUMNS
	page.add_child(enemies)
	var seen_enemies: int = 0
	for scene_name in ENEMIES:
		var seen: bool = SaveData.has_seen("enemy:" + scene_name)
		seen_enemies += 1 if seen else 0
		enemies.add_child(make_cell(get_enemy_icon(scene_name), seen, ENEMIES[scene_name][0], ENEMIES[scene_name][1]))
	counts_label.text = "ITEMS %d/%d      ENEMIES %d/%d" % [seen_items, all_items.size(), seen_enemies, ENEMIES.size()]

	info_name = make_label("", 44, Color.WHITE)
	page.add_child(info_name)
	info_text = make_label("", 28, Color("#ccc"))
	info_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_text.custom_minimum_size = Vector2(1200, 120)
	page.add_child(info_text)
	var back := Button.new()
	back.text = "BACK"
	back.add_theme_font_override("font", FONT)
	back.add_theme_font_size_override("font_size", 40)
	back.custom_minimum_size = Vector2(320, 64)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): LoadingManager.load_scene("res://Scenes/Menu/main_menu.tscn"))
	page.add_child(back)
	first.grab_focus()

## a square button with the icon, which shows its details when focused
func make_cell(texture: Texture2D, seen: bool, title: String, description: String) -> Button:
	var cell := Button.new()
	cell.custom_minimum_size = Vector2.ONE * CELL_SIZE
	var icon := TextureRect.new()
	icon.texture = texture
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 10
	icon.offset_top = 10
	icon.offset_right = -10
	icon.offset_bottom = -10
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# unseen: a black silhouette
	icon.modulate = Color.WHITE if seen else Color(0, 0, 0, 0.8)
	cell.add_child(icon)
	cell.focus_entered.connect(show_info.bind(title if seen else "???", description if seen else "Not found yet."))
	cell.mouse_entered.connect(cell.grab_focus)
	return cell

func show_info(title: String, description: String) -> void:
	info_name.text = title
	info_text.text = description.replace("\n", "  ")

## the first frame of the enemy's sprite
static func get_enemy_icon(scene_name: String) -> Texture2D:
	var enemy: Enemy = load("res://Scenes/Entities/Enemies/%s.tscn" % scene_name).instantiate()
	var sprite: Sprite2D = enemy.sprite
	var atlas := AtlasTexture.new()
	atlas.atlas = sprite.texture
	var size: Vector2 = sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
	atlas.region = Rect2(Vector2.ZERO, size)
	enemy.free()
	return atlas

func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = font_size
	label.label_settings.font_color = color
	return label
