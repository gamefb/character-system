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

# The boosts whose conditions currently pass
var _granted: Array[Boost]

func _init(new_status: Status, new_ctx: EffectContext, starting_stacks: int) -> void:
	status = new_status
	ctx = new_ctx
	stacks = mini(starting_stacks, status.max_stacks)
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
	# FIXME: NEED TO ALSO SHOW THAT AN APPLICATION FAILED
	_refresh_boosts()
	Effect.apply_all(status.on_apply_effects, ctx)
	
## Pass false to only revoke the boosts, without running on_end effects.
func end_status(run_effects: bool = true):
	for boost in _granted:
		boost.revoke()
	_granted.clear()
	if run_effects:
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
	stacks = mini(stacks, status.max_stacks)
	_update_scale()

func active(delta: float) -> bool:
	_refresh_boosts()
	_timer -= delta
	# A long frame can cover more than one duration, so tick once for each
	while _timer <= 0.0 and stacks > 0:
		_timer += status.duration
		stacks -= 1
		_update_scale()
		Effect.apply_all(status.on_tick_effects, ctx)
	return stacks > 0

# Grants the boosts whose conditions pass and revokes the ones whose
# conditions have stopped passing.
func _refresh_boosts() -> void:
	for boost in boosts:
		var passes := Condition.all_pass(boost.conditions, ctx)
		if passes == _granted.has(boost):
			continue
		if passes:
			boost.grant(ctx)
			_granted.append(boost)
		else:
			boost.revoke()
			_granted.erase(boost)

func _update_scale() -> void:
	if not status.modifier_scales_with_stacks:
		return
	ctx.magnitude = stacks
	for boost in boosts:
		boost.scale = stacks

# Events get their own function rather than broadcasting
# with an id to avoid every effect listening to every 
func on_unit_event(event_type: UnitEvents.EventType,ctx: EffectContext):
	for event_effect in status.effects:
		if event_effect.event == event_type:
			event_effect.effect.apply(ctx)
