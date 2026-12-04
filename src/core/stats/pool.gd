class_name Pool
extends Stat
## A subclass of [Stat] that has a [member Pool.pool_value] that can be changed constantly.
##
## This is the base class for a stat that has transient values that exist
## between a min and max value.
## Examples include health, stamina, mana, etc.

## Signal that is called when [member Pool.pool_value] changes.
signal pool_changed(pool_value: float)

## If set to true, the [member Pool.pool_value] is initialized at
## [member Stat.value]
@export var starts_full: bool = true
## The transient value that can be adjusted.
var pool_value: float:
	set(new_value):
		pool_value = clampf(new_value, min_value, value)
		pool_changed.emit(pool_value)

## Called on stat setup to allow for an [Effect] to take place before
## [member Pool.pool_value] is filled.
func setup() -> void:
	if starts_full:
		pool_value = value

## Called to change [member Pool.pool_value] and returns a bool
## stating whether or not the value has been adjusted.
func utilize(amount: float) -> bool:
	if pool_value <= min_value or pool_value >= value:
		return false
	pool_value += amount
	return true
