class_name EffectContext
extends RefCounted
## An [EffectContext] stores information related to how an effect came to be.
##
## Various bits of information must be stored for an [Effect] to take place,
## [Condition] to evaluate, and [UnitEvents] to take place.
## Define one when using [method StatusManager.apply_status]

## Defines how many times an effect can trigger off of each other
## preventing a runaway event.
const MAX_DEPTH := 3

## The one that initiated the [EffectContext].
var source: Node:
	get:
		return source if is_instance_valid(source) else null
## The recipiant of an [Effect].
var target: Node:
	get:
		return target if is_instance_valid(target) else null
## If scaling is turned on for a [Status], it can be stored here.
var magnitude: float = 1.0
## The value passed by an [Effect]
var amount: float = 0.0
## Meta data of an [EffectContext]
var tags: Array[StringName] = []
## Used when an [Effect] is created indirectly by a [Status] and not a unit.
var from_status: bool = false
## The effect context that caused this effect context to exist.
## Used in conjunction with [constant EffectContext.MAX_DEPTH].
var cause: EffectContext

func _init(effect_source: Node, effect_target: Node) -> void:
	source = effect_source if is_instance_valid(effect_source) else null
	target = effect_target if is_instance_valid(effect_target) else null

## Returns the context a [Status] on [param holder] keeps for its own boosts
## and effects: a copy aimed at the holder, flagged [member from_status],
## with this context as its [member cause].
func for_status(holder: Node) -> EffectContext:
	var ctx := EffectContext.new(source, holder)
	ctx.amount = amount
	ctx.tags = tags.duplicate()
	ctx.from_status = true
	ctx.cause = self
	return ctx

## Used to evaluate the length of an [EffectContext] chain.
func depth() -> int:
	var count := 0
	var link := cause
	while link:
		count += 1
		link = link.cause
	return count
