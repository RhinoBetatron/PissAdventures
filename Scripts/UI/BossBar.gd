class_name BossBar extends CanvasLayer

## Big health bar along the bottom of the screen while a boss is alive.
## Works with any boss that has `boss_name`, `health` and an `enraged` signal.
## A boss with a `current_line_item` (the Final Bill) shows it after its name.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const BAR_SIZE := Vector2(1100, 28)

var boss: Enemy
var bar: ProgressBar
var label: Label

static func create(_boss: Enemy) -> BossBar:
	var boss_bar := BossBar.new()
	boss_bar.boss = _boss
	return boss_bar

func _ready() -> void:
	layer = 5
	var screen: Vector2 = get_viewport().get_visible_rect().size
	label = Label.new()
	label.text = boss.boss_name
	label.label_settings = LabelSettings.new()
	label.label_settings.font = FONT
	label.label_settings.font_size = 44
	label.label_settings.outline_size = 8
	label.label_settings.outline_color = Color.BLACK
	label.position = Vector2((screen.x - BAR_SIZE.x) / 2.0, screen.y - 140)
	add_child(label)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.position = Vector2((screen.x - BAR_SIZE.x) / 2.0, screen.y - 80)
	bar.size = BAR_SIZE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ac3232")
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)
	add_child(bar)
	boss.enraged.connect(func(): fill.bg_color = Color("#f66"))

func _process(_delta: float) -> void:
	if !is_instance_valid(boss):
		queue_free()
		return
	bar.max_value = boss.health.MAX_HEALTH
	bar.value = boss.health.health
	var line_item: String = boss.get("current_line_item") if "current_line_item" in boss else ""
	label.text = boss.boss_name + ("    " + line_item if line_item != "" else "")
