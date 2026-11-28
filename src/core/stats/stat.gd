class_name Stat
extends Resource

signal value_changed(new_value: float)

@export var stat_name: StringName
@export var display_name: String
@export var base_value: float = 10
@export var min_value: float = 0.0
@export var max_value: float = INF
@export_category("Upgrades")
@export_range(0,999,1) var max_upgrades: int = 0
@export var value_per_upgrade: float = 0.0

var stat_points: int = 0
var modifiers: Array[StatModifier]
var value: float:
	get: # FIXME: have a cache, but recalculate conditional modifiers
		return clampf(_calculate(), min_value, max_value)

func _calculate() -> float:
	var flat_bonus: float = 0.0
	var percent_bonus: float = 0.0
	# Loop through modifiers to get new value
	for mod in modifiers:
		print(mod.value)
		match mod.type:
			StatModifier.Type.FLAT:
				flat_bonus += mod.value
			StatModifier.Type.PERCENT:
				percent_bonus += mod.value
	# TODO: ADD IN A CONDITION BONUSES
	return (base_value + flat_bonus) * (1.0 + percent_bonus)

func add_modifier(mod: StatModifier) -> void:
	modifiers.append(mod)
	value_changed.emit(value)

func remove_modifier(mod: StatModifier) -> void:
	modifiers.erase(mod)
	value_changed.emit(value)

func _add_stat_point() -> bool:
	if max_upgrades <= 0 or stat_points == max_upgrades:
		return false
	return true
