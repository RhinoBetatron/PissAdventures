class_name Backpack extends RefCounted

## A player's grid inventory. Items cover cells; trinkets boost the weapons
## (and other trinkets) they reach, so arranging the backpack is the build.
## Pure logic with no nodes, so the rules are easy to test.

const NO_CELL := Vector2i(-1, -1)

var width: int
var height: int
var items: Array[InventoryItem] = []

signal changed

## what compute() hands back: modifier totals per weapon and for the player
class Result:
	var weapon_mods: Dictionary = {}
	var player_mods := StatSum.new()

	func get_weapon_mods(weapon: InventoryItem) -> StatSum:
		return weapon_mods.get(weapon, StatSum.new())

## Fanny Packs can add this many rows on top of the starting size
const MAX_EXTRA_ROWS: int = 2

var base_height: int

func _init(_width: int = 5, _height: int = 4) -> void:
	width = _width
	height = _height
	base_height = _height

func get_max_height() -> int:
	return base_height + MAX_EXTRA_ROWS

#region Placement
func is_inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height

func item_at(c: Vector2i) -> InventoryItem:
	for item in items:
		if item.get_cells().has(c):
			return item
	return null

## items other than `item` that it would cover if its top-left were at `at`
func get_overlapping(item: InventoryItem, at: Vector2i) -> Array[InventoryItem]:
	var result: Array[InventoryItem] = []
	for c in item.get_cells(at):
		var other: InventoryItem = item_at(c)
		if other != null and other != item and !result.has(other):
			result.append(other)
	return result

func fits_inside(item: InventoryItem, at: Vector2i) -> bool:
	return item.get_cells(at).all(func(c): return is_inside(c))

func can_place(item: InventoryItem, at: Vector2i) -> bool:
	return fits_inside(item, at) and get_overlapping(item, at).is_empty()

func place(item: InventoryItem, at: Vector2i) -> bool:
	if !can_place(item, at): return false
	item.cell = at
	if !items.has(item):
		items.append(item)
	changed.emit()
	return true

func remove(item: InventoryItem) -> void:
	if items.has(item):
		items.erase(item)
		changed.emit()

## first free spot for the item, trying each rotation; NO_CELL if it won't fit
func find_free_spot(item: InventoryItem) -> Vector2i:
	for turn in 4:
		for y in height:
			for x in width:
				if can_place(item, Vector2i(x, y)):
					return Vector2i(x, y)
		item.rotate()
	return NO_CELL

## free spot touching `anchor`, preferring its row and right-hand side,
## falling back to anywhere
func find_spot_next_to(item: InventoryItem, anchor: InventoryItem) -> Vector2i:
	var best: Vector2i = NO_CELL
	var best_score: int = 0
	var right_edge: int = anchor.cell.x + anchor.get_size().x
	for y in height:
		for x in width:
			var at := Vector2i(x, y)
			if !can_place(item, at): continue
			item.cell = at
			if !are_adjacent(item, anchor): continue
			var score: int = absi(y - anchor.cell.y) * 10 + absi(x - right_edge)
			if best == NO_CELL or score < best_score:
				best = at
				best_score = score
	return best if best != NO_CELL else find_free_spot(item)

func auto_place(item: InventoryItem) -> bool:
	var at: Vector2i = find_free_spot(item)
	return at != NO_CELL and place(item, at)

## an item already in the backpack that `item` can merge into
func find_merge_target(item: InventoryItem) -> InventoryItem:
	for other in items:
		if other.can_merge(item):
			return other
	return null

func get_weapons() -> Array[InventoryItem]:
	return items.filter(func(i: InventoryItem): return i.is_weapon())
#endregion

#region Reach
func are_adjacent(a: InventoryItem, b: InventoryItem) -> bool:
	var b_cells: Array[Vector2i] = b.get_cells()
	for c in a.get_cells():
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if b_cells.has(c + offset):
				return true
	return false

func get_neighbors(item: InventoryItem) -> Array[InventoryItem]:
	return items.filter(func(other): return other != item and are_adjacent(item, other))

func touches_corner(item: InventoryItem) -> bool:
	var corners: Array = [Vector2i(0, 0), Vector2i(width - 1, 0), Vector2i(0, height - 1), Vector2i(width - 1, height - 1)]
	return item.get_cells().any(func(c): return corners.has(c))

func shares_row(a: InventoryItem, b: InventoryItem) -> bool:
	var rows: Array = a.get_cells().map(func(c): return c.y)
	return b.get_cells().any(func(c): return rows.has(c.y))

func shares_column(a: InventoryItem, b: InventoryItem) -> bool:
	var columns: Array = a.get_cells().map(func(c): return c.x)
	return b.get_cells().any(func(c): return columns.has(c.x))

## every item the trinket's target area covers, whatever its stats
func get_reach(item: InventoryItem) -> Array[InventoryItem]:
	var others: Array[InventoryItem] = items.filter(func(other): return other != item)
	match item.data.target:
		ItemData.Target.ADJACENT:
			return get_neighbors(item)
		ItemData.Target.ROW:
			return others.filter(func(other): return shares_row(item, other))
		ItemData.Target.COLUMN:
			return others.filter(func(other): return shares_column(item, other))
	return others

## how strongly the item's condition lets it work, 0 means switched off
func get_condition_factor(item: InventoryItem) -> float:
	match item.data.condition:
		ItemData.Condition.ISOLATED:
			return 1.0 if get_neighbors(item).is_empty() else 0.0
		ItemData.Condition.CORNER:
			return 1.0 if touches_corner(item) else 0.0
		ItemData.Condition.PER_NEIGHBOR:
			return float(get_neighbors(item).size())
		ItemData.Condition.FULL_ROW:
			return 1.0 if is_row_full(item) else 0.0
		ItemData.Condition.EDGE:
			return 1.0 if touches_edge(item) else 0.0
		ItemData.Condition.PER_EMPTY_NEIGHBOR:
			return float(get_empty_neighbor_cells(item).size())
	return 1.0

## every row the item sits in has no empty cells
func is_row_full(item: InventoryItem) -> bool:
	var rows: Dictionary = {}
	for c in item.get_cells():
		rows[c.y] = true
	for y in rows:
		for x in width:
			if item_at(Vector2i(x, y)) == null:
				return false
	return true

func touches_edge(item: InventoryItem) -> bool:
	return item.get_cells().any(func(c): return c.x == 0 or c.y == 0 or c.x == width - 1 or c.y == height - 1)

## empty cells inside the backpack that share a side with the item
func get_empty_neighbor_cells(item: InventoryItem) -> Array[Vector2i]:
	var cells: Array[Vector2i] = item.get_cells()
	var empty: Array[Vector2i] = []
	for c in cells:
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = c + offset
			if is_inside(next) and !cells.has(next) and !empty.has(next) and item_at(next) == null:
				empty.append(next)
	return empty

## the items a trinket actually changes: weapons for weapon stats,
## other trinkets for potency
func get_targets(item: InventoryItem) -> Array[InventoryItem]:
	if item.is_weapon(): return []
	var boosts_weapons: bool = item.data.has_weapon_stats()
	var boosts_items: bool = item.data.has_potency()
	return get_reach(item).filter(func(other: InventoryItem):
		return (other.is_weapon() and boosts_weapons) or (!other.is_weapon() and boosts_items))

## active trinkets whose effect lands on `target`
func get_sources(target: InventoryItem) -> Array[InventoryItem]:
	return items.filter(func(item: InventoryItem):
		return item != target and get_condition_factor(item) > 0.0 and get_targets(item).has(target))

## targets the item would have if it sat at `at`, for previews while dragging
func preview_targets(item: InventoryItem, at: Vector2i) -> Array[InventoryItem]:
	var was_inside: bool = items.has(item)
	var old_cell: Vector2i = item.cell
	item.cell = at
	if !was_inside:
		items.append(item)
	# a typed empty array: a plain [] here fails at runtime for switched-off items
	var result: Array[InventoryItem] = []
	if get_condition_factor(item) > 0.0:
		result = get_targets(item)
	if !was_inside:
		items.erase(item)
	item.cell = old_cell
	return result
#endregion

#region Sets
## size of the biggest group of touching items from the set
func get_set_count(set_id: StringName) -> int:
	var members: Array[InventoryItem] = items.filter(func(i: InventoryItem): return i.data.item_set == set_id)
	var best: int = 0
	var seen: Dictionary = {}
	for start in members:
		if seen.has(start): continue
		# flood fill through touching members
		var group: int = 0
		var open: Array[InventoryItem] = [start]
		seen[start] = true
		while !open.is_empty():
			var item: InventoryItem = open.pop_back()
			group += 1
			for other in members:
				if !seen.has(other) and are_adjacent(item, other):
					seen[other] = true
					open.append(other)
		best = maxi(best, group)
	return best

func get_active_sets() -> Array[StringName]:
	var active: Array[StringName] = []
	for set_id in ItemData.SET_NAME:
		if get_set_count(set_id) >= ItemData.SET_SIZE:
			active.append(set_id)
	return active
#endregion

#region Stats
## rarity times any boosts from potency trinkets reaching it. Potency
## trinkets don't boost each other's boosts, so there are no loops.
func get_potency(item: InventoryItem) -> float:
	var boost: float = 0.0
	for source in items:
		if source == item or !source.data.has_potency(): continue
		var factor: float = get_condition_factor(source)
		if factor <= 0.0 or !get_targets(source).has(item): continue
		for modifier in source.data.modifiers:
			if modifier.stat == StatModifier.Stat.POTENCY:
				boost += modifier.amount * source.get_multiplier() * factor
	return item.get_multiplier() * (1.0 + boost)

func compute() -> Result:
	var result := Result.new()
	for weapon in get_weapons():
		result.weapon_mods[weapon] = StatSum.new()
	for item in items:
		if item.is_weapon(): continue
		var factor: float = get_condition_factor(item)
		if factor <= 0.0: continue
		var strength: float = get_potency(item) * factor
		var targets: Array[InventoryItem] = get_targets(item)
		for modifier in item.data.modifiers:
			if modifier.is_player_stat():
				result.player_mods.add(modifier, strength)
			elif modifier.is_weapon_stat():
				for target in targets:
					if target.is_weapon():
						result.weapon_mods[target].add(modifier, strength)
	for set_id in get_active_sets():
		var bonus: StatModifier = ItemData.get_set_bonus(set_id)
		if bonus.is_player_stat():
			result.player_mods.add(bonus)
		else:
			for weapon in result.weapon_mods:
				result.weapon_mods[weapon].add(bonus)
	return result
#endregion
