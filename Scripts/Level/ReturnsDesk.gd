class_name ReturnsDesk extends Node2D

## A counter in every shop. Walk up to it to open your backpack with
## returns prices: anything you sell there goes for more than usual.

const TEXTURE: Texture2D = preload("res://Assets/Entities/Props/returns_desk.png")
const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const USE_DISTANCE: float = 12.0
## sell prices at the desk compared to selling from the backpack anywhere
const SELL_MULTIPLIER: float = 2.0

## a player has to step away before it opens for them again
var waiting_for: Player

signal opened(player: Player)

func _ready() -> void:
	add_to_group(ClawMachine.GROUP)
	z_index = 1
	var sprite := Sprite2D.new()
	sprite.texture = TEXTURE
	sprite.offset = Vector2(0, -6)
	add_child(sprite)

func _physics_process(_delta: float) -> void:
	if is_instance_valid(waiting_for) and global_position.distance_to(waiting_for.global_position) > USE_DISTANCE * 1.5:
		waiting_for = null
	if get_tree().paused: return
	for player in PlayerRegistry.get_living_players():
		if player != waiting_for and global_position.distance_to(player.global_position) < USE_DISTANCE:
			waiting_for = player
			open_for(player)
			return

func open_for(player: Player) -> void:
	var flow: UpgradeUI = get_tree().get_first_node_in_group(UpgradeUI.GROUP)
	if flow == null: return
	Audio.play(&"door_open")
	opened.emit(player)
	flow.backpack_ui.sell_multiplier = SELL_MULTIPLIER
	await flow.open_backpack(player)
	if is_instance_valid(flow):
		flow.backpack_ui.sell_multiplier = 1.0

func _draw() -> void:
	draw_string(FONT, Vector2(-40, -16), "RETURNS", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, Color("#9be35a"))
