class_name TestEmitEventEffect
extends Effect
## Test effect that emits a unit event on the context target's bus, using a
## child context whose [member EffectContext.cause] is the one it was given.
##
## Hooked to the same event it emits, it triggers itself. That is how the
## checks look for chain protection. [constant SAFETY_CAP] stops the loop if
## nothing else does.

const SAFETY_CAP := 16

## How many times any [TestEmitEventEffect] has run since the last reset.
static var runs: int = 0

@export var event: UnitEvents.EventType


func _execute(ctx: EffectContext) -> void:
	runs += 1
	if runs >= SAFETY_CAP or ctx.target == null:
		return
	var bus := ctx.target.get(&"unit_events") as UnitEvents
	if bus == null:
		return
	var child := EffectContext.new(ctx.source, ctx.target)
	child.amount = ctx.amount
	child.from_status = true
	child.cause = ctx
	bus.unit_event_occurred.emit(event, child)
