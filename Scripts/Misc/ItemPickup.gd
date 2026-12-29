class_name ItemPickup extends Node2D

## An item lying on the floor. Whoever walks over it gets it in their stash,
## ready to pack into the backpack.

const COLLECT_DISTANCE: float = 10.0
## the biggest icons are shrunk to this many pixels on the floor
const MAX_SIZE: float = 12.0

var item: InventoryItem
var sprite: Sprite2D
## pick one of these: taking any of them makes the others vanish
var choices: Array[ItemPickup] = []

static func create(_item: InventoryItem) -> ItemPickup:
	var pickup := ItemPickup.new()
	pickup.item = _item
	return pickup

func _ready() -> void:
	z_index = 1
	# pedestal items stay where they were put
	var pops_out: bool = choices.is_empty()
	sprite = Sprite2D.new()
	sprite.texture = item.data.texture
	var texture_size: Vector2 = sprite.texture.get_size()
	sprite.scale = Vector2.ONE * minf(1.0, MAX_SIZE / maxf(texture_size.x, texture_size.y))
	add_child(sprite)
	# pop out of the enemy, then bob so it stands out from the floor
	if pops_out:
		var pop: Tween = create_tween()
		pop.tween_property(self, "position", Vector2(randf_range(-8, 8), randf_range(-8, 8)), 0.2).as_relative()
	var bob: Tween = sprite.create_tween().set_loops()
	bob.tween_property(sprite, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sprite, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)

func _physics_process(_delta: float) -> void:
	for player in PlayerRegistry.get_living_players():
		if global_position.distance_to(player.global_position) < COLLECT_DISTANCE:
			collect(player)
			return

func collect(player: Player) -> void:
	if is_queued_for_deletion() or player == null: return
	Audio.play(&"item_pickup")
	player.receive_item(item)
	for other in choices:
		if is_instance_valid(other) and other != self:
			other.vanish()
	queue_free()

func vanish() -> void:
	set_physics_process(false)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)

## rarity-coloured glow under the item
func _draw() -> void:
	var color: Color = ItemData.RARITY_HIGHLIGHT[item.rarity]
	draw_circle(Vector2(0, 4), 5.0, Color(color, 0.35))
