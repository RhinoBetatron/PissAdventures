class_name GameUI extends Control

@export var experience_hook: ExperienceHook
@export var progress_bar: ProgressBar

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

var floor_label: Label
var coupon_label: Label
## opens the backpack; also shows how many found items wait to be packed
var backpack_button: Button
var minimap: Minimap

func _ready() -> void:
	progress_bar.global_position.x = 30
	progress_bar.global_position.y = 40
	floor_label = create_label(Vector2(30, 90))
	coupon_label = create_label(Vector2(30, 150))
	backpack_button = Button.new()
	backpack_button.position = Vector2(30, 220)
	backpack_button.custom_minimum_size = Vector2(380, 70)
	# never takes keyboard focus, so Space and Enter keep doing their own thing
	backpack_button.focus_mode = Control.FOCUS_NONE
	backpack_button.add_theme_font_override("font", FONT)
	backpack_button.add_theme_font_size_override("font_size", 40)
	backpack_button.pressed.connect(_on_backpack_button_pressed)
	add_child(backpack_button)
	minimap = Minimap.new()
	minimap.position = Vector2(get_viewport_rect().size.x - Minimap.MAP_SIZE.x - 30, 40)
	add_child(minimap)
	RunState.floor_changed.connect(func(_f): update_labels())
	RunState.coupons_changed.connect(func(_c): update_labels())
	RunState.keys_changed.connect(func(_k): update_labels())
	update_labels()

func create_label(at: Vector2) -> Label:
	var label := Label.new()
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = 48
	label.label_settings.outline_size = 8
	label.label_settings.outline_color = Color.BLACK
	label.position = at
	add_child(label)
	return label

func update_labels() -> void:
	floor_label.text = "FLOOR %d" % RunState.current_floor + ("  DAILY" if RunState.is_daily else "")
	coupon_label.text = "%d COUPONS" % RunState.coupons
	if RunState.keys > 0:
		coupon_label.text += "   %d KEY%s" % [RunState.keys, "S" if RunState.keys > 1 else ""]

func _process(delta: float) -> void:
	progress_bar.value = experience_hook.get_normalized_exp()
	# the HUD stops while paused, so menus don't count towards the run time
	RunState.run_time += delta
	if minimap.director == null:
		minimap.director = get_tree().get_first_node_in_group(RoomDirector.GROUP)
	update_backpack_button()

func update_backpack_button() -> void:
	var waiting: int = 0
	for player in PlayerRegistry.players:
		if is_instance_valid(player):
			waiting += player.stash.size()
	backpack_button.text = "BACKPACK [TAB]" if waiting == 0 else "BACKPACK [TAB]  +%d" % waiting
	# pulse while there's something to pack
	var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 150.0) if waiting > 0 else 1.0
	backpack_button.modulate = Color(1.0, 1.0, pulse) if waiting > 0 else Color.WHITE

func _on_backpack_button_pressed() -> void:
	var flow: Node = get_tree().get_first_node_in_group(UpgradeUI.GROUP)
	if flow != null:
		flow.open_keyboard_backpack() 
