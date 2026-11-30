class_name Status
extends Resource

@export var status_name: StringName
@export var display_name: String
@export var duration: float = 10
@export_group("Stacking Behavior")
@export var stack_type: StackType
@export var priority: int
@export_group("Modifiers")
@export var modifier_scales_with_stacks: bool = false
@export var modifiers: Array[StatModifier]

enum StackType {
	STACK,
	OVERWRITE,
	ADDITIVE
}
