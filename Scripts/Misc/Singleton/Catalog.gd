extends Node

## Every item and character in the game, and the level-up offer pool.

const TRINKETS: Array[String] = [
	"whetstone", "espresso", "lucky_penny", "photocopier", "push_pin", "rubber_band",
	"fridge_magnet", "sneakers", "duct_tape", "expired_coupon", "buy_one_get_one",
	"price_tag", "extension_cord", "boombox", "pet_rock", "lunchbox",
	"magnifying_glass", "glue_stick", "bookend",
]
const WEAPONS: Array[String] = ["revolver", "bee_gun", "fish_gun", "pencil", "cactus_gun", "sniper"]
## in the order the character select shows them
const CHARACTERS: Array[String] = ["clerk", "student", "gardener", "beekeeper", "fisher", "hunter"]

const ITEM_DIR: String = "res://CustomResources/Items/"
const CHARACTER_DIR: String = "res://CustomResources/Characters/"

@export var rare_chance: float = 0.2
@export var legendary_chance: float = 0.05

var items: Dictionary = {}
var weapon_items: Dictionary = {}
var characters: Array[CharacterData] = []
var offer_pool: Array[ItemData] = []
var offer_index: int = 0

func _ready() -> void:
	for id in TRINKETS + WEAPONS:
		var data: ItemData = load(ITEM_DIR + id + ".tres")
		items[data.id] = data
		if data.is_weapon():
			weapon_items[data.weapon_type] = data
		elif data.is_offered:
			offer_pool.append(data)
	for id in CHARACTERS:
		characters.append(load(CHARACTER_DIR + id + ".tres"))
	offer_pool.shuffle()

func reset() -> void:
	offer_index = 0
	offer_pool.shuffle()

func get_item(id: StringName) -> ItemData:
	return items[id]

func get_weapon_item(weapon_type: int) -> ItemData:
	return weapon_items[weapon_type]

## next trinket from the shuffled pool, with a rolled rarity
func roll_offer() -> InventoryItem:
	if offer_index >= offer_pool.size():
		offer_pool.shuffle()
		offer_index = 0
	var data: ItemData = offer_pool[offer_index]
	offer_index += 1
	return InventoryItem.create(data, roll_rarity())

func roll_rarity() -> ItemData.Rarity:
	var roll: float = randf()
	if roll < legendary_chance:
		return ItemData.Rarity.LEGENDARY
	if roll < legendary_chance + rare_chance:
		return ItemData.Rarity.RARE
	return ItemData.Rarity.COMMON

func get_character(id: StringName) -> CharacterData:
	for character in characters:
		if character.id == id:
			return character
	return null

## the character picked on the select screen, or the first one if that's
## missing or locked
func get_selected_character() -> CharacterData:
	var character: CharacterData = get_character(SaveData.selected_character)
	if character == null or !character.is_unlocked():
		character = characters[0]
	return character

## for co-op joiners: the first unlocked character nobody is playing yet
func get_free_character(taken: Array) -> CharacterData:
	for character in characters:
		if character.is_unlocked() and !taken.has(character):
			return character
	return get_selected_character()
