class_name VaultDoor extends Node2D

## Seals a vault room. Walk up to its doors with a key to open it; the
## vault then fills with three good items and a pile of coupons.

const KEY: Texture2D = preload("res://Assets/Entities/Pickups/key.png")
const COLOR := Color(0.98, 0.85, 0.25)
## how close a player has to be to a door tile to use their key
const REACH: float = 26.0
const ITEMS: int = 3
const COMPLAIN_COOLDOWN: float = 1.5

var room: FloorPlan.Room
var director: RoomDirector
var is_open: bool = false
var time: float = 0.0
var complain_timer: float = 0.0

signal opened(room: FloorPlan.Room)

static func create(_room: FloorPlan.Room, _director: RoomDirector) -> VaultDoor:
	var door := VaultDoor.new()
	door.room = _room
	door.director = _director
	# above the wall tiles the doors turn into
	door.z_index = 5
	return door

func _ready() -> void:
	director.level_generator.set_blocked(room.doors, true)

func _physics_process(delta: float) -> void:
	time += delta
	complain_timer = maxf(complain_timer - delta, 0.0)
	queue_redraw()
	if is_open: return
	for player in PlayerRegistry.get_living_players():
		if is_near(player.global_position):
			try_open(player)
			return

func is_near(position: Vector2) -> bool:
	return room.doors.any(func(d): return SpawnPositions.tile_to_world(d).distance_to(position) < REACH)

func try_open(player: Player) -> bool:
	if !RunState.use_key():
		if complain_timer <= 0.0:
			complain_timer = COMPLAIN_COOLDOWN
			DamageNumbers.display_text("NEEDS A KEY", player.global_position + Vector2(0, -16), Color("#fbf236"))
		Audio.play(&"deny")
		return false
	open()
	return true

func open() -> void:
	is_open = true
	director.level_generator.set_blocked(room.doors, false)
	var center: Vector2 = SpawnPositions.tile_to_world(room.get_center())
	DamageNumbers.display_text("VAULT OPEN", center + Vector2(0, -20), Color("#fbf236"))
	Audio.play(&"vault_open")
	GameFeel.shake(0.3)
	var parent: Node = get_parent()
	for i in ITEMS:
		var item := ItemPickup.create(Catalog.roll_found(true))
		item.position = center + Vector2((i - (ITEMS - 1) / 2.0) * 28.0, 0)
		parent.add_child.call_deferred(item)
	for i in 8 + 2 * RunState.current_floor:
		var coupon := Pickup.create(Pickup.Kind.COUPON, 1, RunState.add_coupons)
		coupon.position = center + Vector2(0, 20)
		parent.add_child.call_deferred(coupon)
	opened.emit(room)
	queue_free()

func _draw() -> void:
	var alpha: float = 0.6 + 0.2 * sin(time * 4.0)
	for door in room.doors:
		var rect := Rect2(Vector2(door) * SpawnPositions.TILE_SIZE, Vector2.ONE * SpawnPositions.TILE_SIZE)
		draw_rect(rect, Color(COLOR, alpha))
		draw_rect(rect.grow(-1.0), Color(COLOR, alpha + 0.3), false, 1.0)
	# a big bobbing key over the middle door says what's needed
	var middle: Vector2 = SpawnPositions.tile_to_world(room.doors[room.doors.size() / 2])
	var key_size: Vector2 = KEY.get_size() * 2.0
	var bob := Vector2(0, -14 + sin(time * 3.0) * 2.0)
	draw_texture_rect(KEY, Rect2(middle + bob - key_size / 2.0, key_size), false)
