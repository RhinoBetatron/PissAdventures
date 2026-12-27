class_name FloorBanner extends CanvasLayer

## Big "FLOOR 3" title at the start of every floor, with the act, a boss
## warning or the floor's event underneath. Fades out on its own.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const SHOW_TIME: float = 2.2

var title: String
var subtitle: String
var subtitle_color: Color = Color.WHITE

static func create(_title: String, _subtitle: String, _subtitle_color: Color = Color.WHITE) -> FloorBanner:
	var banner := FloorBanner.new()
	banner.title = _title
	banner.subtitle = _subtitle
	banner.subtitle_color = _subtitle_color
	return banner

func _ready() -> void:
	layer = 4
	# full width along the top, so the labels centre on the screen
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 220.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.add_child(make_label(title, 120, Color("#ffd36b")))
	if subtitle != "":
		box.add_child(make_label(subtitle, 52, subtitle_color))
	box.modulate.a = 0.0
	var tween: Tween = box.create_tween()
	tween.tween_property(box, "modulate:a", 1.0, 0.3)
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(box, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)

func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = font_size
	label.label_settings.font_color = color
	label.label_settings.outline_size = 12
	label.label_settings.outline_color = Color.BLACK
	return label
