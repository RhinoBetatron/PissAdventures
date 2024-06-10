class_name AoeAttack extends AreaAttack

@export var tick_time: float = 0.2

@export var timer: Timer
var targets: Array[Node2D]

func _ready() -> void:
	super()
	timer.start(tick_time)
	timer.timeout.connect(inflict)
	area.area_entered.connect(_on_area_entered)
	area.area_exited.connect(_on_area_exited)

func inflict() -> void:
	for target in targets:
		if target is HitboxComponent:
			target.take_damage(self)

func _on_area_entered(_area: Area2D) -> void:
	targets.append(_area)

func _on_area_exited(_area: Area2D) -> void:
	targets.erase(_area)
