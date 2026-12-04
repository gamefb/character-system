class_name StatusManager
extends Node

signal status_applied(status: StatusTracker)
signal status_removed(status: StatusTracker)
signal status_stacks_updated(status: StatusTracker)

@export var stat_manager: StatManager

var active_statuses: Dictionary[StringName, StatusTracker]

func apply_status(status: Status, ctx: EffectContext, stacks: int = 1) -> void:
	var tracker: StatusTracker
	if active_statuses.has(status.status_name):
		# Unit already has this status
		tracker = active_statuses[status.status_name]
		if status.priority > tracker.status.priority:
			# Incoming status has higher priority
			tracker.end_status()
			status_removed.emit(tracker)
			tracker = StatusTracker.new(status, ctx, stacks)
			active_statuses[status.status_name] = tracker
			tracker.apply_status()
			status_applied.emit(tracker)
		elif status.priority == tracker.status.priority: 
			# Status has same priority, stack
			tracker.add_to_stacks(stacks)
			status_stacks_updated.emit(tracker)
	else: # This is a completely new status
		tracker = StatusTracker.new(status, ctx, stacks)
		active_statuses[status.status_name] = tracker
		tracker.apply_status()
		status_applied.emit(tracker)

func _process(delta: float) -> void:
	# Count down statuses that are timed
	for status_name in active_statuses.keys():
		var tracker := active_statuses[status_name]
		if not tracker.active(delta):
			tracker.end_status()
			status_removed.emit(tracker)
			active_statuses.erase(status_name)

func _notification(what: int) -> void:
	# Revoke boosts when this node is freed, so a unit that dies with an
	# active status does not leave its Stat and boosts holding each other.
	if what == NOTIFICATION_PREDELETE:
		for tracker in active_statuses.values():
			tracker.end_status()

# Data associated with the current state of each active status
class StatusTracker:
	var status: Status
	var stacks: int
	var _timer: float
	# TODO: MIGRATE MODIFIER TO GENERIC BOOSTS
	var boosts: Array[Boost]
	var ctx: EffectContext
	
	func _init(new_status: Status, new_ctx: EffectContext, starting_stacks: int) -> void:
		status = new_status
		ctx = new_ctx
		stacks = starting_stacks
		_timer = status.duration
		for boost in status.boosts:
			var copy := boost.duplicate() as Boost
			copy.source = status.status_name
			boosts.append(copy)
		update_scale()
	
	func apply_status():
		for boost in boosts:
			if Condition.all_pass(boost.conditions, ctx):
				# FIXME: THIS ONLY DOES ON APPLY, NEED TO ALSO SHOW THAT AN APPLICATION FAILED
				boost.grant(ctx)
		
	func end_status():
		for boost in boosts:
			boost.revoke(ctx)
	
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
		for boost in boosts:
			boost.scale = stacks
