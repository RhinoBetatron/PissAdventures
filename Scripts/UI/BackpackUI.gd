class_name BackpackUI extends CanvasLayer

## Full-screen backpack editor, shown while the game is paused. Move items
## around, rotate them, drop duplicates onto each other to merge them, pack
## found items from the row below, sell what you don't want, then close it
## to get back to the run.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const GRID_POSITION := Vector2(120, 220)
const INFO_POSITION := Vector2(1000, 220)
const CELL_SIZE: float = 104.0
## room for the grid plus the found items row above the controls text;
## Fanny Pack rows shrink the cells to fit
const MAX_GRID_HEIGHT: float = 690.0
const HINT_TEXT: String = "GREEN OUTLINE: WHAT IT BOOSTS     ORANGE OUTLINE: WHAT BOOSTS IT     FOUND ITEMS WAIT IN THE ROW BELOW\nMOVE: ARROWS / D-PAD / MOUSE     PICK UP / PLACE: ENTER / A / CLICK\nROTATE: R / Y / RIGHT CLICK     SELL HELD ITEM: X     DONE: ESC / B"

var player: Player
var backpack: Backpack
var held: InventoryItem
## where in the backpack the held item came from, NO_CELL for new or found items
var held_origin: Vector2i = Backpack.NO_CELL
var held_origin_rotation: int = 0
var cursor: Vector2i = Vector2i.ZERO

var grid: BackpackGridView
var title_label: Label
## more than 1 while opened from a shop's returns desk
var sell_multiplier: float = 1.0
var name_label: Label
var info_label: Label
var message_label: Label

signal closed

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var background := ColorRect.new()
	background.color = Color(0.08, 0.07, 0.1, 0.94)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	title_label = make_label(Vector2(120, 70), 64, Color("#ffd36b"))
	grid = BackpackGridView.new()
	grid.cell_size = CELL_SIZE
	grid.position = GRID_POSITION
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)
	name_label = make_label(INFO_POSITION, 48, Color.WHITE)
	info_label = make_label(INFO_POSITION + Vector2(0, 70), 32, Color("#ccc"))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_label.size = Vector2(800, 600)
	message_label = make_label(Vector2(120, 850), 40, Color("#9be35a"))
	var hint: Label = make_label(Vector2(120, 920), 28, Color("#888"))
	hint.text = HINT_TEXT
	hide()

func make_label(at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = font_size
	label.label_settings.font_color = color
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

## shows the backpack of `_player`, optionally with a new item in hand
func open(_player: Player, new_item: InventoryItem = null) -> void:
	player = _player
	backpack = player.backpack
	grid.cell_size = minf(CELL_SIZE, floorf((MAX_GRID_HEIGHT - BackpackGridView.STASH_GAP) / (backpack.height + 1)))
	grid.set_backpack(backpack, Player.STASH_SIZE)
	grid.stash = player.stash
	held = new_item
	held_origin = Backpack.NO_CELL
	cursor = Vector2i.ZERO
	if held != null:
		var spot: Vector2i = backpack.find_free_spot(held)
		cursor = spot if spot != Backpack.NO_CELL else Vector2i.ZERO
	message_label.text = ""
	show()
	refresh()

## puts the held item back (into the backpack or the found items) and closes
func try_close() -> bool:
	if held != null:
		if held_origin != Backpack.NO_CELL:
			held.rotation = held_origin_rotation
			backpack.place(held, held_origin)
			held = null
		elif held.is_weapon() and backpack.get_weapons().is_empty():
			# your last weapon can't be put away, it goes back in the backpack
			if !backpack.auto_place(held):
				show_message("MAKE ROOM FOR YOUR WEAPON FIRST", true)
				return false
			held = null
		elif player.add_to_stash(held):
			held = null
		else:
			show_message("NO ROOM LEFT: PLACE IT OR SELL IT (X)", true)
			return false
	hide()
	closed.emit()
	return true

func refresh() -> void:
	if backpack == null: return
	var index: int = PlayerRegistry.players.find(player) + 1
	title_label.text = "P%d  %s'S BACKPACK      %d COUPONS" % [index, player.character.name, RunState.coupons]
	if sell_multiplier > 1.0:
		title_label.text += "      RETURNS: SELL FOR x%d" % roundi(sell_multiplier)
	grid.cursor = cursor
	grid.held = held
	grid.focus = held if held != null else get_item_at_cursor()
	grid.queue_redraw()
	show_info(grid.focus)

func show_info(item: InventoryItem) -> void:
	if item == null:
		name_label.text = ""
		info_label.text = "Empty slot."
		return
	name_label.text = item.get_display_name()
	name_label.label_settings.font_color = ItemData.RARITY_HIGHLIGHT[item.rarity].lightened(0.3)
	var lines: PackedStringArray = []
	if item.is_weapon():
		var weapon: Weapon = player.weapon_manager.get_weapon(item)
		var stats: WeaponStats = weapon.stats if weapon != null else WeaponStats.build(item.level, StatSum.new())
		lines.append_array(stats.describe())
		var sources: Array = backpack.get_sources(item).map(func(s: InventoryItem): return s.data.name) if backpack.items.has(item) else []
		if !sources.is_empty():
			lines.append("")
			lines.append("Boosted by: " + ", ".join(sources))
	else:
		var multiplier: float = backpack.get_potency(item) if backpack.items.has(item) else item.get_multiplier()
		var rarity_for_text: ItemData.Rarity = item.rarity
		lines.append(item.data.get_description(rarity_for_text))
		if backpack.items.has(item) and !is_equal_approx(multiplier, item.get_multiplier()):
			lines.append("Boosted to %d%% strength." % roundi(multiplier / item.get_multiplier() * 100.0))
		if backpack.items.has(item) and backpack.get_condition_factor(item) <= 0.0:
			lines.append("INACTIVE")
		var set_id: StringName = item.data.item_set
		if set_id != &"" and backpack.items.has(item):
			var count: int = backpack.get_set_count(set_id)
			if count >= ItemData.SET_SIZE:
				lines.append("%s SET ACTIVE" % ItemData.SET_NAME[set_id])
			else:
				lines.append("%s set: %d/%d touching" % [ItemData.SET_NAME[set_id].capitalize(), count, ItemData.SET_SIZE])
		if item.stored_coupons > 0:
			lines.append("Saved up: %d coupons." % item.stored_coupons)
	lines.append("")
	lines.append("Sells for %d coupons." % get_sell_value(item))
	info_label.text = "\n".join(lines)

func show_message(text: String, is_warning: bool = false) -> void:
	message_label.text = text
	if is_warning:
		Audio.play(&"deny")
	message_label.label_settings.font_color = Color("#f66") if is_warning else Color("#9be35a")

func get_item_at_cursor() -> InventoryItem:
	if grid.is_stash_cell(cursor):
		return player.stash[cursor.x] if cursor.x < player.stash.size() else null
	return backpack.item_at(cursor)

#region Actions
## pick up, place, swap or merge at the cursor
func interact() -> void:
	if grid.is_stash_cell(cursor):
		interact_with_stash()
		return
	if held == null:
		var item: InventoryItem = backpack.item_at(cursor)
		if item != null and RunState.floor_event == FloorEvent.Type.STOCKTAKE:
			show_message("STOCKTAKE: NOTHING MOVES THIS FLOOR", true)
			return
		if item != null:
			held = item
			held_origin = item.cell
			held_origin_rotation = item.rotation
			backpack.remove(item)
			Audio.play(&"backpack_rotate")
		refresh()
		return
	var overlapping: Array[InventoryItem] = backpack.get_overlapping(held, cursor)
	if overlapping.size() == 1 and overlapping[0].can_merge(held):
		var target: InventoryItem = overlapping[0]
		target.merge(held)
		held = null
		backpack.changed.emit()
		show_message("MERGED INTO %s" % target.get_display_name())
		Audio.play(&"item_pickup")
	elif backpack.can_place(held, cursor):
		backpack.place(held, cursor)
		Audio.play(&"backpack_place")
		held = null
		message_label.text = ""
	elif overlapping.size() == 1 and backpack.fits_inside(held, cursor) and RunState.floor_event == FloorEvent.Type.STOCKTAKE:
		show_message("STOCKTAKE: NOTHING MOVES THIS FLOOR", true)
	elif overlapping.size() == 1 and backpack.fits_inside(held, cursor):
		swap(overlapping[0])
	else:
		show_message("DOESN'T FIT THERE", true)
	refresh()

## takes a found item into your hand, or puts the held one down in the row
func interact_with_stash() -> void:
	if held == null:
		if cursor.x < player.stash.size():
			held = player.stash[cursor.x]
			held_origin = Backpack.NO_CELL
			player.take_from_stash(held)
		refresh()
		return
	if held.is_weapon() and backpack.get_weapons().is_empty():
		show_message("YOU NEED AT LEAST ONE WEAPON", true)
	elif player.add_to_stash(held, cursor.x):
		held = null
		message_label.text = ""
	else:
		show_message("NO ROOM LEFT IN FOUND ITEMS", true)
	refresh()

## puts the held item down and picks up the one it lands on
func swap(other: InventoryItem) -> void:
	backpack.remove(other)
	if !backpack.can_place(held, cursor):
		backpack.place(other, other.cell)
		show_message("DOESN'T FIT THERE", true)
		return
	backpack.place(held, cursor)
	held = other
	held_origin = Backpack.NO_CELL

func rotate_held() -> void:
	if held == null: return
	held.rotate()
	Audio.play(&"backpack_rotate")
	refresh()

func get_sell_value(item: InventoryItem) -> int:
	return roundi(item.get_sell_value() * sell_multiplier)

func sell_held() -> void:
	if held == null:
		show_message("PICK SOMETHING UP TO SELL IT", true)
		return
	if held.is_weapon() and backpack.get_weapons().is_empty():
		show_message("YOU NEED AT LEAST ONE WEAPON", true)
		return
	var value: int = get_sell_value(held)
	RunState.add_coupons(value)
	Audio.play(&"buy")
	show_message("SOLD %s FOR %d COUPONS" % [held.data.name, value])
	held = null
	# selling can remove a weapon that was in the backpack before it was picked up
	backpack.changed.emit()
	refresh()

## moves within the backpack and down into the found items row
func move_cursor(direction: Vector2i) -> void:
	var next: Vector2i = cursor + direction
	if direction == Vector2i.DOWN and next.y == backpack.height:
		next.x = mini(next.x, Player.STASH_SIZE - 1)
	elif direction == Vector2i.UP and grid.is_stash_cell(cursor):
		next.x = mini(next.x, backpack.width - 1)
	if backpack.is_inside(next) or grid.is_stash_cell(next):
		cursor = next
		refresh()
#endregion

func _input(event: InputEvent) -> void:
	if !visible: return
	var handled: bool = true
	if event is InputEventMouseMotion:
		var c: Vector2i = grid.cell_at(grid.get_local_mouse_position())
		if c != Backpack.NO_CELL and c != cursor:
			cursor = c
			refresh()
		handled = false
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and grid.cell_at(grid.get_local_mouse_position()) != Backpack.NO_CELL:
			interact()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			rotate_held()
	elif event.is_action_pressed("ui_left"):
		move_cursor(Vector2i.LEFT)
	elif event.is_action_pressed("ui_right"):
		move_cursor(Vector2i.RIGHT)
	elif event.is_action_pressed("ui_up"):
		move_cursor(Vector2i.UP)
	elif event.is_action_pressed("ui_down"):
		move_cursor(Vector2i.DOWN)
	elif is_key(event, [KEY_R]) or is_joy_button(event, [JOY_BUTTON_Y]):
		rotate_held()
	elif is_key(event, [KEY_X, KEY_DELETE, KEY_BACKSPACE]) or is_joy_button(event, [JOY_BUTTON_X]):
		sell_held()
	elif is_key(event, [KEY_ESCAPE, KEY_TAB, KEY_I]) or is_joy_button(event, [JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK]):
		try_close()
	elif event.is_action_pressed("ui_accept"):
		interact()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()

static func is_key(event: InputEvent, keys: Array) -> bool:
	return event is InputEventKey and event.pressed and !event.echo and keys.has(event.keycode)

static func is_joy_button(event: InputEvent, buttons: Array) -> bool:
	return event is InputEventJoypadButton and event.pressed and buttons.has(event.button_index)
