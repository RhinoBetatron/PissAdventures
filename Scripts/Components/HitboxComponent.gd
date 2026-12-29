class_name HitboxComponent extends Area2D

@export var health_component: HealthComponent
@export var collision_shape: CollisionShape2D
@export var i_frame_duration: float = 0.2
@export var has_i_frames: bool = false
@export var has_damage_numbers: bool = true

signal _on_take_damage
signal damaged(amount: int, is_critical: bool, attack: Attack)

signal kill

var invincible: bool = false
## absorbs damage before health, e.g. shielded elites
var shield: float = 0.0
## set by things like dashing, independent of i-frames
var is_intangible: bool = false
var is_dead: bool = false
## extra damage taken while price tagged
var price_tag_bonus: float = 0.0
var price_tag_until_ms: int = 0

const PRICE_TAG_DURATION_MS: int = 3000
const CRIT_SPLASH_RADIUS: float = 20.0
## Smoke Alarm: enemies this young (seconds) take extra damage
const SMOKE_ALARM_TIME: float = 1.0
const SMOKE_ALARM_BONUS: float = 1.5

func _ready() -> void:
	# hurtboxes are only ever detected by attacks, they don't detect anything themselves
	if get_parent() is Player:
		collision_layer = CollisionLayers.PLAYER_HURTBOX
	elif get_parent() is Enemy:
		collision_layer = CollisionLayers.ENEMY_HURTBOX
	collision_mask = 0
	monitoring = false

func can_take_damage() -> bool:
	return !invincible and !is_intangible and !is_dead and health_component != null

## returns true if the attack actually dealt damage
func take_damage(attack: Attack) -> bool:
	if !can_take_damage() or !is_instance_valid(attack):
		return false
	var is_critical: bool = attack.is_crit()
	var amount: float = attack.damage * attack.damage_coefficient
	if is_critical:
		amount *= attack.crit_modifier
	if get_parent() is Enemy:
		amount = get_parent().modify_incoming_damage(amount, attack)
		if get_parent().get_age() < SMOKE_ALARM_TIME and PlayerRegistry.any_player_has(&"smoke_alarm"):
			amount *= SMOKE_ALARM_BONUS
	if Time.get_ticks_msec() < price_tag_until_ms:
		amount *= 1.0 + price_tag_bonus
	if attack.price_tag_bonus > 0.0:
		price_tag_bonus = maxf(attack.price_tag_bonus, price_tag_bonus if Time.get_ticks_msec() < price_tag_until_ms else 0.0)
		price_tag_until_ms = Time.get_ticks_msec() + PRICE_TAG_DURATION_MS
	if shield > 0.0:
		var absorbed: float = minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
		if has_damage_numbers:
			DamageNumbers.display_text(str(int(absorbed)), global_position + Vector2(4, 0), Color("#8cf"))
	# rounded, and every hit that gets through does at least 1: truncating
	# made weak hits (pencil into armour) do nothing at all
	var dealt: int = maxi(roundi(amount), 1) if amount > 0.0 else 0
	health_component.damage(dealt)
	if has_damage_numbers and dealt > 0:
		DamageNumbers.display_damage_number(dealt, global_position, is_critical)
	damaged.emit(dealt, is_critical, attack)
	if is_critical and attack.crit_explosion_ratio > 0.0 and !attack.is_splash:
		SplashDamage.deal(self, global_position, amount * attack.crit_explosion_ratio, CRIT_SPLASH_RADIUS, collision_layer)
	check_if_dead()
	if has_i_frames and !is_dead:
		set_invincible()
	return true

func set_invincible() -> void:
	invincible = true
	await get_tree().create_timer(i_frame_duration, false).timeout
	invincible = false

func check_if_dead() -> void:
	if health_component.health <= 0 and !is_dead:
		is_dead = true
		kill.emit()
	_on_take_damage.emit()
