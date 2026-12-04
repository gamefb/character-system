@abstract
class_name Condition
extends Resource

enum Subject {
	TARGET,
	SOURCE
}

static func all_pass(conditions: Array[Condition], ctx: EffectContext) -> bool:
	for condition in conditions:
		if not condition.check(ctx):
			return false
	return true

@abstract func check(ctx: EffectContext) -> bool
	
