class_name CoopManager extends Node

## Drop-in local co-op: press START on a gamepad during a run to join.
## All players share the team's stats, XP and upgrades.

const PLAYER_SCENE: PackedScene = preload("res://Scenes/Entities/player.tscn")
const WEAPON_MANAGER: Script = preload("res://Scripts/Misc/WeaponManager.gd")
const MAX_PLAYERS: int = 4

@export var stats: PlayerStats
@export var spawn_positions: SpawnPositions
@export var start_weapon: Global.WeaponType = Global.WeaponType.REVOLVER

var join_label: Label

signal player_joined(player: Player)

func _ready() -> void:
	join_label = Label.new()
	join_label.text = "PRESS START TO JOIN"
	join_label.label_settings = LabelSettings.new()
	join_label.label_settings.font = preload("res://Assets/Font/tinypixel.otf")
	join_label.label_settings.font_size = 40
	join_label.label_settings.outline_size = 8
	join_label.label_settings.outline_color = Color.BLACK
	join_label.anchor_left = 1.0
	join_label.anchor_right = 1.0
	join_label.offset_left = -520.0
	join_label.offset_top = 40.0
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(join_label)

func _process(_delta: float) -> void:
	join_label.visible = PlayerRegistry.players.size() < MAX_PLAYERS and !get_free_gamepads().is_empty()

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if can_join(event.device):
			join(event.device)

func get_used_devices() -> Array:
	return PlayerRegistry.players.filter(func(p): return is_instance_valid(p)).map(func(p): return p.controller.device)

func get_free_gamepads() -> Array:
	var used: Array = get_used_devices()
	return Input.get_connected_joypads().filter(func(d): return !used.has(d))

func can_join(device: int) -> bool:
	return PlayerRegistry.players.size() < MAX_PLAYERS and !get_used_devices().has(device)

func join(device: int) -> Player:
	var controller := PlayerController.new()
	controller.device = device
	add_child(controller)
	var player: Player = PLAYER_SCENE.instantiate()
	player.stats = stats
	player.controller = controller
	player.spawn_positions = spawn_positions
	player.color_row = PlayerRegistry.players.size() % 4
	var slot := Node2D.new()
	slot.name = "WeaponSlot"
	slot.position = Vector2(0, -7)
	player.add_child(slot)
	player.weapon_slot = slot
	var manager: WeaponManager = WEAPON_MANAGER.new()
	manager.player = player
	manager.start_weapon = start_weapon
	slot.add_child(manager)
	get_parent().add_child(player)
	var leader: Player = PlayerRegistry.players[0]
	player.global_position = spawn_positions.get_spawn_position_near(leader.global_position + Vector2(12, 0))
	DamageNumbers.display_text("P%d JOINED" % PlayerRegistry.players.size(), player.global_position + Vector2(0, -18), Color.WHITE)
	player_joined.emit(player)
	return player
