# TODO: CONSOLIDATE EVENTBOOST INTO BOOST SO THAT ANY BOOST CAN BE EVENT DRIVEN
# RIGHT NOW ALL SUBCLASSES CAN ONLY BE ONE OR THE OTHER
# TAKE OUT EFFECTS
class_name EventBoost
extends Boost
## A subclass of [Boost] that allows for an [Effect] or [Boost] to take effect.
## during a specifc [UnitEvent]

enum Who {
	SELF,
	OTHER
}

@export var event: UnitEvents.EventType
@export var event_conditions: Array[Condition]
@export var effects: Array[Effect]
@export var effects_target: Who = Who.OTHER

var _unit_events: UnitEvents
var connected_event: StringName
var _holder: Node

func grant(ctx: EffectContext):
	if not is_instance_valid(ctx.target):
		return
	for child in ctx.target.get_children():
		if child is UnitEvents:
			_unit_events = child
			break
	if not _unit_events:
		return
	connected_event = UnitEvents.get_event_signal(event)
	_holder = ctx.target
	_unit_events.connect(connected_event, _on_event)
	
func revoke():
	# TODO: NEED TO REMOVE THE BOOST FROM THE UNIT
	if _unit_events and _unit_events.is_connected(connected_event, _on_event):
		_unit_events.disconnect(connected_event, _on_event)
	_unit_events = null
	_holder = null
	
func _on_event(ctx: EffectContext):
	# TODO: ASSIGN A CONTEXT DEPTH AND COMPARE IT TO MAX DEPTH
	if not Condition.all_pass(event_conditions, ctx):
		return
	# Work out was not me in this exchange (was I the target or source)
	var other: Node = ctx.source if ctx.target == _holder else ctx.target
	# If the event is inteded for me, assign _holder, if it was intended for other, assign other
	var new_ctx := EffectContext.new(_holder,other if effects_target == Who.OTHER else _holder)
	new_ctx.cause = ctx
	ctx.from_status = true
	new_ctx.magnitude = scale
	Effect.apply_all(effects, new_ctx)
