@abstract
class_name Boost
extends Resource

@export var boost_name: StringName
@export var conditions: Array[Condition]

var source: StringName
var scale: int = 1:
	set(new_scale):
		if scale != new_scale:
			scale = new_scale
			emit_changed()

@abstract func grant(ctx: EffectContext)
@abstract func revoke(ctx: EffectContext)
