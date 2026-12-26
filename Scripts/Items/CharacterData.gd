class_name CharacterData extends Resource

## A playable character: their look, starting weapon, the trinkets they start
## with already placed in the backpack, its size, and a small perk.

@export var id: StringName
@export var name: String
@export_multiline var description: String
## 8-frame row sheet in the same layout as Player_Variations.png
@export var sprite_sheet: Texture2D
@export var sprite_row: int = 0
@export var starting_weapon: Global.WeaponType
@export var starting_items: Array[ItemData] = []
@export var backpack_size: Vector2i = Vector2i(5, 4)
## player-level perks like extra max health
@export var modifiers: Array[StatModifier] = []

## characters come with their weapon, so they unlock with it in the Pawn Shop
func is_unlocked() -> bool:
	return SaveData.is_weapon_unlocked(starting_weapon)

## weapon on the left of the middle row, starting trinkets right next to it
func create_backpack() -> Backpack:
	var backpack := Backpack.new(backpack_size.x, backpack_size.y)
	var weapon := InventoryItem.create(Catalog.get_weapon_item(starting_weapon))
	@warning_ignore("integer_division")
	if !backpack.place(weapon, Vector2i(1, (backpack_size.y - 1) / 2)):
		backpack.auto_place(weapon)
	for data in starting_items:
		var item := InventoryItem.create(data)
		var at: Vector2i = backpack.find_spot_next_to(item, weapon)
		if at != Backpack.NO_CELL:
			backpack.place(item, at)
	return backpack

func get_perk_text() -> String:
	return ", ".join(modifiers.map(func(m: StatModifier): return m.describe()))
