extends Node

const font: Font = preload("res://Assets/Font/tinypixel.otf")

func display_damage_number(value: int, position: Vector2, is_critical: bool = false):
	var color: Color = Color("#FFF")
	if is_critical:
		color = Color("#ffab00")
	if value == 0:
		color = Color("FFF8")
	display_text(str(value), position, color)

func display_text(text: String, position: Vector2, color: Color = Color.WHITE):
	var damage_label = Label.new()
	damage_label.global_position = position
	damage_label.text = text
	damage_label.z_index = 5
	damage_label.label_settings = LabelSettings.new()
	damage_label.label_settings.font_color = color
	damage_label.label_settings.font_size = 7
	damage_label.label_settings.font = font
	damage_label.label_settings.outline_color = "#000"
	damage_label.label_settings.outline_size = 0.1
	
	call_deferred("add_child", damage_label)
	
	await damage_label.resized
	damage_label.pivot_offset = Vector2(damage_label.size / 2)
	
	var tween = get_tree().create_tween()
	tween.set_parallel(true)
	tween.tween_property(
		damage_label, "position:y", damage_label.position.y - 12, 0.25
	).set_ease(Tween.EASE_OUT)
	tween.tween_property(
		damage_label, "position:y", damage_label.position.y, 0.5
	).set_ease(Tween.EASE_IN).set_delay(0.25)
	tween.tween_property(
		damage_label, "scale", Vector2.ZERO, 0.1
	).set_ease(Tween.EASE_IN).set_delay(0.25)

	await tween.finished
	damage_label.queue_free()
