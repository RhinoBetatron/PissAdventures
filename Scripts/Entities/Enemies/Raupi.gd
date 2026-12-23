class_name Raupi extends Enemy

var last_position: Vector2

func _ready() -> void:
	super()
	last_position = global_position

func _process(_delta: float) -> void:
	var direction:Vector2 = Vector2(last_position - global_position)
	set_sprite_direction(direction)
	last_position = global_position

func _physics_process(delta: float) -> void:
	move_with_knockback(delta)

func set_sprite_direction(direction: Vector2) -> void:
	if direction.x < 0 and abs(direction.x) > abs(direction.y):
		if sprite_direction != SpriteDirection.LEFT:
			sprite_direction = SpriteDirection.LEFT
			sprite.flip_h = true
	if direction.x > 0 and abs(direction.x) > abs(direction.y):
		if sprite_direction != SpriteDirection.RIGHT:
			sprite_direction = SpriteDirection.RIGHT
			sprite.flip_h = false
