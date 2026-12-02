class_name StatManager
extends Node

signal stat_changed(stat_name: StringName, new_value: float)

@export var stat_preset: StatPreset # Optional

var stats: Dictionary[StringName, Stat]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if stat_preset:
		_load_from_preset(stat_preset)

func get_stat(stat_name: StringName) -> Stat:
	return stats.get(stat_name)
	
func get_stat_value(stat_name: StringName) -> float:
	var stat := get_stat(stat_name)
	return stat.value if stat else 0.0

func add_stat(stat: Stat) -> void:
	stats[stat.stat_name] = stat # FIXME: THIS MIGHT CAUSE SHARED DATA
	# Connect to stat base value updates
	# and broadcast that a stat has changed
	stat.value_changed.connect(func(val):
		stat_changed.emit(stat.stat_name, val))

func add_modifier(stat_name: StringName, mod: StatModifier) -> void:
	var stat := get_stat(stat_name)
	if stat:
		stat.add_modifier(mod)

func remove_modifiers_from_source(source: StringName) -> void:
	for stat in stats.values():
		stat = stat as Stat
		for mod in stat.modifiers.duplicate():
			if mod.source == source:
				stat.remove_modifier(mod)

func _load_from_preset(preset: StatPreset) -> void:
	for stat_data in preset.stats:
		var stat = Stat.new()
		stat.stat_name = stat_data.stat_name
		stat.base_value = stat_data.base_value
		stat.min_value = stat_data.min_value
		stat.max_value = stat_data.max_value
		add_stat(stat)
