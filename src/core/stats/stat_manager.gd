class_name StatManager
extends Node
## A [Node] that tracks and managers an array of [Stat]
##
## Each unit (player, AI, etc.) must have a [StatManager] in order to track a
## [Stat]. 

## Signal that is called when a [member Stat.value] is changed.
## It is an alternative to [signal Stat.value_changed] if one must
## get all changes to each [Stat]
signal stat_changed(stat_name: StringName, new_value: float)
## Signal that is called when a [member Pool.pool_value] is changed.
## It is an alternative to [signal Stat.value_changed] if one must
## get all changes to each [Stat]
signal pool_changed(pool_name: StringName, new_value: float)

## An optional parameter that allows for a [StatPreset] to be assigned.
@export var stat_preset: StatPreset # Optional

## The database of different [Stat]. Only one [Stat] can be stored under
## a single [member Stat.stat_name]
var stats: Dictionary[StringName, Stat]

func _ready() -> void:
	if stat_preset:
		_load_from_preset(stat_preset)

## Returns the [Stat] in this [StatManager] if one is assigned.
func get_stat(stat_name: StringName) -> Stat:
	return stats.get(stat_name)

## Returns the [Pool] in this [StatManager] if one is assigned
func get_pool(pool_name: StringName) -> Pool:
	return get_stat(pool_name) as Pool

## Returns the [member Stat.value] of a [Stat] when given a [member Stat.stat_name]
func get_stat_value(stat_name: StringName) -> float:
	var stat := get_stat(stat_name)
	return stat.value if stat else 0.0

## Function to be used to add a new [Stat] to this [StatManager]
func add_stat(stat: Stat) -> void:
	var new_stat: Stat = stat.duplicate() as Stat
	new_stat.setup()
	stats[stat.stat_name] = new_stat # FIXME: THIS MIGHT CAUSE SHARED DATA
	# Connect to stat base value updates
	# and broadcast that a stat has changed
	new_stat.value_changed.connect(func(val):
		stat_changed.emit(new_stat.stat_name, val))
	if new_stat is Pool:
		new_stat.pool_changed.connect(func(val):
			pool_changed.emit(new_stat.stat_name, val))

## Function that passes a [StatBoost] to a chosen [Stat]
func add_modifier(stat_name: StringName, mod: StatBoost) -> void:
	var stat := get_stat(stat_name)
	if stat:
		stat.add_modifier(mod)

## A function that retrieves all [StatBoost] for all [Stat] and removes them.
## Useful for an expiring [Status] that had multiple [StatBoost].
func remove_modifiers_from_source(source: StringName) -> void:
	for stat in stats.values():
		stat = stat as Stat
		for mod in stat.modifiers.duplicate():
			if mod.source == source:
				stat.remove_modifier(mod)

## Called on startup to add in all the [Stat] in a [StatPreset]
func _load_from_preset(preset: StatPreset) -> void:
	for stat_data in preset.stats:
		# duplicate() keeps the subclass (e.g. Pool) and every exported value,
		# and gives this manager its own copy instead of the shared .tres one.
		add_stat(stat_data)
