class_name Stat
extends Resource
## The class that defines a [member Stat.value] that can be modified by
## an [Effect].
##
## This class defines a [member Stat.value] with a [member Stat.stat_name]
## that can be modified by an ephemeral [StatBoost].
## It can be utilized by obtaining a reference to this class through
## a reference to [Stat] obtained via [method StatManager.get_stat] or
## by calling [method StatManager.get_stat_value]

## Signal emitted when [member Stat.value] changes
signal value_changed(new_value: float)

## Defines what kind of behavior is allowed by a [StatBoost]
enum BonusType {
	FLAT,
	PERCENT
}

@export_group("Stat Info")
## A [StringName] that gives this stat an id that is unique among other [Stat]
@export var stat_name: StringName
## A human readable [String]. It does not need to be unique.
@export var display_name: String
@export_group("Stat Values")
## What a [member Stat.value] would be without any [StatBoost]
@export var base_value: float = 10
## The minimum value that [member Stat.value] can be after all [StatBoost]
@export var min_value: float = 0.0
## The maximum value that [member Stat.value] can be after all [StatBoost]
@export var max_value: float = INF
@export var is_integer: bool # TODO: IMPLEMENT THIS TO CHANGE STAT VALUE TO INT
@export_group("Upgrades")

## A register for different [StatBoost] given to it by a [Status] or other sources.
var boosts: Array[StatBoost]

## A cache for additives [StatBoost] introduced by statuses and passives that do not have [Condition]
var static_adds_cache: float = 0
## A cache for multipliers [StatBoost] introduced by statuses and passives that do not have [Condition]
var static_muls_cache: float = 0
## The defining value for a [Stat] that is read by other classes utlizing it.
var value: float:
	get:
		return clampf(base_value*(1+static_muls_cache)+static_adds_cache,
				min_value, max_value)

## A virtual function that can be defined to give behavior on initialization.
func setup() -> void:
	pass

## Adds a boost and recalculates cache.
func add_boost(boost: StatBoost) -> void:
	if boost in boosts:
		return
	boosts.append(boost)
	boost.changed.connect(_recalculate)
	_recalculate()

## Removes a boost and recalculates cache.
func remove_boost(boost:StatBoost) -> void:
	if boost not in boosts:
		return
	boosts.erase(boost)
	boost.changed.disconnect(_recalculate)
	_recalculate()

## Recalculates the cache.
func _recalculate() -> void:
	# TODO: HOW DOES THIS WORK WITH CONDITIONAL EFFECTS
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
