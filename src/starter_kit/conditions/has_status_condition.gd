class_name HasStatusCondition
extends Condition

@export var subject: Condition.Subject = Subject.TARGET
@export var status_name: StringName
@export var min_stacks: int = 1
@export var invert: bool = false

func _check(ctx: EffectContext) -> bool:
	var unit: Node = ctx.target if subject == Subject.TARGET else ctx.source
	if not is_instance_valid(unit):
		return false
	var status_manager: StatusManager = unit.get(&"status_manager") as StatusManager
	var has_status := false
	if status_manager and status_manager.active_statuses.has(status_name):
		has_status = status_manager.active_statuses[status_name].stacks >= min_stacks
	return has_status != invert
	
