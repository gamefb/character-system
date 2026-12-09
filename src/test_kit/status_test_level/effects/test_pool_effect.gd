class_name TestPoolEffect
extends Effect
## Test effect that adds [member amount] to a [Pool]. Negative is damage.

@export var pool_name: StringName = &"health"
@export var amount: float = -5.0
## Whose pool changes: the context's target or its source.
@export var subject: Condition.Subject = Condition.Subject.TARGET


func _execute(ctx: EffectContext) -> void:
	var unit: Node = ctx.target if subject == Condition.Subject.TARGET else ctx.source
	if unit == null:
		return
	var stats := unit.get(&"stat_manager") as StatManager
	if stats == null:
		return
	var pool := stats.get_pool(pool_name)
	if pool:
		pool.pool_value += amount * scale
