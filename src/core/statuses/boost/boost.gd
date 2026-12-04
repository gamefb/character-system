@abstract
class_name Boost
extends Resource
## The base class utilized to define a continuous change to a unit.
##
## Unlike an [Effect], a [Boost] is applied continously to a unit with optional
## [Condition].

## A unique id for each boost.
@export var boost_name: StringName
## Used to only allow a boost to take effect when a [Condition] is met.
@export var conditions: Array[Condition]

## Tracks the source so that it can be removed later if the source revokes it.
var source: StringName
## Can scale the effect if scaling is enabled.
var scale: int = 1:
	set(new_scale):
		if scale != new_scale:
			scale = new_scale
			emit_changed()

## The function that must be defined to define how the boost is granted to the unit.
@abstract func grant(ctx: EffectContext)
## Defines how the granted [Boost] is removed from the unit.
@abstract func revoke()
