class_name FishAttackAoe extends Attack

var scale_factor: float = 1.06 + (speed / 100)
var tick_time: float = 0.2
var timer: Timer

func _ready() -> void:
	super()
	timer = Timer.new()
	get_parent().add_child(timer)
	timer.start(tick_time)
	timer.timeout.connect(tick_attack)

func _physics_process(_delta: float) -> void:
	area.scale = area.scale * Vector2(scale_factor, scale_factor)
	sprite.scale = sprite.scale * Vector2(scale_factor, scale_factor)
	sprite.self_modulate.a = sprite.self_modulate.a - (tick_time / 8)
	
func tick_attack() -> void:
	inflict(self)
