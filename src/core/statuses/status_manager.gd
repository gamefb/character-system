class_name StatusManager
extends Node

@export var stat_manager: StatManager

var active_statuses: Dictionary[StringName, StatusTracker] # {status, stacks, timer}

func apply_status(status: Status, stacks: int = 1) -> void:
	# Apply modifiers
	for mod in status.modifiers:
		mod.source = status.status_name
		# Attach the modifier to the modifiers designated stat
		stat_manager.add_modifier(mod.stat_name, mod)
	if active_statuses.has(status.status_name):
		active_statuses[status.status_name].add_to_stacks(stacks)
	else:
		active_statuses[status.status_name] = StatusTracker.new(status, stacks)

func _process(delta: float) -> void:
	for status_name in active_statuses.keys():
		var status_tracker := active_statuses[status_name]
		if not status_tracker.active(delta):
			stat_manager.remove_modifiers_from_source(status_name)
			active_statuses.erase(status_name)

class StatusTracker:
	var status: Status
	var stacks: int
	var _timer: float
	
	func _init(new_status: Status, starting_stacks: int) -> void:
		status = new_status
		stacks = starting_stacks
		_timer = status.duration
	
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
	
	func active(delta: float) -> bool:
		_timer -= delta
		if _timer <= 0.0:
			stacks -= 1
			_timer = status.duration
		return stacks > 0
