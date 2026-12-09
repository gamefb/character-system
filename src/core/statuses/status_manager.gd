class_name StatusManager
extends Node

signal status_applied(status: StatusTracker)
signal status_removed(status: StatusTracker)
signal status_stacks_updated(status: StatusTracker)

@export var stat_manager: StatManager
@export var unit_events: UnitEvents

var active_statuses: Dictionary[StringName, StatusTracker]

func _ready() -> void:
	unit_events.unit_event_occurred.connect(_on_unit_event)

func apply_status(status: Status, ctx: EffectContext, stacks: int = 1) -> void:
	var tracker: StatusTracker
	if active_statuses.has(status.status_name):
		# Unit already has this status
		tracker = active_statuses[status.status_name]
		if status.priority > tracker.status.priority:
			# Incoming status has higher priority
			tracker.end_status()
			status_removed.emit(tracker)
			tracker = StatusTracker.new(status, ctx.for_status(get_parent()), stacks)
			active_statuses[status.status_name] = tracker
			tracker.apply_status()
			status_applied.emit(tracker)
		elif status.priority == tracker.status.priority: 
			# Status has same priority, stack
			tracker.add_to_stacks(stacks)
			status_stacks_updated.emit(tracker)
	else: # This is a completely new status
		# The status keeps its own context, aimed at this manager's unit
		tracker = StatusTracker.new(status, ctx.for_status(get_parent()), stacks)
		active_statuses[status.status_name] = tracker
		tracker.apply_status()
		status_applied.emit(tracker)

func _process(delta: float) -> void:
	# Count down statuses that are timed
	for status_name in active_statuses.keys():
		var tracker := active_statuses[status_name]
		var stacks_before := tracker.stacks
		if not tracker.active(delta):
			tracker.end_status()
			active_statuses.erase(status_name)
			status_removed.emit(tracker)
		elif tracker.stacks != stacks_before:
			status_stacks_updated.emit(tracker)

func _on_unit_event(event_type: UnitEvents.EventType, ctx: EffectContext):
	# Stop effects from triggering each other forever
	if ctx.depth() >= EffectContext.MAX_DEPTH:
		return
	for tracker in active_statuses.values():
		var t: StatusTracker = tracker
		t.on_unit_event(event_type, ctx)

func _notification(what: int) -> void:
	# Revoke boosts when this node is freed, so a unit that dies with an
	# active status does not leave its Stat and boosts holding each other.
	# on_end effects are skipped: the unit they would act on is going away.
	if what == NOTIFICATION_PREDELETE:
		for tracker in active_statuses.values():
			tracker.end_status(false)
