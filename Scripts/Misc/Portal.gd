class_name Portal extends Node2D

## Exit to the next floor. Fires `entered` once when any living player steps in.

const TEXTURE: Texture2D = preload("res://Assets/Entities/Portal.png")
const ENTER_DISTANCE: float = 8.0
## seconds after opening before it takes anyone, so a player standing on the
## spot isn't whisked away before grabbing the room's reward
const ARM_TIME: float = 1.0

var is_used: bool = false
var arm_timer: float = ARM_TIME

signal entered

func _ready() -> void:
	z_index = 1
	var sprite := Sprite2D.new()
	sprite.texture = TEXTURE
	add_child(sprite)
	scale = Vector2.ZERO
	var appear: Tween = create_tween()
	appear.tween_property(self, "scale", Vector2.ONE * 1.5, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var pulse: Tween = sprite.create_tween().set_loops()
	pulse.tween_property(sprite, "modulate:a", 0.6, 0.5)
	pulse.tween_property(sprite, "modulate:a", 1.0, 0.5)

func _physics_process(delta: float) -> void:
	if is_used: return
	arm_timer -= delta
	if arm_timer > 0.0: return
	for player in PlayerRegistry.get_living_players():
		if global_position.distance_to(player.global_position) < ENTER_DISTANCE:
			is_used = true
			entered.emit()
			return
