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
var static_value: float = 0
var value: float:
	get: # FIXME: have a cache, but recalculate conditional modifiers
		return clampf(base_value + static_value, min_value, max_value)

# TODO: ADD IN A CONDITION BONUSES, HAVE ANOTHER SET OF CONDITIONAL MODIFIERS
func _calculate(mod_set: Array[StatModifier]) -> float:
	var flat_bonus: float = 0.0
	var percent_bonus: float = 0.0
	# Loop through modifiers to get new value
	for mod in mod_set:
		match mod.type:
			StatModifier.Type.FLAT:
				flat_bonus += mod.value
			StatModifier.Type.PERCENT:
				percent_bonus += mod.value
	return (base_value + flat_bonus) * (1.0 + percent_bonus)

func add_modifier(mod: StatModifier) -> void:
	modifiers.append(mod)
	static_value = _calculate(modifiers)
	value_changed.emit(value)
	mod.changed.connect(_refresh_modifier)

func remove_modifier(mod: StatModifier) -> void:
	modifiers.erase(mod)
	static_value = _calculate(modifiers)
	value_changed.emit(value)

func _refresh_modifier() -> void:
	static_value = _calculate(modifiers)
	value_changed.emit(value)

func _add_stat_point() -> bool:
	if max_upgrades <= 0 or stat_points == max_upgrades:
		return false
	return true