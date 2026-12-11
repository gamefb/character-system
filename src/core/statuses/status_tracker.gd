class_name StatusTracker
extends RefCounted

# Basic Info
var status: Status
var stacks: int
var _timer: float

# Always active
var boosts: Array[Boost]
var event_effects: Array[EventEffect]

# Lifecycle effects
var on_apply_effects: Array[Effect]
var on_tick_effects: Array[Effect]
var on_end_effects: Array[Effect]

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
	# Handle on lifecycle effects
	for effect in status.on_apply_effects:
		pass
	for effect in status.on_tick_effects:
		pass
	for effect in status.on_end_effect:
		pass
	_update_scale()

func apply_status():
	for boost in boosts:
		if Condition.all_pass(boost.conditions, ctx):
			# FIXME: THIS ONLY DOES ON APPLY, NEED TO ALSO SHOW THAT AN APPLICATION FAILED
			# TODO: APPLY CONDITIONAL BOOSTS AS THEY BECOME APPLICABLE
			boost.grant(ctx)
	Effect.apply_all(status.on_apply_effects, ctx)
	
func end_status():
	for boost in boosts:
		boost.revoke()
	# TODO: WHAT CTX SHOULD EVEN BE PASSED HERE?
	Effect.apply_all(status.on_end_effect, ctx)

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
	_update_scale()

## Takes a delta time and checks to see if the [Status] associated
## is still active while also adjusting stacks and applying [Effect]
## that are in [member on_tick_effects]
func active(delta: float) -> bool:
	_timer -= delta
	# Check if boost conditions are still met
	for boost in status.boosts:
		if Condition.all_pass(boost.conditions, ctx):
			boost.grant(ctx)
		else:
			boost.revoke()
	if _timer <= 0.0:
		stacks -= 1
		_update_scale()
		Effect.apply_all(status.on_tick_effects, ctx)
		_timer = status.duration
	return stacks > 0

func _update_scale() -> void:
	if not status.modifier_scales_with_stacks:
		return
	for boost in boosts:
		boost.scale = stacks

# Events get their own function rather than broadcasting
# with an id to avoid every effect listening to every 
func on_unit_event(event_type: UnitEvents.EventType, ctx: EffectContext):
	for event_effect in status.effects:
		if event_effect.event == event_type:
			event_effect.effect.apply(ctx)
