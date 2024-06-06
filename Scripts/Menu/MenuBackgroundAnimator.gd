class_name MenuBackgroundAnimator extends Node2D

const texture: Texture2D = preload("res://Assets/Entities/Player/Player.png")

const spacing: float = 20.0

const rows: int = 20
const columns: int = 20

var sprites: Array[Sprite2D] = []

func _ready() -> void:
	for x in columns:
		for y in rows:
			create_sprite(Vector2i(x, y))

func animate_sprites() -> void:
	for sprite in sprites:
		sprite.frame = (sprite.frame + 1) % 4

func create_sprite(coord: Vector2i) -> void:
	var offset: int = coord.x + coord.y
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.hframes = 4
	var frame = offset % sprite.hframes
	sprite.frame = frame
	sprite.position = Vector2(coord) * spacing
	sprites.append(sprite)
	add_child(sprite)
	
	await get_tree().create_timer(randf_range(0.0, 1.0)).timeout
	var tween: Tween = get_tree().create_tween()
	tween.set_loops()
	tween.tween_property(sprite, "modulate:a", 0.5, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(sprite, "modulate:a", 1.0, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	while tween.is_running():
		if LoadingManager.is_loading:
			tween.kill()
		await get_tree().process_frame
