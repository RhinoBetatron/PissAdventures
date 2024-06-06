class_name HealthBar extends ProgressBar

@onready var timer = $Timer
@onready var damage_bar: ProgressBar = $DamageBar

@export var bar_height: float
@export var bar_length: float

var health = 0 : set = _set_health
signal die

func _ready() -> void:
	size.x = bar_length
	size.y = bar_height

func _set_health(new_health):
	var prev_health = health
	health = min(max_value, new_health)
	value = health
	
	if health <= 0:
		die.emit()
		queue_free()
	
	if health < prev_health:
		timer.start()
	else:
		damage_bar.value = health

func init_health(_health):
	health = _health
	max_value = health
	value = health
	damage_bar.max_value = health
	damage_bar.value = health

func _on_timer_timeout() -> void:
	damage_bar.value = health
