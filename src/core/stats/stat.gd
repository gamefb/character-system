class_name Stat
extends Resource

signal value_changed(new_value: float)

@export_group("Stat Info")
@export var stat_name: StringName
@export var display_name: String
@export_group("Stat Values")
@export var base_value: float = 10
@export var min_value: float = 0.0
@export var max_value: float = INF
@export_group("Upgrades")
@export_range(0,999,1) var max_upgrades: int = 0
@export var value_per_upgrade: float = 0.0

var stat_points: int = 0
var modifiers: Array[StatModifier]
# There are constant modifiers and conditional modifiers
# These are constants
var static_adds: float = 0
var static_muls: float = 0
# TODO: GET CONDITIONAL CONSTANTS WORKING
var condition_adds: float = 0
var condition_muls: float = 0

# Read this value for the stat value
var value: float:
	get: # FIXME: have a cache, but recalculate conditional modifiers
		return clampf((base_value+static_adds)*(1+static_muls), min_value, max_value)


func add_modifier(mod: StatModifier) -> void:
	modifiers.append(mod)
	# The same modifier can be added more than once (e.g. shared equipment mods); only connect once
	if not mod.changed.is_connected(_refresh_modifier):
		mod.changed.connect(_refresh_modifier)
	_refresh_modifier()

func remove_modifier(mod: StatModifier) -> void:
	modifiers.erase(mod)
	# Keep listening while another copy of this modifier is still on the stat
	if mod not in modifiers and mod.changed.is_connected(_refresh_modifier):
		mod.changed.disconnect(_refresh_modifier)
	_refresh_modifier()

func _refresh_modifier() -> void:
	var static_out: Array[float] = _calculate(modifiers)
	static_adds = static_out[0]
	static_muls = static_out[1]
	value_changed.emit(value)

func _add_stat_point() -> bool:
	if max_upgrades <= 0 or stat_points == max_upgrades:
		return false
	return true

# TODO: ADD IN A CONDITION BONUSES, HAVE ANOTHER SET OF CONDITIONAL MODIFIERS
func _calculate(mod_set: Array[StatModifier]) -> Array[float]:
	var flat_bonus: float = 0.0
	var percent_bonus: float = 0.0
	# Loop through modifiers to get new value
	for mod in mod_set:
		match mod.type:
			StatModifier.Type.FLAT:
				flat_bonus += mod.value
			StatModifier.Type.PERCENT:
				percent_bonus += mod.value
	return [flat_bonus, percent_bonus]
