class_name GameUI extends Control

@export var experience_hook: ExperienceHook
@export var progress_bar: ProgressBar

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")

var floor_label: Label
var coupon_label: Label

func _ready() -> void:
	progress_bar.global_position.x = 30
	progress_bar.global_position.y = 40
	floor_label = create_label(Vector2(30, 90))
	coupon_label = create_label(Vector2(30, 150))
	RunState.floor_changed.connect(func(_f): update_labels())
	RunState.coupons_changed.connect(func(_c): update_labels())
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
	floor_label.text = "FLOOR %d" % RunState.current_floor
	coupon_label.text = "%d COUPONS" % RunState.coupons

func _process(_delta: float) -> void:
	progress_bar.value = experience_hook.get_normalized_exp() 
