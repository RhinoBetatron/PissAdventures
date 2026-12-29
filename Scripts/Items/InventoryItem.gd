class_name InventoryItem extends RefCounted

## One item a player owns: which ItemData it is, how rare, its level (for
## weapons) and where it sits in the backpack.

const MAX_LEVEL: int = 5
const SELL_VALUE: Dictionary = {
	ItemData.Rarity.COMMON: 2,
	ItemData.Rarity.RARE: 4,
	ItemData.Rarity.LEGENDARY: 8,
}

var data: ItemData
var rarity: ItemData.Rarity = ItemData.Rarity.COMMON
var level: int = 1
## top-left cell of the item's (rotated) shape
var cell: Vector2i = Vector2i.ZERO
## quarter turns clockwise
var rotation: int = 0
## coupons a piggy bank has saved up, paid out when it's sold
var stored_coupons: int = 0

static func create(_data: ItemData, _rarity: ItemData.Rarity = ItemData.Rarity.COMMON) -> InventoryItem:
	var item := InventoryItem.new()
	item.data = _data
	item.rarity = _rarity
	return item

func is_weapon() -> bool:
	return data.is_weapon()

func get_multiplier() -> float:
	return ItemData.RARITY_MULTIPLIER[rarity]

## the shape after rotation, moved so its top-left is (0, 0)
func get_shape() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for c in data.shape:
		var rotated: Vector2i = c
		for i in rotation:
			rotated = Vector2i(-rotated.y, rotated.x)
		cells.append(rotated)
	var top_left := Vector2i(cells.map(func(c): return c.x).min(), cells.map(func(c): return c.y).min())
	for i in cells.size():
		cells[i] -= top_left
	return cells

func get_cells(at: Vector2i = cell) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for c in get_shape():
		cells.append(at + c)
	return cells

func get_size() -> Vector2i:
	var shape: Array[Vector2i] = get_shape()
	return Vector2i(shape.map(func(c): return c.x).max() + 1, shape.map(func(c): return c.y).max() + 1)

func rotate() -> void:
	rotation = (rotation + 1) % 4

## duplicates combine: weapons level up, trinkets go up a rarity
func can_merge(other: InventoryItem) -> bool:
	if other == self or other.data != data: return false
	if is_weapon():
		return level < MAX_LEVEL
	return rarity == other.rarity and rarity < ItemData.Rarity.LEGENDARY

func merge(other: InventoryItem) -> void:
	if is_weapon():
		level = mini(level + other.level, MAX_LEVEL)
	else:
		rarity = mini(rarity + 1, ItemData.Rarity.LEGENDARY) as ItemData.Rarity
	stored_coupons += other.stored_coupons

func get_display_name() -> String:
	var text: String = ItemData.RARITY_PREFIX[rarity] + data.name
	if is_weapon() and level > 1:
		text += " LV %d" % level
	return text

func get_sell_value() -> int:
	if is_weapon():
		return 3 * level
	return SELL_VALUE[rarity] + stored_coupons
