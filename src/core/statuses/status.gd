class_name Status
extends Resource
## Something that can either provide a continous instantanious effect
## on units or the environment.
##
## Define a new status to apply buffs and debuffs.

## Defines how a new [Status] is being put onto a unit with the same priority
## and [member Status.status_name] should behave.
enum StackType {
	STACK,
	OVERWRITE,
	ADDITIVE
}

## The id of the [Status]. Others can have the same name, but
## stacking rules apply.
@export var status_name: StringName
## A human-readable name. Can be non-unique.
@export var display_name: String
## How long a single stack should last in seconds. Set to inf to have it
## never remove. It is effictively the "tick" rate of the [Status]
@export var duration: float = 10

@export_group("Stacking Behavior")
## Can be used to limit how many stacks can be applied to a unit.
@export var max_stacks: int = 1
## How will new stacks be applied to a [Status] that is already on a unit.
@export var stack_type: StackType = StackType.ADDITIVE
## If a [Status] is applied to a unit with a higher priority
## than an existing one, it will replace that current [Status]
@export var priority: int = 0

@export_group("Boosts and Effects")
## Allows a [Boost] and [Effect] scale with the number of stacks applied.
@export var modifier_scales_with_stacks: bool = false
## The array of [Boost]. These are always active if the [Condition] are met.
@export var boosts: Array[Boost]
## The array of [Effect] that can be triggered under certain [Condition]
## during a certain [UnitEvents]
@export var effects: Array[EventEffect]

@export_group("Lifecycle Effects")
## Effects that are triggered when a status is first applied.
@export var on_apply_effects: Array[Effect]
## Effects that are triggered when a stack of the [Status] expires.
@export var on_tick_effects: Array[Effect]
## Effects that are triggered when all stacks of a [Status] are removed.
@export var on_end_effect: Array[Effect]
