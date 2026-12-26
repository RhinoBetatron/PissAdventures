class_name BackpackGridView extends Control

## Draws a Backpack: cells, items, the cursor, the item in hand and what the
## focused item reaches. Used by the backpack screen and the character select.

const CELL_GAP: float = 4.0
const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

const CELL_COLOR := Color("#2a2733")
## outline of items the focused item boosts
const TARGET_COLOR := Color("#99e550")
## outline of items boosting the focused item
const SOURCE_COLOR := Color("#fbb954")
const CURSOR_COLOR := Color.WHITE
const VALID_COLOR := Color(1, 1, 1, 0.75)
const SWAP_COLOR := Color(1.0, 0.85, 0.3, 0.75)
const INVALID_COLOR := Color(1.0, 0.3, 0.3, 0.6)

@export var cell_size: float = 112.0

var backpack: Backpack
var cursor: Vector2i = Backpack.NO_CELL
var held: InventoryItem
## what's under the cursor or in hand; its reach gets highlighted
var focus: InventoryItem
var targets: Array[InventoryItem] = []
var sources: Array[InventoryItem] = []

func set_backpack(_backpack: Backpack) -> void:
	backpack = _backpack
	custom_minimum_size = Vector2(backpack.width, backpack.height) * cell_size
	size = custom_minimum_size
	queue_redraw()

func cell_rect(c: Vector2i) -> Rect2:
	return Rect2(Vector2(c) * cell_size + Vector2.ONE * CELL_GAP / 2.0, Vector2.ONE * (cell_size - CELL_GAP))

func item_rect(item: InventoryItem, at: Vector2i) -> Rect2:
	var item_size: Vector2i = item.get_size()
	return Rect2(Vector2(at) * cell_size + Vector2.ONE * CELL_GAP / 2.0, Vector2(item_size) * cell_size - Vector2.ONE * CELL_GAP)

## grid cell under a local position, NO_CELL outside the grid
func cell_at(local_position: Vector2) -> Vector2i:
	if backpack == null: return Backpack.NO_CELL
	var c := Vector2i((local_position / cell_size).floor())
	return c if backpack.is_inside(c) else Backpack.NO_CELL

func _draw() -> void:
	if backpack == null: return
	targets = []
	sources = []
	if held != null and cursor != Backpack.NO_CELL:
		targets = backpack.preview_targets(held, cursor)
	elif focus != null:
		targets = backpack.get_targets(focus) if backpack.get_condition_factor(focus) > 0.0 else []
		sources = backpack.get_sources(focus)
	for y in backpack.height:
		for x in backpack.width:
			draw_rect(cell_rect(Vector2i(x, y)), CELL_COLOR)
	for item in backpack.items:
		draw_item(item, item.cell, Color.WHITE)
	if held != null and cursor != Backpack.NO_CELL:
		draw_held()
	if cursor != Backpack.NO_CELL:
		draw_rect(cell_rect(cursor), CURSOR_COLOR, false, 4.0)

func draw_item(item: InventoryItem, at: Vector2i, tint: Color) -> void:
	var rect: Rect2 = item_rect(item, at)
	var inactive: bool = backpack.items.has(item) and backpack.get_condition_factor(item) <= 0.0
	draw_rect(rect, ItemData.RARITY_COLOR[item.rarity].darkened(0.45) * tint)
	draw_rect(rect, ItemData.RARITY_HIGHLIGHT[item.rarity] * tint, false, 3.0)
	var texture: Texture2D = item.data.texture
	if texture != null:
		var texture_size: Vector2 = texture.get_size()
		# whole-number scale keeps the pixels crisp
		var scale: float = maxf(floorf(minf(rect.size.x / texture_size.x, rect.size.y / texture_size.y) * 0.8), 1.0)
		var drawn_size: Vector2 = texture_size * scale
		var icon_tint: Color = tint * (Color(0.45, 0.45, 0.45) if inactive else Color.WHITE)
		draw_texture_rect(texture, Rect2(rect.get_center() - drawn_size / 2.0, drawn_size), false, icon_tint)
	if targets.has(item):
		draw_rect(rect.grow(-6.0), TARGET_COLOR, false, 6.0)
	elif sources.has(item):
		draw_rect(rect.grow(-6.0), SOURCE_COLOR, false, 6.0)
	if item.is_weapon() and item.level > 1:
		draw_string(FONT, rect.position + Vector2(8, 28), "LV%d" % item.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#7cf") * tint)

func draw_held() -> void:
	var overlapping: Array[InventoryItem] = backpack.get_overlapping(held, cursor)
	var color: Color = VALID_COLOR
	if !backpack.fits_inside(held, cursor) or overlapping.size() > 1:
		color = INVALID_COLOR
	elif overlapping.size() == 1:
		color = SWAP_COLOR
	draw_item(held, cursor, color)
	for c in held.get_cells(cursor):
		if backpack.is_inside(c):
			draw_rect(cell_rect(c), color, false, 4.0)
