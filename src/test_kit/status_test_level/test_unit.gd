class_name TestUnit
extends Node
## A bare-bones unit for the status test level.
##
## It carries the three component nodes a unit needs ([StatManager],
## [StatusManager], [UnitEvents]) and the properties that [StatBoost] and
## [HasStatusCondition] look up by name on a context's source or target.

const SCENE_PATH := "res://src/test_kit/status_test_level/test_unit.tscn"

@export var stat_manager: StatManager
@export var status_manager: StatusManager
@export var unit_events: UnitEvents

## Shortcut to this unit's health [Pool].
var health: Pool:
	get: return stat_manager.get_pool(&"health")

var is_dead: bool:
	get: return health.pool_value <= health.min_value


## Creates a unit from [constant SCENE_PATH] without adding it to the tree.
## Signals connected before it is added run ahead of the unit's own handlers.
static func create(unit_name: String) -> TestUnit:
	var unit := (load(SCENE_PATH) as PackedScene).instantiate() as TestUnit
	unit.name = unit_name
	return unit


## Creates a unit and adds it under [param parent].
static func spawn(parent: Node, unit_name: String) -> TestUnit:
	var unit := create(unit_name)
	parent.add_child(unit)
	return unit


## Applies [param status] to this unit on behalf of [param source].
## The context is built here, by whoever causes the status:
## source = the unit applying it, target = the unit receiving it.
func receive_status(status: Status, source: Node, stacks: int = 1) -> void:
	status_manager.apply_status(status, EffectContext.new(source, self), stacks)


## Emits [param event] on this unit's own bus.
func emit_event(event: UnitEvents.EventType, ctx: EffectContext) -> void:
	unit_events.unit_event_occurred.emit(event, ctx)


## Resolves one hit from this unit on [param victim] and emits every unit
## event along the way. One context is built for the hit and shared by all of
## its events: source = attacker, target = victim, amount = damage.
## Each event goes out on the bus of the unit it is named for.
func attack(victim: TestUnit, damage: float) -> EffectContext:
	var ctx := EffectContext.new(self, victim)
	ctx.amount = damage
	emit_event(UnitEvents.EventType.ON_ATTACK, ctx)
	victim.emit_event(UnitEvents.EventType.ON_ATTACKED, ctx)
	victim.health.pool_value -= ctx.amount
	emit_event(UnitEvents.EventType.ON_DAMAGE, ctx)
	victim.emit_event(UnitEvents.EventType.ON_DAMAGED, ctx)
	if victim.is_dead:
		victim.emit_event(UnitEvents.EventType.ON_DEATH, ctx)
		emit_event(UnitEvents.EventType.ON_KILL, ctx)
	return ctx
