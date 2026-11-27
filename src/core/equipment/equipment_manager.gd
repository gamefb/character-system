class_name EquipmentManager
extends Node

@export var stat_manager: StatManager

var equipped: Dictionary[EquipmentSlot, Equipment]

enum EquipmentSlot {
	HAND,
	HELMET,
	CHEST,
	BOOTS,
	RING
}

func equip(item: Equipment) -> void:
	if equipped.has(item.slot):
		unequip(item.slot)
	equipped[item.slot] = item
	for mod in item.modifiers:
		mod.source = item.equipment_name
		stat_manager.add_modifier(mod.stat_name, mod)

func unequip(slot: EquipmentSlot) -> void:
	if not equipped.has(slot):
		return
	var item: Equipment = equipped[slot]
	stat_manager.remove_modifiers_from_source(item.equipment_name)
	equipped.erase(slot)
	# FIXME: do something after removing the equipment
