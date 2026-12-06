class_name EventEffect
extends Resource

@export var event: UnitEvents.EventType
@export var effect: Effect

func _on_event(ctx: EffectContext) -> void:
	if Condition.all_pass(effect.conditions, ctx):
		effect._execute(ctx)
