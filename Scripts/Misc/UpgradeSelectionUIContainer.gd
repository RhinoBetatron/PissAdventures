class_name UpgradeSelectionUIContainer extends ColorRect

## One level-up card offering an item for the backpack.

@export var sprite: Sprite2D
@export var upgrade_name: RichTextLabel
@export var description: RichTextLabel
@export var button: Button

## size of the icon on the card in pixels
const ICON_SIZE: float = 160.0

var item: InventoryItem

signal chosen(item: InventoryItem)

func _ready() -> void:
	button.pressed.connect(choose)

func choose() -> void:
	if item == null: return
	var picked: InventoryItem = item
	# cleared first: closing the overlay can roll a new item onto this card
	item = null
	chosen.emit(picked)

func _on_upgrade_canvas_on_pause() -> void:
	show_item(Catalog.roll_offer())

func show_item(_item: InventoryItem) -> void:
	item = _item
	color = ItemData.RARITY_COLOR[item.rarity]
	sprite.texture = item.data.texture
	var texture_size: Vector2 = sprite.texture.get_size()
	sprite.scale = Vector2.ONE * floorf(ICON_SIZE / maxf(texture_size.x, texture_size.y))
	description.clear()
	description.add_text(item.data.get_description(item.rarity))
	var cells: int = item.data.shape.size()
	if cells > 1:
		description.add_text("\nTakes up %d slots." % cells)
	upgrade_name.clear()
	upgrade_name.add_text(item.get_display_name())
