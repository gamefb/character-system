class_name StatBoost
extends Boost

@export var stat_name: StringName
@export var type: Stat.BonusType
@export var value: float

var _stat: Stat

var scaled_value: float:
	get: return value * scale

func grant(ctx: EffectContext) -> void:
	if not is_instance_valid(ctx.target):
		return
	var stats := ctx.target.get(&"stat_manager") as StatManager
	if not stats:
		return
	_stat = stats.get_stat(stat_name)
	if _stat:
		_stat.add_boost(self)

func revoke(ctx: EffectContext) -> void:
	if _stat:
		_stat.remove_boost(self)
		_stat = null
