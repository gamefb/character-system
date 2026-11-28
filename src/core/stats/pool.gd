class_name Pool
extends Stat

signal pool_changed(pool_value: float)

var pool_value: float:
	set(value):
		pool_value = clampf(value, min_value, base_value)
		pool_changed.emit(pool_value)

func utilize(amount: float) -> bool:
	if pool_value <= min_value or pool_value >= value:
		return false
	pool_value += amount
	return true
