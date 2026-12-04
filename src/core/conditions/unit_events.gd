class_name UnitEvents
extends Node
## A set of events to be called to trigger an [EventBoost].
##
## No functionality is defined on its own. It is used as an event bus
## for different in-game events on each player rather than broadcast to the scene.
## An effect can trigger events on another unit.

## Triggered when a unit attacks another unit.
signal on_attack(ctx: EffectContext)
## Triggered when a unit is attacked by another unit.
signal on_attacked(ctx: EffectContext)
## Triggered when a unit damages another unit.
signal on_damage(ctx: EffectContext)
## Triggered when a unit is damaged by another unit.
signal on_damaged(ctx: EffectContext)

## Convenient enum to pick from to subscribe to different events.
enum EventType {
	ON_ATTACK,
	ON_ATTACKED,
	ON_DAMAGE,
	ON_DAMAGED
}

## Retrieve a [StringName] from an [enum UnitEvents.EventType].
## It can be used with [method Object.connect]
static func get_event_signal(type: EventType) -> StringName:
	return StringName(EventType.keys()[type].to_lower())
