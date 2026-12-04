@abstract
class_name Condition
extends Resource
## A condition decides whether or not something can take effect
##
## The subject to be evaluated is set as either the target or the source.
## Then [method Condition.check] is defined in child classes to evaluate an
## [EffectContext] with your own logic.

## Define who is being evaluated in this condition.
enum Subject {
	## The target or "other" of an effect.
	TARGET,
	## The originator of an effect.
	SOURCE
}

## Helper function to evaluate an array of [Condition] against a single [EffectContext]
static func all_pass(conditions: Array[Condition], ctx: EffectContext) -> bool:
	for condition in conditions:
		if not condition._check(ctx):
			return false
	return true

## The main function that is be defined on each child [Condition] class.
## Accepts an [EffectContext] and
## returns a bool as to whether or not the condition has been met.
@abstract func _check(ctx: EffectContext) -> bool
	
