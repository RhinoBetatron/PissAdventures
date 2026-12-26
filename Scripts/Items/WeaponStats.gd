class_name WeaponStats extends RefCounted

## The final numbers one weapon fires with. These used to be shared by the
## whole team in PlayerStats; now every weapon works them out from its level
## and the trinkets around it in the backpack.

const BASE_DAMAGE: float = 10.0
const BASE_ATTACK_DURATION: float = 0.8
const BASE_CRIT_MODIFIER: float = 2.0
const BASE_PROJECTILE_SPREAD: float = 0.2
## each level above 1 adds this much damage
const DAMAGE_PER_LEVEL: float = 0.25

var level: int = 1
var attack_damage: float = BASE_DAMAGE
var attack_duration: float = BASE_ATTACK_DURATION
var crit_chance: float = 0.0
var crit_modifier: float = BASE_CRIT_MODIFIER
var projectile_count: int = 1
var projectile_spread: float = BASE_PROJECTILE_SPREAD
var pierce_count: int = 0
var ricochet_count: int = 0
var homing_distance: float = 0.0
## projectiles split into this many fragments when they break on a wall
var wall_split_count: int = 0
## crits splash this fraction of their damage onto nearby enemies
var crit_explosion_ratio: float = 0.0
## every Nth shot fires twice, see get_bogo_interval()
var bogo_stacks: int = 0
## enemies you hit take this much extra damage for a few seconds
var price_tag_bonus: float = 0.0

static func build(_level: int, mods: StatSum) -> WeaponStats:
	var S := StatModifier.Stat
	var stats := WeaponStats.new()
	stats.level = _level
	stats.attack_damage = mods.apply(S.DAMAGE, BASE_DAMAGE) * (1.0 + DAMAGE_PER_LEVEL * (_level - 1)) \
		* SaveData.get_damage_multiplier()
	stats.attack_duration = BASE_ATTACK_DURATION / maxf(mods.apply(S.ATTACK_SPEED, 1.0), 0.1)
	stats.crit_chance = mods.apply(S.CRIT_CHANCE, 0.0)
	stats.crit_modifier = mods.apply(S.CRIT_DAMAGE, BASE_CRIT_MODIFIER)
	stats.projectile_count = maxi(roundi(mods.apply(S.PROJECTILES, 1.0)), 1)
	stats.pierce_count = roundi(mods.apply(S.PIERCE, 0.0))
	stats.ricochet_count = roundi(mods.apply(S.RICOCHET, 0.0))
	stats.homing_distance = mods.apply(S.HOMING, 0.0)
	# the first split makes 2 fragments, every further one adds another
	var splits: int = roundi(mods.apply(S.WALL_SPLIT, 0.0))
	stats.wall_split_count = 0 if splits <= 0 else splits + 1
	stats.crit_explosion_ratio = mods.apply(S.CRIT_EXPLOSION, 0.0)
	stats.bogo_stacks = roundi(mods.apply(S.BUY_ONE_GET_ONE, 0.0))
	stats.price_tag_bonus = mods.apply(S.PRICE_TAG, 0.0)
	return stats

## 0 = off, otherwise every Nth shot fires twice (7, 5, 3, then every 2nd)
func get_bogo_interval() -> int:
	if bogo_stacks <= 0: return 0
	return maxi(2, 9 - 2 * bogo_stacks)

## human readable lines for the backpack screen, skipping stats at default
func describe() -> PackedStringArray:
	var lines: PackedStringArray = []
	lines.append("damage %s" % StatModifier.format_number(attack_damage))
	lines.append("shots/s %.1f" % (1.0 / attack_duration))
	if crit_chance > 0.0: lines.append("crit %d%%" % roundi(crit_chance * 100.0))
	if projectile_count > 1: lines.append("projectiles %d" % projectile_count)
	if pierce_count > 0: lines.append("pierce %d" % pierce_count)
	if ricochet_count > 0: lines.append("ricochet %d" % ricochet_count)
	if homing_distance > 0.0: lines.append("homing %d" % roundi(homing_distance))
	if wall_split_count > 0: lines.append("wall split %d" % wall_split_count)
	if crit_explosion_ratio > 0.0: lines.append("crit splash %d%%" % roundi(crit_explosion_ratio * 100.0))
	if bogo_stacks > 0: lines.append("free volley every %d" % get_bogo_interval())
	if price_tag_bonus > 0.0: lines.append("price tag %d%%" % roundi(price_tag_bonus * 100.0))
	return lines
