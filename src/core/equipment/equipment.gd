class_name Equipment
extends Resource
## An item that keeps each [Status] in [member statuses] on its wearer for as
## long as it is equipped.
##
## An [Equipment] is shared between every unit that owns one, so it holds no
## per-unit state. The [EquipmentManager] of each unit does the tracking.

## The unique id of the equipment
@export var equipment_name: StringName
## The human-readable name. It does not need to be unique.
@export var display_name: String
## The array of statuses that this equipment grants the wielder.
## It will always reapply if a higher priority [Status]
@export var statuses: Array[Status]
## The slot that a piece of equipment will occupy in the [EquipmentManager]
@export var slot: EquipmentManager.EquipmentSlot
