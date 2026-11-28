@abstract
class_name Effect
extends Resource

@export var conditions: Array[Condition]

static func apply_all(effects: Array[Effect], ctx: EffectContext):
	for effect in effects:
		effect.apply(ctx)

# Check that all conditions are met, then apply the condition
func apply(ctx: EffectContext):
	if conditions.is_empty() or Condition.all_pass(conditions, ctx):
		_execute(ctx)

@abstract func _execute(ctx: EffectContext) -> void
