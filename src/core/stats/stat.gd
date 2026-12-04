class_name Stat
extends Resource

signal value_changed(new_value: float)

enum BonusType {
	FLAT,
	PERCENT
}

@export_group("Stat Info")
@export var stat_name: StringName
@export var display_name: String
@export_group("Stat Values")
@export var base_value: float = 10
@export var min_value: float = 0.0
@export var max_value: float = INF
@export var is_integer: bool
@export_group("Upgrades")
@export_range(0,999,1) var max_upgrades: int = 0
@export var value_per_upgrade: float = 0.0

var boosts: Array[StatBoost]

# A cache for modifiers introduced by statuses and passives
var static_adds_cache: float = 0
var static_muls_cache: float = 0
var value: float:
	get:
		return clampf(base_value*(1+static_muls_cache)+static_adds_cache,
				min_value, max_value)

func setup() -> void:
	pass

func add_boost(boost: StatBoost) -> void:
	if boost in boosts:
		return
	boosts.append(boost)
	boost.changed.connect(_recalculate)
	_recalculate()

func remove_boost(boost:StatBoost) -> void:
	if boost not in boosts:
		return
	boosts.erase(boost)
	boost.changed.disconnect(_recalculate)
	_recalculate()

func _recalculate() -> void:
	var adds := 0.0
	var muls := 0.0
	for boost in boosts:
		match boost.type:
			BonusType.FLAT:
				adds += boost.scaled_value
			BonusType.PERCENT:
				muls += boost.scaled_value
	static_adds_cache = adds
	static_muls_cache = muls
	value_changed.emit(value)
