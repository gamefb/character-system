class_name StatModifier
extends Resource

enum Type {
	FLAT,
	PERCENT
}

@export var stat_name: StringName
@export var type: Type = Type.FLAT
@export var value: float = 0.0:
	get: return value * scale
@export var source: String
@export var condition: Array[Condition]

var scale: int = 1:
	set(new_scale):
		if scale != new_scale:
			scale = new_scale
			emit_changed()