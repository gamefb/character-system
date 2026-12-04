class_name Status
extends Resource

enum StackType {
	STACK,
	OVERWRITE,
	ADDITIVE
}

@export var status_name: StringName
@export var display_name: String
@export var duration: float = 10

@export_group("Stacking Behavior")
@export var max_stacks: int = 1
@export var stack_type: StackType = StackType.ADDITIVE
@export var priority: int = 0

@export_group("Boosts and Effects")
@export var modifier_scales_with_stacks: bool = false
@export var boosts: Array[Boost]
@export var effects: Array[EventEffect]

@export_group("Lifecycle Effects")
@export var on_apply_effects: Array[Effect]
@export var on_tick_effects: Array[Effect]
@export var on_end_effect: Array[Effect]
