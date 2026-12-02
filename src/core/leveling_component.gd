class_name LevelingComponent
extends Node

signal leveled_up(new_level: int, stat_points: int)
signal xp_changed(current_xp: int, required_xp: int)

@export var stats_manager: StatManager
@export var stat_points_per_level: int = 3
@export var base_xp_requirement: int = 100
@export var xp_growth: float = 1.5

var level: int = 1
var current_xp: int = 0
var available_stat_points: int = 0

func xp_for_level(lvl: int) -> int:
	return int(base_xp_requirement*pow(xp_growth, lvl-1))

func add_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_for_level(level):
		current_xp -= xp_for_level(level)
		level += 1
		available_stat_points += stat_points_per_level
		leveled_up.emit(level, available_stat_points)
	xp_changed.emit(current_xp, xp_for_level(level))

func allocate_points(stat_name: StringName) -> bool:
	if available_stat_points <= 0:
		return false
	var stat := stats_manager.get_stat(stat_name)
	if not stat or stat.max_upgrades == 0:
		return false
	var stat_leveled := stat._add_stat_point()
	if not stat_leveled:
		return false
	available_stat_points -= 1
	stat.value_changed.emit(stat.value)
	return true
