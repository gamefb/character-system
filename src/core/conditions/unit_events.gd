class_name UnitEvents
extends Node
## A set of events to be called to trigger an [EventBoost].
##
## No functionality is defined on its own. It is used as an event bus
## for different in-game events on each player rather than broadcast to the scene.
## An effect can trigger events on another unit.

## Trigger this signal to allow an [EventEffect] to trigger
## The [StatusManager] subscribes to this signal, then passes on the
## [enum EventType] and [EffectContext]. Each [Effect] can still decide
## if it should act depending on its own [Condition]
signal unit_event_occured(event_type: EventType, ctx: EffectContext)

## Convenient enum to pick from to subscribe to different events.
enum EventType {
	ON_ATTACK,
	ON_ATTACKED,
	ON_DAMAGE,
	ON_DAMAGED
}
