class_name UnitEvents
extends Node
## A set of events to be called to trigger an [EventEffect].
##
## No functionality is defined on its own. It is used as an event bus
## for different in-game events on each player rather than broadcast to the scene.
## An effect can trigger events on another unit.
## Different components should have a reference to this
## class if they wish to event unit events.

## Trigger this signal to allow an [EventEffect] to trigger
## The [StatusManager] subscribes to this signal, then passes on the
## [enum EventType] and [EffectContext]. Each [Effect] can still decide
## if it should act depending on its own [Condition]
signal unit_event_occurred(event_type: EventType, ctx: EffectContext)

## Convenient enum to pick from to subscribe to different events.
enum EventType {
	## The unit is about to deal damage
	ON_ATTACK,
	## The unit is about to receive damage
	ON_ATTACKED,
	## The unit has dealt damage
	ON_DAMAGE,
	## The unit has received damage
	ON_DAMAGED,
	## The unit has died
	ON_DEATH,
	## The unit has killed something
	ON_KILL
}
