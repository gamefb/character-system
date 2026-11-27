class_name StatModifier
extends Resource

enum Type {
	FLAT,
	PERCENT
}

@export var stat_name: StringName
@export var type: Type = Type.FLAT
@export var value: float = 0.0
@export var source: String
@export var condition: Array[Condition]
