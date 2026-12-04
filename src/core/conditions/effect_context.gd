class_name EffectContext
extends RefCounted

# How many status triggers may set each other off in a row before the chain is cut.
const MAX_DEPTH := 8

var source: Node
var target: Node
var magnitude: float = 1.0
var amount: float = 0.0
var tags: Array[StringName] = []
var from_status: bool = false
# The effect context that caused this effect context to exist.
var cause: EffectContext

func _init(effect_source: Node, effect_target: Node) -> void:
	source = effect_source if is_instance_valid(effect_source) else null
	target = effect_target if is_instance_valid(effect_target) else null
	
func depth() -> int:
	var count := 0
	var link := cause
	while link:
		count += 1
		link = link.cause
	return count
