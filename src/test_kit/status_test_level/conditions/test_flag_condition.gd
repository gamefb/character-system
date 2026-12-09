class_name TestFlagCondition
extends Condition
## Test condition that passes or fails on demand.

@export var passes: bool = true


func _check(_ctx: EffectContext) -> bool:
	return passes
