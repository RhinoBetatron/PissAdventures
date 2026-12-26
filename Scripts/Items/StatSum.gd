class_name StatSum extends RefCounted

## Running total of stat modifiers. apply() turns a base value into the
## final one: (base + all flat) * (1 + all percent).

var flat: Dictionary = {}
var percent: Dictionary = {}

func add(modifier: StatModifier, strength: float = 1.0) -> void:
	add_raw(modifier.stat, modifier.amount * strength, modifier.is_percent)

func add_raw(stat: StatModifier.Stat, amount: float, is_percent: bool = false) -> void:
	var totals: Dictionary = percent if is_percent else flat
	totals[stat] = totals.get(stat, 0.0) + amount

func get_flat(stat: StatModifier.Stat) -> float:
	return flat.get(stat, 0.0)

func get_percent(stat: StatModifier.Stat) -> float:
	return percent.get(stat, 0.0)

func apply(stat: StatModifier.Stat, base: float) -> float:
	return (base + get_flat(stat)) * (1.0 + get_percent(stat))
