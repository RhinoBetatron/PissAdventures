class_name UpgradeUI extends CanvasLayer

## Level-up flow: every player in turn picks one of three items, then places
## it in their backpack. Also opens backpacks for weapon pickups and when a
## player presses Tab / Select.

const GROUP: StringName = &"inventory_flow"

@export var rerolls_per_run: int = 2
## coupon price of a reroll once the free ones are used, rises each purchase
@export var reroll_base_cost: int = 10
@export var reroll_cost_increase: int = 5

var reroll_cost: int

var is_paused = false
var rerolls_left: int
var reroll_button: Button
var header_label: Label
var backpack_ui: BackpackUI
## players still to pick an item this level-up
var queue: Array[Player] = []
var current_player: Player

## rolls new cards
signal on_pause

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

func _ready() -> void:
	add_to_group(GROUP)
	# above the floor banner and boss bar, below the backpack screen
	layer = 12
	# also listens for the backpack key while the game is running
	process_mode = Node.PROCESS_MODE_ALWAYS
	rerolls_per_run += SaveData.get_bonus_rerolls()
	rerolls_left = rerolls_per_run
	reroll_cost = reroll_base_cost
	reroll_button = Button.new()
	reroll_button.add_theme_font_override("font", FONT)
	reroll_button.add_theme_font_size_override("font_size", 64)
	reroll_button.anchor_left = 0.5
	reroll_button.anchor_right = 0.5
	reroll_button.anchor_top = 1.0
	reroll_button.anchor_bottom = 1.0
	reroll_button.offset_left = -200.0
	reroll_button.offset_right = 200.0
	reroll_button.offset_top = -125.0
	reroll_button.offset_bottom = -35.0
	reroll_button.pressed.connect(reroll)
	$Control.add_child(reroll_button)
	header_label = Label.new()
	header_label.label_settings = LabelSettings.new()
	header_label.label_settings.font = FONT
	header_label.label_settings.font_size = 56
	header_label.label_settings.outline_size = 8
	header_label.label_settings.outline_color = Color.BLACK
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_label.anchor_right = 1.0
	header_label.offset_top = 50.0
	$Control.add_child(header_label)
	for card in get_cards():
		card.chosen.connect(_on_card_chosen)
		on_pause.connect(card._on_upgrade_canvas_on_pause)
	backpack_ui = BackpackUI.new()
	add_sibling.call_deferred(backpack_ui)
	update_reroll_button()

func get_cards() -> Array:
	return $Control/ColorRect/UpgradeContainer.get_children().filter(func(c): return c is UpgradeSelectionUIContainer)

func _on_experience_hook_lvl_up() -> void:
	for player in PlayerRegistry.players:
		if is_instance_valid(player) and !queue.has(player) and player != current_player:
			queue.append(player)
	if !is_paused:
		Audio.play(&"level_up")
		set_paused(true)
		next_player()

func set_paused(value: bool) -> void:
	is_paused = value
	get_tree().paused = value

## shows the cards for the next player in the queue, or resumes the run
func next_player() -> void:
	current_player = null
	while !queue.is_empty() and current_player == null:
		var player: Player = queue.pop_front()
		if is_instance_valid(player):
			current_player = player
	if current_player == null:
		hide()
		set_paused(false)
		return
	var index: int = PlayerRegistry.players.find(current_player) + 1
	header_label.text = "LEVEL UP!  P%d PICKS AN ITEM" % index
	update_reroll_button()
	show()
	on_pause.emit()
	# lets gamepad players pick with the d-pad / stick and A
	get_cards()[0].button.grab_focus()

func _on_card_chosen(item: InventoryItem) -> void:
	if current_player == null: return
	RunState.items_found += 1
	SaveData.mark_seen("item:" + item.data.id)
	if current_player.use_instant_item(item):
		hide()
		next_player()
		return
	hide()
	backpack_ui.open(current_player, item)
	await backpack_ui.closed
	next_player()

## opens a player's backpack outside of a level-up to pack found items
func open_backpack(player: Player) -> void:
	if is_paused or !is_instance_valid(player): return
	set_paused(true)
	backpack_ui.open(player)
	await backpack_ui.closed
	set_paused(false)

## the backpack of whoever plays with keyboard and mouse, else player 1
func open_keyboard_backpack() -> void:
	for player in PlayerRegistry.players:
		if is_instance_valid(player) and player.controller.device == -1:
			open_backpack(player)
			return
	if !PlayerRegistry.players.is_empty():
		open_backpack(PlayerRegistry.players[0])

func _unhandled_input(event: InputEvent) -> void:
	if is_paused or LoadingManager.is_loading: return
	var device: int = -2
	if BackpackUI.is_key(event, [KEY_TAB, KEY_I]):
		device = -1
	elif BackpackUI.is_joy_button(event, [JOY_BUTTON_BACK]):
		device = event.device
	if device == -2: return
	for player in PlayerRegistry.players:
		if is_instance_valid(player) and player.controller.device == device and player.backpack != null:
			get_viewport().set_input_as_handled()
			open_backpack(player)
			return

## rolls new upgrade cards, limited per run
func reroll() -> void:
	if !is_paused or !visible: return
	if rerolls_left <= 0:
		buy_reroll()
		return
	rerolls_left -= 1
	on_pause.emit()
	update_reroll_button()

## once the free rerolls are gone, more can be bought with coupons
func buy_reroll() -> void:
	if !is_paused or rerolls_left > 0: return
	if !RunState.spend_coupons(reroll_cost): return
	reroll_cost += reroll_cost_increase
	on_pause.emit()
	update_reroll_button()

func update_reroll_button() -> void:
	if rerolls_left > 0:
		reroll_button.text = "REROLL (%d)" % rerolls_left
		reroll_button.disabled = false
	else:
		reroll_button.text = "REROLL (%d COUPONS)" % reroll_cost
		reroll_button.disabled = RunState.coupons < reroll_cost
