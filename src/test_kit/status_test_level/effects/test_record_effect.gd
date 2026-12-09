class_name TestRecordEffect
extends Effect
## Test effect that only writes down that it ran, with a snapshot of the
## [EffectContext] it was handed.
##
## The checks and the on-screen log read [member records] to see which hooks
## fired and what context each one was given.

## Every run of every [TestRecordEffect], oldest first.
static var records: Array[Dictionary] = []

## Tells one recorder from another in [member records].
@export var label: StringName


static func count(with_label: StringName) -> int:
	var total := 0
	for record in records:
		if record.label == with_label:
			total += 1
	return total


## The newest record with this label, or an empty [Dictionary].
static func last(with_label: StringName) -> Dictionary:
	for i in range(records.size() - 1, -1, -1):
		if records[i].label == with_label:
			return records[i]
	return {}


## The labels of every record so far, in the order they ran.
static func labels() -> Array[StringName]:
	var all: Array[StringName] = []
	for record in records:
		all.append(record.label)
	return all


func _execute(ctx: EffectContext) -> void:
	records.append({
		label = label,
		ctx = ctx,
		source = ctx.source,
		target = ctx.target,
		amount = ctx.amount,
		magnitude = ctx.magnitude,
		from_status = ctx.from_status,
		depth = ctx.depth(),
		scale = scale,
	})
