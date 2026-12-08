class_name EquipmentManager
extends Node
## A [Node] that tracks what one unit has equipped.
##
## Equipping an [Equipment] applies its statuses through 
## the [StatusManager] and unequipping removes them.
## [Equipment] can be applied on different [enum EquipmentSlot]

## Defines the types of equipment slots available.
enum EquipmentSlot {
	HAND,
	HELMET,
	CHEST,
	BOOTS,
	RING
}

## Fires when a piece of [Equipment] has been put into an [enum EquipmentSlot]
signal item_equipped(slot: EquipmentSlot, item: Equipment)
## Fires when a piece of [Equipment] 
## has been removed from an [enum EquipmentSlot]
signal item_unequipped(slot: EquipmentSlot, item: Equipment)

## Reference to the unit's [StatManager]
@export var stat_manager: StatManager
## Reference to the unit's [StatusManager]
@export var status_manager: StatusManager
## The list of equipment currently equipped in each slot.
var equipped: Dictionary[EquipmentSlot, Equipment]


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
