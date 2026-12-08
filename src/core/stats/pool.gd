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
## If the [Pool] [member value] changes, the [member pool_value]
## tries to keep the same proportion to the max.
@export var keep_fraction: bool = false

var _last_max: float = 0.0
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
	_last_max = value

## Called to change [member Pool.pool_value] and returns a bool
## stating whether or not the value has been adjusted.
func utilize(amount: float) -> bool:
	if pool_value <= min_value or pool_value >= value:
		return false
	var old_value = pool_value
	pool_value += amount
	return not is_equal_approx(pool_value, old_value)

## Recalculate [member static_adds_cache] and [member static_muls_cache]
func _recalculate_cache() -> void:
	super()
	_fit_to_maximum()

## 
func _fit_to_maximum() -> void:
	var new_max := value
	if keep_fraction and _last_max > 0.0:
		if not is_equal_approx(new_max, _last_max):
			pool_value = pool_value / _last_max * new_max
	# After value changes, pool_value does not necessarily clamp to the new value
	elif pool_value > new_max:
		pool_value = new_max
	_last_max = new_max
