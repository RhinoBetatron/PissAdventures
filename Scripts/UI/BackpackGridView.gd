class_name BackpackGridView extends Control

## Draws a Backpack: cells, items, the cursor, the item in hand and what the
## focused item reaches, plus an optional row of found items waiting to be
## packed. Used by the backpack screen and the character select.

const CELL_GAP: float = 4.0
const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
## space between the backpack and the found items row
const STASH_GAP: float = 64.0

const CELL_COLOR := Color("#2a2733")
const SET_COLOR := Color("#9be35a")
const STASH_CELL_COLOR := Color("#221f2a")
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
## found items shown under the backpack
var stash: Array[InventoryItem] = []
## number of found item slots, 0 hides the row
var stash_capacity: int = 0
var cursor: Vector2i = Backpack.NO_CELL
var held: InventoryItem
## what's under the cursor or in hand; its reach gets highlighted
var focus: InventoryItem
var targets: Array[InventoryItem] = []
var sources: Array[InventoryItem] = []

func set_backpack(_backpack: Backpack, _stash_capacity: int = 0) -> void:
	backpack = _backpack
	stash_capacity = _stash_capacity
	var grid_size := Vector2(backpack.width, backpack.height) * cell_size
	if stash_capacity > 0:
		grid_size = Vector2(maxf(grid_size.x, stash_capacity * cell_size), grid_size.y + STASH_GAP + cell_size)
	custom_minimum_size = grid_size
	size = grid_size
	queue_redraw()

## the found items row is addressed as one row below the backpack
func is_stash_cell(c: Vector2i) -> bool:
	return stash_capacity > 0 and c.y == backpack.height and c.x >= 0 and c.x < stash_capacity

func cell_rect(c: Vector2i) -> Rect2:
	var origin := Vector2(c) * cell_size
	if is_stash_cell(c):
		origin.y += STASH_GAP
	return Rect2(origin + Vector2.ONE * CELL_GAP / 2.0, Vector2.ONE * (cell_size - CELL_GAP))

## bounding box of the item's cells when its top-left is at `at`
func item_rect(item: InventoryItem, at: Vector2i) -> Rect2:
	var item_size: Vector2i = item.get_size()
	return Rect2(Vector2(at) * cell_size + Vector2.ONE * CELL_GAP / 2.0, Vector2(item_size) * cell_size - Vector2.ONE * CELL_GAP)

## grid cell or found items slot under a local position, NO_CELL elsewhere
func cell_at(local_position: Vector2) -> Vector2i:
	if backpack == null: return Backpack.NO_CELL
	var c := Vector2i((local_position / cell_size).floor())
	if backpack.is_inside(c):
		return c
	if stash_capacity > 0:
		var stash_top: float = backpack.height * cell_size + STASH_GAP
		if local_position.y >= stash_top and local_position.y < stash_top + cell_size:
			var slot := Vector2i(floori(local_position.x / cell_size), backpack.height)
			if is_stash_cell(slot):
				return slot
	return Backpack.NO_CELL

func _draw() -> void:
	if backpack == null: return
	targets = []
	sources = []
	var cursor_in_grid: bool = backpack.is_inside(cursor)
	if held != null and cursor_in_grid:
		targets = backpack.preview_targets(held, cursor)
	elif focus != null and backpack.items.has(focus):
		if backpack.get_condition_factor(focus) > 0.0:
			targets = backpack.get_targets(focus)
		sources = backpack.get_sources(focus)
	for y in backpack.height:
		for x in backpack.width:
			draw_rect(cell_rect(Vector2i(x, y)), CELL_COLOR)
	for item in backpack.items:
		draw_item(item, item.cell, Color.WHITE)
	if stash_capacity > 0:
		draw_stash()
	if held != null and cursor_in_grid:
		draw_held()
	elif held != null and is_stash_cell(cursor):
		draw_icon(held, cell_rect(cursor), Color(1, 1, 1, 0.6), true)
	if cursor != Backpack.NO_CELL:
		draw_rect(cell_rect(cursor), CURSOR_COLOR, false, 4.0)

func draw_stash() -> void:
	var top: float = backpack.height * cell_size + STASH_GAP
	draw_string(FONT, Vector2(0, top - 16), "FOUND ITEMS  %d/%d" % [stash.size(), stash_capacity],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#aaa"))
	for i in stash_capacity:
		var rect: Rect2 = cell_rect(Vector2i(i, backpack.height))
		draw_rect(rect, STASH_CELL_COLOR)
		if i < stash.size():
			var item: InventoryItem = stash[i]
			draw_rect(rect, ItemData.RARITY_COLOR[item.rarity].darkened(0.45))
			draw_rect(rect, ItemData.RARITY_HIGHLIGHT[item.rarity], false, 3.0)
			draw_icon(item, rect, Color.WHITE, true)

## fills the item's cells joined up, with an outline around the whole shape
func draw_item(item: InventoryItem, at: Vector2i, tint: Color) -> void:
	var cells: Array[Vector2i] = item.get_cells(at)
	var fill: Color = ItemData.RARITY_COLOR[item.rarity].darkened(0.45) * tint
	var line: Color = ItemData.RARITY_HIGHLIGHT[item.rarity] * tint
	var width: float = 3.0
	if targets.has(item):
		line = TARGET_COLOR
		width = 6.0
	elif sources.has(item):
		line = SOURCE_COLOR
		width = 6.0
	var half: float = CELL_GAP / 2.0
	for c in cells:
		# shrink only on the sides that face out of the item
		var left: float = 0.0 if cells.has(c + Vector2i.LEFT) else half
		var right: float = 0.0 if cells.has(c + Vector2i.RIGHT) else half
		var top: float = 0.0 if cells.has(c + Vector2i.UP) else half
		var bottom: float = 0.0 if cells.has(c + Vector2i.DOWN) else half
		var rect := Rect2(Vector2(c) * cell_size + Vector2(left, top), Vector2.ONE * cell_size - Vector2(left + right, top + bottom))
		draw_rect(rect, fill)
		var top_right := Vector2(rect.end.x, rect.position.y)
		var bottom_left := Vector2(rect.position.x, rect.end.y)
		if left > 0.0: draw_line(rect.position, bottom_left, line, width)
		if right > 0.0: draw_line(top_right, rect.end, line, width)
		if top > 0.0: draw_line(rect.position, top_right, line, width)
		if bottom > 0.0: draw_line(bottom_left, rect.end, line, width)
	var inactive: bool = backpack.items.has(item) and backpack.get_condition_factor(item) <= 0.0
	draw_icon(item, item_rect(item, at), tint * (Color(0.45, 0.45, 0.45) if inactive else Color.WHITE))
	# a corner mark on items whose set is complete
	if item.data.item_set != &"" and backpack.items.has(item) and backpack.get_active_sets().has(item.data.item_set):
		var rect: Rect2 = item_rect(item, at)
		draw_rect(Rect2(Vector2(rect.end.x - 18, rect.position.y + 4), Vector2(14, 14)), SET_COLOR)
	if item.is_weapon() and item.level > 1:
		draw_string(FONT, item_rect(item, at).position + Vector2(8, 28), "LV%d" % item.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#7cf") * tint)

## the icon turned with the item and scaled to fit `rect` in whole pixels.
## `in_slot` squeezes big items, unturned, into a single found items slot.
func draw_icon(item: InventoryItem, rect: Rect2, tint: Color, in_slot: bool = false) -> void:
	var texture: Texture2D = item.data.texture
	if texture == null: return
	var turned: bool = item.rotation % 2 == 1 and !in_slot
	var space: Vector2 = Vector2(rect.size.y, rect.size.x) if turned else rect.size
	var texture_size: Vector2 = texture.get_size()
	var scale: float = minf(space.x / texture_size.x, space.y / texture_size.y) * 0.85
	if scale >= 1.0:
		scale = floorf(scale)
	var drawn_size: Vector2 = texture_size * scale
	draw_set_transform(rect.get_center(), 0.0 if in_slot else item.rotation * PI / 2.0)
	draw_texture_rect(texture, Rect2(-drawn_size / 2.0, drawn_size), false, tint)
	draw_set_transform(Vector2.ZERO)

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
