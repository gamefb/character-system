class_name StatusManager
extends Node

@export var stat_manager: StatManager

var active_statuses: Array[Dictionary] # {status, timer}

func apply_status(status: Status) -> void:
	# Apply modifiers
	for mod in status.modifiers:
		mod.source = status.status_name
		# Attach the modifier to the modifiers designated stat
		stat_manager.add_modifier(mod.stat_name, mod)
	active_statuses.append({
				&"status": status,
				&"timer": status.duration
		})

func _process(delta: float) -> void:
	for entry in active_statuses:
		entry.timer -= delta
		if entry.timer <= 0.0:
			stat_manager.remove_modifiers_from_source(entry.status.status_name)
			active_statuses.erase(entry)
