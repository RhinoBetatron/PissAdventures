class_name ShopOffer extends Node2D

## Something for sale in the garage sale room: an item, or a heart that
## heals. Walk onto it with enough coupons to buy it.

const COLLECT_DISTANCE: float = 10.0
const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const HEART: Texture2D = preload("res://Assets/Entities/Pickups/heart.png")
## seconds between "need more coupons" messages
const COMPLAIN_COOLDOWN: float = 1.0
const MAX_ICON_SIZE: float = 12.0

## what's for sale; null means a heart (or a key, see is_key)
var item: InventoryItem
## sells a vault key instead of a heart
var is_key: bool = false
const KEY: Texture2D = preload("res://Assets/Entities/Pickups/key.png")
## share of max health a heart restores
var heal_ratio: float = 0.4
## price before any Security Badge discount, see get_price()
var price: int = 0
const BADGE_DISCOUNT: float = 0.75
var complain_timer: float = 0.0

static func create_item(_item: InventoryItem, _price: int) -> ShopOffer:
	var offer := ShopOffer.new()
	offer.item = _item
	offer.price = _price
	return offer

static func create_heart(_price: int, _heal_ratio: float = 0.4) -> ShopOffer:
	var offer := ShopOffer.new()
	offer.price = _price
	offer.heal_ratio = _heal_ratio
	return offer

static func create_key(_price: int) -> ShopOffer:
	var offer := ShopOffer.new()
	offer.price = _price
	offer.is_key = true
	return offer

func _ready() -> void:
	z_index = 1
	var sprite := Sprite2D.new()
	sprite.texture = item.data.texture if item != null else (KEY if is_key else HEART)
	var texture_size: Vector2 = sprite.texture.get_size()
	sprite.scale = Vector2.ONE * minf(1.0, MAX_ICON_SIZE / maxf(texture_size.x, texture_size.y))
	add_child(sprite)

## a Security Badge in anyone's backpack takes 25% off, even mid-floor
func get_price() -> int:
	if price == 0:
		return 0
	if PlayerRegistry.any_player_has(&"discount"):
		return maxi(roundi(price * BADGE_DISCOUNT), 1)
	return price

func _physics_process(delta: float) -> void:
	complain_timer = maxf(complain_timer - delta, 0.0)
	queue_redraw()
	for player in PlayerRegistry.get_living_players():
		if global_position.distance_to(player.global_position) < COLLECT_DISTANCE:
			try_buy(player)
			return

func try_buy(player: Player) -> bool:
	if is_queued_for_deletion(): return false
	if item == null and !is_key and player.hitbox.health_component.health >= player.hitbox.health_component.MAX_HEALTH:
		complain("FULL HEALTH", player)
		return false
	if !RunState.spend_coupons(get_price()):
		complain("NEED %d COUPONS" % get_price(), player)
		return false
	Audio.play(&"buy")
	if item != null:
		player.receive_item(item)
	elif is_key:
		RunState.add_key()
		DamageNumbers.display_text("+KEY", player.global_position + Vector2(0, -16), Color("#fbf236"))
	else:
		var health: HealthComponent = player.hitbox.health_component
		health.heal(health.MAX_HEALTH * heal_ratio)
		DamageNumbers.display_text("+HP", player.global_position + Vector2(0, -16), Color("#d95763"))
	queue_free()
	return true

func complain(text: String, player: Player) -> void:
	if complain_timer > 0.0: return
	complain_timer = COMPLAIN_COOLDOWN
	Audio.play(&"deny")
	DamageNumbers.display_text(text, player.global_position + Vector2(0, -16), Color("#f66"))

func _draw() -> void:
	var color: Color = ItemData.RARITY_HIGHLIGHT[item.rarity] if item != null else (Color("#fbf236") if is_key else Color("#d95763"))
	draw_circle(Vector2(0, 4), 5.0, Color(color, 0.35))
	draw_string(FONT, Vector2(-12, 16), str(get_price()) if get_price() > 0 else "FREE", HORIZONTAL_ALIGNMENT_CENTER, 24, 8, Color("#9be35a"))
