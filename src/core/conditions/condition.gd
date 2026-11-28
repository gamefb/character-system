@abstract
class_name Condition
extends Resource

static func all_pass(conditions: Array[Condition], ctx: EffectContext) -> bool:
	for condition in conditions:
		if not condition.check():
			return false
	return true

@abstract func check() -> bool
