class_name Laser extends Node2D

@export var ray: RayCast2D
@export var line: Line2D
@export var color: Color
@export var width: float = 1.0

func _ready() -> void:
	line.default_color = color
	line.width = width
	ray.collision_mask = CollisionLayers.TERRAIN | CollisionLayers.ENEMY_HURTBOX
	ray.collide_with_areas = true

func _physics_process(delta: float) -> void:
	ray.force_raycast_update()
	if ray.is_colliding():
		line.points[1] = to_local(ray.get_collision_point())
	else:
		line.points[1] = ray.target_position
