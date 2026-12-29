class_name ClawMachine extends Node2D

## The claw machine room: walk up to it to pay for a go. Most goes miss; a
## few win an item, rarely a legendary. It only takes so many coins before
## it's out of order. Step away and back for another go.

const TEXTURE: Texture2D = preload("res://Assets/Entities/Props/claw_machine.png")
const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
## floor props are cleared with the floor
const GROUP: StringName = &"floor_props"
const USE_DISTANCE: float = 14.0
## how long the claw takes to come back up
const GRAB_TIME: float = 0.8

@export var base_price: int = 4
@export var price_per_floor: int = 1
@export var plays: int = 5
@export var win_chance: float = 0.35
@export var legendary_chance: float = 0.08

var plays_left: int
var is_grabbing: bool = false
## a player has to step away before they can play again
var waiting_for: Player
var sprite: Sprite2D
var animation_time: float = 0.0

signal played(won: InventoryItem)

func _ready() -> void:
	add_to_group(GROUP)
	z_index = 1
	plays_left = plays
	sprite = Sprite2D.new()
	sprite.texture = TEXTURE
	sprite.hframes = 2
	sprite.offset = Vector2(0, -12)
	add_child(sprite)

func get_price() -> int:
	return base_price + price_per_floor * RunState.current_floor

func _physics_process(delta: float) -> void:
	animation_time += delta
	sprite.frame = int(animation_time * (8.0 if is_grabbing else 2.0)) % 2 if plays_left > 0 else 0
	queue_redraw()
	if is_instance_valid(waiting_for) and global_position.distance_to(waiting_for.global_position) > USE_DISTANCE * 1.5:
		waiting_for = null
	for player in PlayerRegistry.get_living_players():
		if player != waiting_for and global_position.distance_to(player.global_position) < USE_DISTANCE:
			try_play(player)
			return

func try_play(player: Player) -> bool:
	if is_grabbing or plays_left <= 0: return false
	waiting_for = player
	if !RunState.spend_coupons(get_price()):
		Audio.play(&"deny")
		DamageNumbers.display_text("NEED %d COUPONS" % get_price(), player.global_position + Vector2(0, -16), Color("#f66"))
		return false
	plays_left -= 1
	is_grabbing = true
	Audio.play(&"coupon")
	Audio.play(&"charge", 0.1, -8.0)
	await get_tree().create_timer(GRAB_TIME, false).timeout
	if !is_inside_tree(): return true
	is_grabbing = false
	var prize: InventoryItem = roll_prize()
	if prize == null:
		Audio.play(&"deny")
		DamageNumbers.display_text("SO CLOSE!", global_position + Vector2(0, -28), Color("#f66"))
	else:
		Audio.play(&"level_up")
		DamageNumbers.display_text("WINNER!", global_position + Vector2(0, -28), Color("#9be35a"))
		var pickup := ItemPickup.create(prize)
		pickup.position = global_position + Vector2(0, 14)
		get_parent().add_child(pickup)
	if plays_left <= 0:
		DamageNumbers.display_text("OUT OF ORDER", global_position + Vector2(0, -36), Color("#f66"))
	played.emit(prize)
	return true

## null for a miss
func roll_prize() -> InventoryItem:
	if randf() >= win_chance:
		return null
	if randf() < legendary_chance:
		return Catalog.roll_found_of_rarity(ItemData.Rarity.LEGENDARY)
	return Catalog.roll_found()

func _draw() -> void:
	var text: String = "%d" % get_price() if plays_left > 0 else "OUT"
	draw_string(FONT, Vector2(-12, 10), text, HORIZONTAL_ALIGNMENT_CENTER, 24, 8, Color("#9be35a") if plays_left > 0 else Color("#f66"))
