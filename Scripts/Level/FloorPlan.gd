class_name FloorPlan extends RefCounted

## A generated floor: rooms on a coarse grid, joined by corridors into one
## connected graph with a few loops, every room given a role. The same seed
## and floor number always give the same plan.

enum RoomType {
	START,
	COMBAT,
	ELITE,
	TREASURE,
	SHOP,
	EXIT,
	BOSS,
	## sealed until someone brings a key; three good items inside
	VAULT,
	## pay coupons for a go at winning an item
	CLAW_MACHINE,
	## pick one: heal up, or rank up a trinket
	BREAK_ROOM,
}

enum Shape {
	RECT,
	PILLARS,
	CROSS,
	RING,
	CAVE,
	## rows of shelves like a shop floor, with gaps to cut through
	AISLES,
}

## tiles per coarse grid cell; every room fits in one cell with a margin
const CELL: int = 26
## solid wall kept around every room inside its cell, so corridors can only
## touch a room at its doors
const MARGIN: int = 3
## chance for two neighbouring rooms that aren't linked yet to get a corridor,
## which turns the tree into a map with loops
const LOOP_CHANCE: float = 0.25
const SHOP_CHANCE: float = 0.7
## chance for a floor (from floor 2) to hide a vault
const VAULT_CHANCE: float = 0.5
## chance for a floor (from floor 2) to have a claw machine or a break room
const SIDE_ROOM_CHANCE: float = 0.6
const SIDE_ROOMS: Array[RoomType] = [RoomType.CLAW_MACHINE, RoomType.BREAK_ROOM]
## chance for a fight room (from floor 2) to get a spike pattern
const SPIKE_CHANCE: float = 0.4

enum SpikePattern {
	STRIPE,
	CORNERS,
	RING,
	CHECKER,
}
const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

## room sizes in tiles: [min width, max width, min height, max height]
const ROOM_SIZE: Dictionary = {
	RoomType.START: [9, 9, 9, 9],
	RoomType.COMBAT: [11, 17, 9, 14],
	RoomType.ELITE: [13, 17, 11, 14],
	RoomType.TREASURE: [7, 7, 7, 7],
	RoomType.SHOP: [11, 11, 7, 7],
	RoomType.EXIT: [11, 15, 10, 13],
	RoomType.BOSS: [19, 19, 16, 17],
	RoomType.VAULT: [7, 7, 7, 7],
	RoomType.CLAW_MACHINE: [9, 9, 7, 7],
	RoomType.BREAK_ROOM: [9, 9, 7, 7],
}

class Room:
	var id: int
	var type: RoomType = RoomType.COMBAT
	var shape: Shape = Shape.RECT
	## position on the coarse grid
	var cell: Vector2i
	## tile bounds; every floor tile of the room is inside
	var rect: Rect2i
	var tiles: Dictionary = {}
	## ids of rooms a corridor leads to
	var links: Array[int] = []
	## corridor tiles right outside the room, walled up while it's locked
	var doors: Array[Vector2i] = []
	## corridor steps from the start room
	var depth: int = 0
	## spike trap tiles, only ever in fight rooms
	var spikes: Array[Vector2i] = []
	## the middle and the paths from it to every door; never get spikes
	var safe_tiles: Dictionary = {}

	func get_center() -> Vector2i:
		return rect.position + rect.size / 2

	func has_tile(tile: Vector2i) -> bool:
		return tiles.has(tile)

	## the room's own floor plus the strip of tiles at its edge
	func contains(tile: Vector2i) -> bool:
		return rect.has_point(tile)

	func is_fight() -> bool:
		return type in [RoomType.COMBAT, RoomType.ELITE, RoomType.EXIT, RoomType.BOSS]

var seed: int
var floor_number: int
var rng := RandomNumberGenerator.new()
var rooms: Array[Room] = []
## every walkable tile
var tiles: Dictionary = {}
## coarse cell -> room
var cells: Dictionary = {}
var start_room: Room
var exit_room: Room

static func generate(_seed: int, _floor_number: int, is_boss_floor: bool = false) -> FloorPlan:
	var plan := FloorPlan.new()
	plan.seed = _seed
	plan.floor_number = _floor_number
	plan.rng.seed = _seed
	plan.place_rooms(get_room_count(_floor_number))
	plan.add_loops()
	plan.measure_depths()
	plan.assign_types(is_boss_floor)
	for room in plan.rooms:
		plan.shape_room(room)
	plan.dig_corridors()
	for room in plan.rooms:
		plan.add_spikes(room)
		for tile in room.tiles:
			plan.tiles[tile] = true
	return plan

## 6 rooms on floor 1, one more per floor up to 10, so late floors don't drag
static func get_room_count(_floor_number: int) -> int:
	return clampi(5 + _floor_number, 6, 10)

#region Graph
func place_rooms(count: int) -> void:
	add_room(Vector2i.ZERO)
	var attempts: int = 0
	while rooms.size() < count and attempts < 1000:
		attempts += 1
		var from: Room = rooms[rng.randi_range(0, rooms.size() - 1)]
		var cell: Vector2i = from.cell + DIRECTIONS[rng.randi_range(0, 3)]
		if cells.has(cell): continue
		link(from, add_room(cell))
	start_room = rooms[0]

func add_room(cell: Vector2i) -> Room:
	var room := Room.new()
	room.id = rooms.size()
	room.cell = cell
	rooms.append(room)
	cells[cell] = room
	return room

func link(a: Room, b: Room) -> void:
	if a.links.has(b.id): return
	a.links.append(b.id)
	b.links.append(a.id)

func add_loops() -> void:
	for room in rooms:
		for direction in [Vector2i.RIGHT, Vector2i.DOWN]:
			var other: Room = cells.get(room.cell + direction)
			if other != null and !room.links.has(other.id) and rng.randf() < LOOP_CHANCE:
				link(room, other)

## breadth-first steps from the start room
func measure_depths() -> void:
	for room in rooms:
		room.depth = -1
	start_room.depth = 0
	var queue: Array[Room] = [start_room]
	while !queue.is_empty():
		var room: Room = queue.pop_front()
		for id in room.links:
			if rooms[id].depth < 0:
				rooms[id].depth = room.depth + 1
				queue.append(rooms[id])

## exit is the furthest room; treasure and shop like quiet dead ends
func assign_types(is_boss_floor: bool) -> void:
	for room in rooms:
		room.type = RoomType.COMBAT
	start_room.type = RoomType.START
	var furthest: Array[Room] = rooms.duplicate()
	furthest.sort_custom(func(a: Room, b: Room): return a.depth > b.depth)
	exit_room = furthest[0]
	exit_room.type = RoomType.BOSS if is_boss_floor else RoomType.EXIT
	var free_rooms: Array[Room] = rooms.filter(func(r: Room): return r.type == RoomType.COMBAT)
	# dead ends first, then the rest, deepest first
	free_rooms.sort_custom(func(a: Room, b: Room):
		if (a.links.size() == 1) != (b.links.size() == 1):
			return a.links.size() == 1
		return a.depth > b.depth)
	if !free_rooms.is_empty():
		free_rooms.pop_front().type = RoomType.TREASURE
	if floor_number >= 2 and !free_rooms.is_empty() and rng.randf() < SHOP_CHANCE:
		free_rooms.pop_front().type = RoomType.SHOP
	# only ever a dead end: a sealed room in the middle of the map could cut
	# the way to the exit off for anyone without a key
	if floor_number >= 2 and free_rooms.size() >= 2 and free_rooms[0].links.size() == 1 and rng.randf() < VAULT_CHANCE:
		free_rooms.pop_front().type = RoomType.VAULT
	# keeps at least two rooms to fight in
	if floor_number >= 2 and free_rooms.size() >= 3 and rng.randf() < SIDE_ROOM_CHANCE:
		free_rooms.pop_front().type = SIDE_ROOMS[rng.randi_range(0, SIDE_ROOMS.size() - 1)]
	if floor_number >= 2:
		var deep: Array[Room] = free_rooms.filter(func(r: Room): return r.depth >= 2)
		if !deep.is_empty() and free_rooms.size() >= 2:
			deep[rng.randi_range(0, deep.size() - 1)].type = RoomType.ELITE
#endregion

#region Rooms
func shape_room(room: Room) -> void:
	var limits: Array = ROOM_SIZE[room.type]
	var size := Vector2i(rng.randi_range(limits[0], limits[1]), rng.randi_range(limits[2], limits[3]))
	var origin: Vector2i = room.cell * CELL
	var offset := Vector2i(rng.randi_range(MARGIN, CELL - size.x - MARGIN), rng.randi_range(MARGIN, CELL - size.y - MARGIN))
	room.rect = Rect2i(origin + offset, size)
	room.shape = pick_shape(room)
	match room.shape:
		Shape.PILLARS:
			carve_rect(room)
			for x in range(room.rect.position.x + 3, room.rect.end.x - 4, 4):
				for y in range(room.rect.position.y + 3, room.rect.end.y - 4, 4):
					for p in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
						room.tiles.erase(Vector2i(x, y) + p)
		Shape.CROSS:
			var corner := Vector2i(size.x / 3, size.y / 3)
			for x in size.x:
				for y in size.y:
					var in_corner_x: bool = x < corner.x or x >= size.x - corner.x
					var in_corner_y: bool = y < corner.y or y >= size.y - corner.y
					if !(in_corner_x and in_corner_y):
						room.tiles[room.rect.position + Vector2i(x, y)] = true
		Shape.RING:
			carve_rect(room)
			for x in range(room.rect.position.x + 4, room.rect.end.x - 4):
				for y in range(room.rect.position.y + 4, room.rect.end.y - 4):
					room.tiles.erase(Vector2i(x, y))
		Shape.CAVE:
			carve_cave(room)
		Shape.AISLES:
			carve_rect(room)
			carve_aisles(room)
		_:
			carve_rect(room)
	# the middle is always open: spawn point, portal, pedestals
	var center: Vector2i = room.get_center()
	for x in range(-1, 2):
		for y in range(-1, 2):
			room.tiles[center + Vector2i(x, y)] = true
			room.safe_tiles[center + Vector2i(x, y)] = true

func pick_shape(room: Room) -> Shape:
	match room.type:
		RoomType.BOSS:
			return Shape.PILLARS if rng.randf() < 0.5 else Shape.RECT
		RoomType.COMBAT, RoomType.ELITE:
			var shapes: Array = [Shape.RECT, Shape.PILLARS, Shape.CROSS, Shape.RING, Shape.CAVE, Shape.AISLES]
			var shape: Shape = shapes[rng.randi_range(0, shapes.size() - 1)]
			# a ring needs room for its middle wall
			if shape == Shape.RING and (room.rect.size.x < 11 or room.rect.size.y < 10):
				return Shape.PILLARS
			return shape
	return Shape.RECT

## shelf rows every third line along the room's long side, leaving a
## walkway at both ends and a gap in the middle
func carve_aisles(room: Room) -> void:
	var across_x: bool = room.rect.size.x >= room.rect.size.y
	var length: int = room.rect.size.x if across_x else room.rect.size.y
	var depth: int = room.rect.size.y if across_x else room.rect.size.x
	var middle: int = length / 2
	for row in range(2, depth - 2, 3):
		for along in range(2, length - 2):
			if absi(along - middle) <= 1: continue
			var offset := Vector2i(along, row) if across_x else Vector2i(row, along)
			room.tiles.erase(room.rect.position + offset)

func carve_rect(room: Room) -> void:
	for x in range(room.rect.position.x, room.rect.end.x):
		for y in range(room.rect.position.y, room.rect.end.y):
			room.tiles[Vector2i(x, y)] = true

## a few drunk walks from the middle, kept inside the room, then widened
func carve_cave(room: Room) -> void:
	var center: Vector2i = room.get_center()
	var steps: int = room.rect.size.x * room.rect.size.y / 3
	for walk in 4:
		var position: Vector2i = center
		for step in steps:
			room.tiles[position] = true
			var next: Vector2i = position + DIRECTIONS[rng.randi_range(0, 3)]
			if room.rect.grow(-1).has_point(next):
				position = next
	# fill single-tile gaps so the cave isn't all needle-thin passages
	var widened: Dictionary = room.tiles.duplicate()
	for tile in room.tiles:
		for offset in [Vector2i.RIGHT, Vector2i.DOWN]:
			if room.rect.has_point(tile + offset):
				widened[tile + offset] = true
	room.tiles = widened
#endregion

#region Corridors
func dig_corridors() -> void:
	for room in rooms:
		for id in room.links:
			if id > room.id:
				dig_corridor(room, rooms[id])

## 3-wide corridor from a's edge to b's, bending once in the gap between them
func dig_corridor(a: Room, b: Room) -> void:
	var direction: Vector2i = b.cell - a.cell
	if direction.x < 0 or direction.y < 0:
		dig_corridor(b, a)
		return
	var horizontal: bool = direction.x != 0
	var axis: int = 0 if horizontal else 1
	var side: int = 1 - axis
	# where the corridor meets each room, on the axis across the corridor
	var a_line: int = a.get_center()[side]
	var b_line: int = b.get_center()[side]
	var a_edge: int = a.rect.end[axis]
	var b_edge: int = b.rect.position[axis] - 1
	# the bend stays two tiles clear of both rooms so the 3-wide corridor
	# never runs along a room's wall
	var bend: int = rng.randi_range(a_edge + 2, maxi(b_edge - 2, a_edge + 2))
	var path: Array[Vector2i] = []
	for along in range(a_edge, bend + 1):
		path.append(make_tile(axis, along, a_line))
	for across in range(mini(a_line, b_line), maxi(a_line, b_line) + 1):
		path.append(make_tile(axis, bend, across))
	for along in range(bend, b_edge + 1):
		path.append(make_tile(axis, along, b_line))
	for tile in path:
		for x in range(-1, 2):
			for y in range(-1, 2):
				tiles[tile + Vector2i(x, y)] = true
	for offset in range(-1, 2):
		a.doors.append(make_tile(axis, a_edge, a_line + offset))
		b.doors.append(make_tile(axis, b_edge, b_line + offset))
	# open a 3-wide way from each room's middle to its door
	open_path(a, axis, a.get_center()[axis], a_edge - 1, a_line)
	open_path(b, axis, b.rect.position[axis], b.get_center()[axis], b_line)

static func make_tile(axis: int, along: int, across: int) -> Vector2i:
	return Vector2i(along, across) if axis == 0 else Vector2i(across, along)

func open_path(room: Room, axis: int, from: int, to: int, line: int) -> void:
	for along in range(mini(from, to), maxi(from, to) + 1):
		for offset in range(-1, 2):
			room.tiles[make_tile(axis, along, line + offset)] = true
			room.safe_tiles[make_tile(axis, along, line + offset)] = true
#endregion

#region Hazards
## a spike pattern on some fight rooms; never on the safe paths, so you can
## always walk from any door to the middle without touching one
func add_spikes(room: Room) -> void:
	if floor_number < 2 or !(room.type in [RoomType.COMBAT, RoomType.ELITE]): return
	if rng.randf() >= SPIKE_CHANCE: return
	var center: Vector2i = room.get_center()
	var pattern: SpikePattern = rng.randi_range(0, SpikePattern.size() - 1) as SpikePattern
	var candidates: Array[Vector2i] = []
	for tile in room.tiles:
		var offset: Vector2i = tile - center
		var ring: int = maxi(absi(offset.x), absi(offset.y))
		match pattern:
			SpikePattern.STRIPE:
				if absi(offset.y) == 3: candidates.append(tile)
			SpikePattern.CORNERS:
				var from_edge := Vector2i(mini(tile.x - room.rect.position.x, room.rect.end.x - 1 - tile.x),
					mini(tile.y - room.rect.position.y, room.rect.end.y - 1 - tile.y))
				if from_edge.x <= 2 and from_edge.y <= 2: candidates.append(tile)
			SpikePattern.RING:
				if ring == 3: candidates.append(tile)
			SpikePattern.CHECKER:
				if ring >= 2 and (tile.x + tile.y) % 3 == 0: candidates.append(tile)
	for tile in candidates:
		if !room.safe_tiles.has(tile):
			room.spikes.append(tile)
#endregion

## the room a tile belongs to, null for corridors and walls
func get_room_at(tile: Vector2i) -> Room:
	var room: Room = cells.get(Vector2i(floori(float(tile.x) / CELL), floori(float(tile.y) / CELL)))
	return room if room != null and room.contains(tile) else null

func get_rooms_of_type(type: RoomType) -> Array[Room]:
	return rooms.filter(func(r: Room): return r.type == type)

func get_bounds() -> Rect2i:
	var bounds := Rect2i(start_room.rect)
	for room in rooms:
		bounds = bounds.merge(room.rect)
	return bounds
