class_name BreakRoomOption extends Node2D

## One of the break room's two choices. Take one and the other goes:
## a coffee that heals you fully, or overtime that ranks up a trinket.

enum Kind {
	## heals whoever takes it to full
	HEAL,
	## ranks up the lowest-rarity trinket in their backpack
	UPGRADE,
}

const HEART: Texture2D = preload("res://Assets/Entities/Pickups/heart.png")
const ARROW: Texture2D = preload("res://Assets/Entities/Props/upgrade_arrow.png")
const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const COLLECT_DISTANCE: float = 10.0
## coupons instead, when there's nothing to rank up
const NOTHING_TO_UPGRADE_COUPONS: int = 10

var kind: Kind
var choices: Array[BreakRoomOption] = []

static func create(_kind: Kind) -> BreakRoomOption:
	var option := BreakRoomOption.new()
	option.kind = _kind
	return option

func _ready() -> void:
	add_to_group(ClawMachine.GROUP)
	z_index = 1
	var sprite := Sprite2D.new()
	sprite.texture = HEART if kind == Kind.HEAL else ARROW
	add_child(sprite)

func _physics_process(_delta: float) -> void:
	for player in PlayerRegistry.get_living_players():
		if global_position.distance_to(player.global_position) < COLLECT_DISTANCE:
			take(player)
			return

func take(player: Player) -> void:
	if is_queued_for_deletion(): return
	match kind:
		Kind.HEAL:
			var health: HealthComponent = player.hitbox.health_component
			health.heal(health.MAX_HEALTH)
			Audio.play(&"heart")
			DamageNumbers.display_text("FULLY RESTED", player.global_position + Vector2(0, -16), Color("#d95763"))
		Kind.UPGRADE:
			var item: InventoryItem = find_upgrade_target(player.backpack)
			if item == null:
				RunState.add_coupons(NOTHING_TO_UPGRADE_COUPONS)
				DamageNumbers.display_text("+%d COUPONS" % NOTHING_TO_UPGRADE_COUPONS, player.global_position + Vector2(0, -16), Color("#9be35a"))
			else:
				item.rarity = (item.rarity + 1) as ItemData.Rarity
				player.backpack.changed.emit()
				DamageNumbers.display_text(item.get_display_name(), player.global_position + Vector2(0, -16), ItemData.RARITY_HIGHLIGHT[item.rarity])
			Audio.play(&"level_up")
	for other in choices:
		if is_instance_valid(other) and other != self:
			other.queue_free()
	queue_free()

## the lowest-rarity trinket that isn't legendary yet, null if none
static func find_upgrade_target(backpack: Backpack) -> InventoryItem:
	var best: InventoryItem = null
	for item in backpack.items:
		if item.is_weapon() or item.rarity >= ItemData.Rarity.LEGENDARY: continue
		if best == null or item.rarity < best.rarity:
			best = item
	return best

func _draw() -> void:
	draw_circle(Vector2(0, 4), 6.0, Color(1, 1, 1, 0.15))
	var text: String = "COFFEE" if kind == Kind.HEAL else "OVERTIME"
	draw_string(FONT, Vector2(-40, 16), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 8, Color("#d95763") if kind == Kind.HEAL else Color("#fbf236"))
