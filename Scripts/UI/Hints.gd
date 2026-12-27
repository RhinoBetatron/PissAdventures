class_name Hints extends CanvasLayer

## One-time tips along the bottom of the screen the first time something new
## happens: the controls, a locked room, the exit, found items, the shop.
## Each is shown once per save.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const SHOW_TIME: float = 6.0

const TEXT: Dictionary = {
	&"controls": "WASD MOVE   HOLD CLICK SHOOT   SPACE DASH   TAB BACKPACK   ESC PAUSE",
	&"locked": "THE DOORS STAY LOCKED UNTIL EVERY WAVE IS CLEARED",
	&"exit": "CLEAR THE EXIT ROOM TO OPEN THE PORTAL TO THE NEXT FLOOR",
	&"found": "FOUND ITEMS WAIT IN YOUR BACKPACK - PRESS TAB TO PACK THEM",
	&"shop": "WALK ONTO AN ITEM TO BUY IT WITH COUPONS",
}

var label: Label
var queue: Array[StringName] = []
var timer: float = 0.0

func _ready() -> void:
	layer = 3
	var director: RoomDirector = get_parent().get_node_or_null("RoomDirector")
	if director != null:
		director.room_locked.connect(func(_r): show_once(&"locked"))
		director.room_entered.connect(_on_room_entered)
	show_once.call_deferred(&"controls")
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -190.0
	label.offset_bottom = -150.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = 40
	label.label_settings.font_color = Color("#ffd36b")
	label.label_settings.outline_size = 10
	label.label_settings.outline_color = Color.BLACK
	label.modulate.a = 0.0
	add_child(label)

func _on_room_entered(room: FloorPlan.Room) -> void:
	if room.type in [FloorPlan.RoomType.EXIT, FloorPlan.RoomType.BOSS]:
		show_once(&"exit")
	elif room.type == FloorPlan.RoomType.SHOP:
		show_once(&"shop")

## queues a tip unless this save has seen it before
func show_once(id: StringName) -> void:
	if SaveData.has_seen_hint(id) or queue.has(id): return
	SaveData.mark_hint_seen(id)
	queue.append(id)

func _process(delta: float) -> void:
	if PlayerRegistry.players.any(func(p): return is_instance_valid(p) and !p.stash.is_empty()):
		show_once(&"found")
	if timer > 0.0:
		timer -= delta
		label.modulate.a = clampf(minf(timer, SHOW_TIME - timer) * 3.0, 0.0, 1.0)
	elif !queue.is_empty():
		label.text = TEXT[queue.pop_front()]
		timer = SHOW_TIME
