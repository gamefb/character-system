class_name StatusManager
extends Node

signal status_applied(status: StatusTracker)
signal status_removed(status: StatusTracker)
signal status_stacks_updated(status: StatusTracker)

@export var stat_manager: StatManager

var active_statuses: Dictionary[StringName, StatusTracker]

func apply_status(status: Status, stacks: int = 1) -> void:
	var tracker: StatusTracker
	# Unit already has this status
	if active_statuses.has(status.status_name):
		# Status already in use
		tracker = active_statuses[status.status_name]
		if status.priority > tracker.status.priority:
			# Unit has a lower priority status, remove the old one and apply the new one
			stat_manager.remove_modifiers_from_source(tracker.status.status_name)
			status_removed.emit(tracker)
			tracker = StatusTracker.new(status, stacks)
			active_statuses[status.status_name] = tracker
			status_applied.emit(tracker)
			apply_status_modifiers(tracker)
		elif status.priority == tracker.status.priority:
			# Unit already has a status, use stacking rules in the tracker
			tracker.add_to_stacks(stacks)
			status_stacks_updated.emit(tracker)
	else:
		# New status
		tracker = StatusTracker.new(status, stacks)
		active_statuses[status.status_name] = tracker
		status_applied.emit(tracker)
		apply_status_modifiers(tracker)

func apply_status_modifiers(tracker: StatusTracker):
	var mods := tracker.modifiers
	for mod in mods:
		# Attach the modifier to the modifiers designated stat
		stat_manager.add_modifier(mod.stat_name, mod)

func _process(delta: float) -> void:
	for status_name in active_statuses.keys():
		var status_tracker := active_statuses[status_name]
		if not status_tracker.active(delta):
			stat_manager.remove_modifiers_from_source(status_name)
			status_removed.emit(status_tracker)
			active_statuses.erase(status_name)


# Data associated with the current state of each active status
class StatusTracker:
	var status: Status
	var stacks: int
	var _timer: float
	var modifiers: Array[StatModifier]
	
	func _init(new_status: Status, starting_stacks: int) -> void:
		status = new_status
		stacks = starting_stacks
		_timer = status.duration
		for mod in status.modifiers:
			var copy := mod.duplicate()
			copy.source = status.status_name
			modifiers.append(copy)
		update_scale()
	
	func add_to_stacks(incoming: int):
		match status.stack_type:
			Status.StackType.STACK:
				stacks = incoming if incoming > stacks else stacks
				_timer = status.duration
			Status.StackType.OVERWRITE:
				stacks = incoming
				_timer = status.duration
			Status.StackType.ADDITIVE:
				stacks += incoming
		update_scale()
	
	func active(delta: float) -> bool:
		_timer -= delta
		if _timer <= 0.0:
			stacks -= 1
			update_scale()
			_timer = status.duration
		return stacks > 0

	func update_scale() -> void:
		if not status.modifier_scales_with_stacks:
			return
		for mod in modifiers:
			mod.scale = stacks
