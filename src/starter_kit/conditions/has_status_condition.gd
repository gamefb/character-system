class_name HasStatusCondition
extends Condition

@export var subject: Condition.Subject = Subject.TARGET
@export var status_name: StringName
@export var min_stacks: int = 1
@export var invert: bool = false

func _check(ctx: EffectContext) -> bool:
	var unit: Node = ctx.target if subject == Subject.TARGET else ctx.source
	if not is_instance_valid(unit):
		return false if not invert else true
	var status_manager: StatusManager = unit.get(&"status_manager") as StatusManager
	if status_manager and status_manager.active_statuses.has(status_name):
		var has_status: bool = status_manager.active_statuses[status_name].stacks >= min_stacks
		return has_status if not invert else not has_status
	# Failsafe
	return false if not invert else true 
	
