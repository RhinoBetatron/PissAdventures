class_name AoeAttack extends AreaAttack

@export var tick_time: float = 0.2

@export var timer: Timer

func _ready() -> void:
	super()
	area.collision_layer = CollisionLayers.ATTACKS
	area.collision_mask = CollisionLayers.hurtbox_mask_for(is_player_attack)
	area.monitorable = false
	timer.start(tick_time)
	timer.timeout.connect(inflict)

## damages everything currently inside the area, queried fresh every tick
## so freed or teleported targets are never hit by stale references
func inflict() -> void:
	for target in area.get_overlapping_areas():
		if target is HitboxComponent:
			target.take_damage(self)
