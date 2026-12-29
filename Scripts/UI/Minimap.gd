class_name Minimap extends Control

## Corner map of the floor. Rooms show up once someone has been in them or
## next to them; visited rooms are filled in with their role's colour,
## the rooms next to them are outlined so you know where the doors lead.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const MAP_SIZE := Vector2(360, 260)
const PADDING: float = 16.0

const ROOM_COLOR: Dictionary = {
	FloorPlan.RoomType.START: Color("#5fcde4"),
	FloorPlan.RoomType.COMBAT: Color("#8a8a9a"),
	FloorPlan.RoomType.ELITE: Color("#d95763"),
	FloorPlan.RoomType.TREASURE: Color("#fbf236"),
	FloorPlan.RoomType.SHOP: Color("#99e550"),
	FloorPlan.RoomType.EXIT: Color("#cc99ff"),
	FloorPlan.RoomType.BOSS: Color("#ac3232"),
	FloorPlan.RoomType.VAULT: Color("#fbb954"),
	FloorPlan.RoomType.CLAW_MACHINE: Color("#d77bba"),
	FloorPlan.RoomType.BREAK_ROOM: Color("#639bff"),
}
const UNCLEARED_DIM: float = 0.45
const BACKGROUND := Color(0, 0, 0, 0.45)
const LINK_COLOR := Color(1, 1, 1, 0.35)

var director: RoomDirector
var visited: Dictionary = {}
## rooms a Rubber Duck shows before you find them
const DUCK_ROOMS: Array = [FloorPlan.RoomType.ELITE, FloorPlan.RoomType.VAULT, FloorPlan.RoomType.SHOP]
var plan: FloorPlan
## pixels per tile, worked out so the whole floor fits
var scale_factor: float = 1.0
var origin: Vector2

func _ready() -> void:
	custom_minimum_size = MAP_SIZE
	size = MAP_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if director == null or director.plan == null: return
	if director.plan != plan:
		set_plan(director.plan)
	for player in PlayerRegistry.players:
		if !is_instance_valid(player): continue
		var room: FloorPlan.Room = director.get_room_at(player.global_position)
		if room != null:
			visited[room.id] = true
	queue_redraw()

func set_plan(_plan: FloorPlan) -> void:
	plan = _plan
	visited.clear()
	var bounds: Rect2i = plan.get_bounds()
	var space: Vector2 = MAP_SIZE - Vector2.ONE * PADDING * 2.0
	scale_factor = minf(space.x / bounds.size.x, space.y / bounds.size.y)
	# centre the floor in the box
	origin = Vector2.ONE * PADDING + (space - Vector2(bounds.size) * scale_factor) / 2.0 - Vector2(bounds.position) * scale_factor

func to_map(tile: Vector2) -> Vector2:
	return origin + tile * scale_factor

## visited rooms and the ones a corridor from them leads to
func is_known(room: FloorPlan.Room) -> bool:
	if visited.has(room.id) or PlayerRegistry.any_player_has(&"reveal_map"): return true
	if DUCK_ROOMS.has(room.type) and PlayerRegistry.any_player_has(&"rubber_duck"): return true
	return room.links.any(func(id): return visited.has(id))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), BACKGROUND)
	if plan == null: return
	for room in plan.rooms:
		for id in room.links:
			if id > room.id and (visited.has(room.id) or visited.has(id)):
				draw_line(to_map(Vector2(room.get_center())), to_map(Vector2(plan.rooms[id].get_center())), LINK_COLOR, 2.0)
	var current: FloorPlan.Room = null
	if !PlayerRegistry.players.is_empty() and is_instance_valid(PlayerRegistry.players[0]):
		current = director.get_room_at(PlayerRegistry.players[0].global_position)
	for room in plan.rooms:
		if !is_known(room): continue
		var rect := Rect2(to_map(Vector2(room.rect.position)), Vector2(room.rect.size) * scale_factor)
		var color: Color = ROOM_COLOR[room.type]
		if visited.has(room.id):
			var fill: Color = color if director.is_cleared(room) else color.darkened(UNCLEARED_DIM)
			draw_rect(rect, fill)
		else:
			draw_rect(rect, color, false, 2.0)
		if room == current:
			draw_rect(rect.grow(2.0), Color.WHITE, false, 2.0)
	for player in PlayerRegistry.players:
		if is_instance_valid(player):
			var tile: Vector2 = player.global_position / SpawnPositions.TILE_SIZE
			draw_circle(to_map(tile), 3.0, Color.WHITE)
	var text: String = "ROOMS %d/%d" % [director.get_cleared_count(), director.get_fight_count()]
	if director.active_room != null:
		text = "LOCKED"
	draw_string(FONT, Vector2(0, MAP_SIZE.y + 34), text, HORIZONTAL_ALIGNMENT_RIGHT, MAP_SIZE.x, 32,
		Color("#f66") if director.active_room != null else Color.WHITE)
