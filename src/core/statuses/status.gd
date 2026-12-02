class_name Status
extends Resource

@export var status_name: StringName
@export var display_name: String
@export var duration: float = 10
@export_group("Stacking Behavior")
@export var max_stacks: int = 1
@export var stack_type: StackType = StackType.ADDITIVE
@export var priority: int = 0
@export_group("Modifiers")
@export var modifier_scales_with_stacks: bool = false
@export var modifiers: Array[StatModifier]

enum StackType {
	STACK,
	OVERWRITE,
	ADDITIVE
}
