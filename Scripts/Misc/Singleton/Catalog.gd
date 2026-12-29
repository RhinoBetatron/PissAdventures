extends Node

## Every item and character in the game, the level-up offer pool and the
## pool of items found lying around during a run.

const TRINKETS: Array[String] = [
	"whetstone", "espresso", "lucky_penny", "photocopier", "push_pin", "rubber_band",
	"fridge_magnet", "sneakers", "duct_tape", "expired_coupon", "buy_one_get_one",
	"price_tag", "extension_cord", "boombox", "pet_rock", "lunchbox",
	"magnifying_glass", "glue_stick", "bookend", "shopping_cart", "calculator", "receipt",
	"barcode_scanner", "coin_purse", "battery", "hot_sauce", "bubble_wrap", "loyalty_card",
	"clearance_sticker", "bouncy_ball", "golden_ticket", "store_map", "security_badge",
	"fanny_pack", "piggy_bank", "snow_globe", "fortune_cookie", "smoke_alarm", "rubber_duck",
	"stacked_cans", "doorstop", "air_freshener",
]
const WEAPONS: Array[String] = ["revolver", "bee_gun", "fish_gun", "pencil", "cactus_gun", "sniper", "leaf_blower", "stapler", "frisbee"]
## in the order the character select shows them
const CHARACTERS: Array[String] = ["clerk", "student", "gardener", "beekeeper", "fisher", "hunter", "janitor", "office_temp", "slacker"]

const ITEM_DIR: String = "res://CustomResources/Items/"
const CHARACTER_DIR: String = "res://CustomResources/Characters/"

@export var rare_chance: float = 0.2
@export var legendary_chance: float = 0.05
## elites drop better loot
@export var elite_rare_chance: float = 0.4
@export var elite_legendary_chance: float = 0.12

var items: Dictionary = {}
var weapon_items: Dictionary = {}
var characters: Array[CharacterData] = []
var offer_pool: Array[ItemData] = []
var offer_index: int = 0
var found_pool: Array[ItemData] = []

func _ready() -> void:
	for id in TRINKETS + WEAPONS:
		var data: ItemData = load(ITEM_DIR + id + ".tres")
		items[data.id] = data
		if data.is_weapon():
			weapon_items[data.weapon_type] = data
		else:
			if data.is_offered:
				offer_pool.append(data)
			if data.is_found:
				found_pool.append(data)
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

## a random item to find on the floor or get from an enemy
func roll_found(is_elite: bool = false) -> InventoryItem:
	var rarity: ItemData.Rarity = roll_rarity(elite_rare_chance, elite_legendary_chance) if is_elite else roll_rarity()
	return InventoryItem.create(found_pool.pick_random(), rarity)

## a found item of a fixed rarity, e.g. a boss's legendary drop
func roll_found_of_rarity(rarity: ItemData.Rarity) -> InventoryItem:
	return InventoryItem.create(found_pool.pick_random(), rarity)

func roll_rarity(rare: float = rare_chance, legendary: float = legendary_chance) -> ItemData.Rarity:
	var roll: float = randf()
	if roll < legendary:
		return ItemData.Rarity.LEGENDARY
	if roll < legendary + rare:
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
	if RunState.is_daily:
		return get_daily_character(RunState.daily_date)
	var character: CharacterData = get_character(SaveData.selected_character)
	if character == null or !character.is_unlocked():
		character = characters[0]
	return character

## the same for everyone on a given day, locked or not
func get_daily_character(date: String) -> CharacterData:
	return characters[absi(RunState.get_daily_seed(date)) % characters.size()]

## for co-op joiners: the first unlocked character nobody is playing yet
func get_free_character(taken: Array) -> CharacterData:
	for character in characters:
		if character.is_unlocked() and !taken.has(character):
			return character
	return get_selected_character()
