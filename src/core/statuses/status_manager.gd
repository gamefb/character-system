class_name StatusManager
extends Node

@export var stat_manager: StatManager

var active_statuses: Dictionary[StringName, StatusTracker]

func apply_status(status: Status, stacks: int = 1) -> void:
	var tracker: StatusTracker
	if active_statuses.has(status.status_name):
		# Status already in use
		tracker = active_statuses[status.status_name]
		# TODO: IF A STACK ALREADY EXISTS, THIS SHOULD HANDLE A NEW STATUS COMING IN WITH HIGHER PRIORITY
		tracker.add_to_stacks(stacks)
	else:
		# New status
		tracker = StatusTracker.new(status, stacks)
		active_statuses[status.status_name] = tracker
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
		# TODO: ADD IN PRIORITY STACKING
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
