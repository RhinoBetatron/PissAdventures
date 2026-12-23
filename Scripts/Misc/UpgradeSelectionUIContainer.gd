class_name UpgradeSelectionUIContainer extends ColorRect

@export var sprite: Sprite2D
@export var upgrade_name: RichTextLabel
@export var description: RichTextLabel
@export var button: Button
@export var stats: PlayerStats

var data: UpgradeData
var rarity: UpgradeData.Rarity = UpgradeData.Rarity.COMMON

signal button_pressed

func _ready() -> void:
	button.pressed.connect(apply_upgrade)

func apply_upgrade() -> void:
	var amount: float = data.amount * UpgradeData.RARITY_MULTIPLIER[rarity]
	match data.type:
		UpgradeData.UpgradeType.MoveSpeed:
			stats.update_move_speed(amount)
		UpgradeData.UpgradeType.AttackDuration:
			stats.update_attack_duration(amount)
		UpgradeData.UpgradeType.AttackDamage:
			stats.update_attack_damage(amount)
		UpgradeData.UpgradeType.CritChance:
			stats.update_crit_chance(amount)
		UpgradeData.UpgradeType.ProjectileCount:
			stats.update_projectile_count(amount)
		UpgradeData.UpgradeType.PierceCount:
			stats.update_pierce_count(amount)
		UpgradeData.UpgradeType.Ricochet:
			stats.update_ricochet_count(amount)
		UpgradeData.UpgradeType.Homing:
			stats.update_homing(amount)
		UpgradeData.UpgradeType.DuctTape:
			stats.update_wall_split_count(amount)
		UpgradeData.UpgradeType.ExpiredCoupon:
			stats.update_crit_explosion_ratio(amount)
		UpgradeData.UpgradeType.BuyOneGetOne:
			stats.update_bogo_stacks(amount)
		UpgradeData.UpgradeType.PriceTag:
			stats.update_price_tag_bonus(amount)
	# emitted last: closing the overlay can re-roll this card's data
	button_pressed.emit()
	
func _on_upgrade_canvas_on_pause() -> void:
	data = UpgradeStore.get_random_upgrade()
	rarity = UpgradeStore.roll_rarity()
	color = UpgradeData.RARITY_COLOR[rarity]
	sprite.texture = data.texture
	description.clear()
	description.add_text(data.description)
	upgrade_name.clear()
	upgrade_name.add_text(UpgradeData.RARITY_PREFIX[rarity] + data.name)
