@abstract
class_name Effect
extends Resource
## Abstract class that defines something that can happen in the game world.
## It's function is executed once and has no lingering effects.
##
## Inherit from this class and define [method Effect._execute] to define
## how an effect functions.
## Add an array of [Condition] to only allow an [Effect] to take place
## when specific parameters are met in an [EffectContext]

## The [Condition] set that needs to be set for an [Effect] to take place.
## Leave empty to always have an [Effect] trigger.
@export var conditions: Array[Condition]
## An optional parameter that allows the effect scale with the
## number of stacks if associated with a [Status]
var scale: int = 1 # TODO: MOVE SCALE FOR BOTH BOOST AND EFFECT INTO CONTEXT MAYBE?

## Helper function to apply an array of [Effect] used in other classes,
## such as in a [Status]
static func apply_all(effects: Array[Effect], ctx: EffectContext):
	for effect in effects:
		effect.apply(ctx)

## Check that all [Condition] are satisfied, then apply using [method Effect._execute]
## If no [Condition] are used, this always triggers.
func apply(ctx: EffectContext):
	if conditions.is_empty() or Condition.all_pass(conditions, ctx):
		_execute(ctx)

## The abstract function that defines what an [Effect] does in the game world.
## An [EffectContext] is passed for the [Effect] to act on.
@abstract func _execute(ctx: EffectContext) -> void
