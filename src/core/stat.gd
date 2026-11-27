class_name Stat
extends Resource

signal value_changed(new_value: float)

@export var stat_name: StringName
@export var display_name: String
@export var base_value: float = 10
@export var min_value: float = 0.0
@export var max_value: float = INF
@export var can_upgrade: bool = false

var modifiers: Array[StatModifier]
var value: float:
	get:
		return clampf(_calculate(), min_value, max_value)

func _calculate() -> float:
	var flat_bonus: float = 0.0
	var percent_bonus: float = 0.0
	# Loop through modifiers to get new value
	for mod in modifiers:
		match mod.Type:
			StatModifier.Type.FLAT:
				flat_bonus += mod.value
			StatModifier.Type.PERCENT:
				percent_bonus += mod.value
	return (base_value + flat_bonus) * (1.0 + percent_bonus)

func add_modifier(mod: StatModifier) -> void:
	modifiers.append(mod)
	value_changed.emit(value)

func remove_modifier(mod: StatModifier) -> void:
	modifiers.erase(mod)
	value_changed.emit(value)

func _add_stat_point() -> void:
	pass
