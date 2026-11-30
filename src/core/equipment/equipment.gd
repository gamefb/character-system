class_name Equipment
extends Resource

@export var equipment_name: StringName
@export var display_name: String
@export var modifiers: Array[StatModifier]
@export var equipment_slot: EquipmentManager.EquipmentSlot

# TODO: SUBSCRIBE TO THE STATUS MANAGER, IF STATUS THAT IT IS RESPONSIBLE FOR IS NOT PRESENT, RE-ADD IT