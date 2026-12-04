class_name Pool
extends Stat

signal pool_changed(pool_value: float)

@export var starts_full: bool = true
var pool_value: float:
	set(new_value):
		pool_value = clampf(new_value, min_value, value)
		pool_changed.emit(pool_value)

func setup() -> void:
	if starts_full:
		pool_value = value

func utilize(amount: float) -> bool:
	if pool_value <= min_value:
		return false
	pool_value += amount
	return true
