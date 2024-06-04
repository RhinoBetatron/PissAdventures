class_name HitScanAttack extends Attack

@export var ray: RayCast2D
@export var line: Line2D

func _ready() -> void:
	ray.force_raycast_update()
	if ray.is_colliding():
		var point: Vector2 = to_local(ray.get_collision_point()) * -1.0
		line.points[1] = point
		var collider: Node2D = ray.get_collider() as Node2D
		if collider is Enemy:
			for node in collider.get_children():
				if !(node is HitboxComponent): continue
				var hit_box: HitboxComponent = node as HitboxComponent
				hit_box.take_damage(self)
	else:
		line.points[1] = ray.target_position * -1.0
	
	ray.enabled = false
	
	line.position = line.points[1] * -1.0

func _physics_process(delta: float) -> void:
	line.scale.x -= 10.0 * delta
	line.scale.x = max(line.scale.x, 0.0)
	if abs(line.scale.x) <= 0.05:
		queue_free()
