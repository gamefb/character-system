class_name StatusTestChecks
extends RefCounted
## Automated checks for the status / boost / effect pipeline.
##
## Each scenario builds throwaway [TestUnit]s and [Status]es in code, moves
## time forward by calling [method StatusManager._process] itself, and records
## one PASS or FAIL line per check. Only the last check waits on real frames.

## One line of the report.
class Result:
	var section: String
	var name: String
	var passed: bool
	var detail: String

## Time step used by [method _advance]. It is a power of two so that stepping
## through a whole-second duration lands on exactly zero.
const STEP := 0.0625

const SPEED := &"walk_speed"
const HEALTH := &"health"

var results: Array[Result] = []

var _host: Node
var _section: String
var _units: Array[TestUnit] = []


## Runs every check. Units are parented to [param host] while they live.
func run(host: Node) -> void:
	_host = host
	results.clear()
	_stat_modifier_checks()
	_stacking_checks()
	_on_apply_checks()
	_on_tick_checks()
	_on_end_checks()
	_condition_checks()
	_unit_event_checks()
	_context_checks()
	await _real_time_check()


func failed_count() -> int:
	var failed := 0
	for result in results:
		if not result.passed:
			failed += 1
	return failed


func summary() -> String:
	var failed := failed_count()
	return "%d checks: %d passed, %d failed" % [results.size(), results.size() - failed, failed]


## The report as plain text, for the console.
func to_text() -> String:
	var lines := PackedStringArray()
	var section := ""
	for result in results:
		if result.section != section:
			section = result.section
			lines.append("")
			lines.append("== %s ==" % section)
		var line := "[%s] %s" % ["PASS" if result.passed else "FAIL", result.name]
		if not result.passed and not result.detail.is_empty():
			line += "  ->  " + result.detail
		lines.append(line)
	lines.append("")
	lines.append(summary())
	return "\n".join(lines)


## The report as BBCode, for a [RichTextLabel].
func to_bbcode() -> String:
	var lines := PackedStringArray()
	var section := ""
	for result in results:
		if result.section != section:
			section = result.section
			if not lines.is_empty():
				lines.append("")
			lines.append("[b]%s[/b]" % section)
		if result.passed:
			lines.append("[color=#6fcf97]PASS[/color]  %s" % result.name)
		else:
			var line := "[color=#ff6b6b]FAIL[/color]  %s" % result.name
			if not result.detail.is_empty():
				line += "\n          [color=#ffb4a8]%s[/color]" % result.detail
			lines.append(line)
	return "\n".join(lines)


#region Scenarios

func _stat_modifier_checks() -> void:
	_section = "Stat modifiers"

	# Flat boost, its signal, and removal when the status runs out.
	var unit := _unit("Unit")
	var status := _status(&"flat")
	status.boosts.append(_flat(SPEED, 4.0))
	var seen: Array[float] = []
	unit.stat_manager.stat_changed.connect(func(stat_name: StringName, value: float) -> void:
		if stat_name == SPEED:
			seen.append(value)
	)
	unit.receive_status(status, unit)
	_check_equal("flat boost adds to the stat (5 + 4 = 9)", _speed(unit), 9.0)
	_advance(unit, 1.0)
	_check_equal("boost is removed when the status ends (back to 5)", _speed(unit), 5.0)
	_check("StatManager.stat_changed fires on grant and on revoke",
			seen.size() >= 2 and seen.has(9.0) and seen.back() == 5.0,
			"values seen: %s" % [seen])
	_reset()

	unit = _unit("Unit")
	status = _status(&"percent")
	status.boosts.append(_percent(SPEED, 0.5))
	unit.receive_status(status, unit)
	_check_equal("percent boost multiplies the base (5 x 1.5 = 7.5)", _speed(unit), 7.5)
	_reset()

	unit = _unit("Unit")
	status = _status(&"mixed")
	status.boosts.append(_flat(SPEED, 4.0))
	status.boosts.append(_percent(SPEED, 0.5))
	unit.receive_status(status, unit)
	_check_equal("percent applies before flat (5 x 1.5 + 4 = 11.5)", _speed(unit), 11.5)
	_reset()

	unit = _unit("Unit")
	var ten := _status(&"ten percent")
	ten.boosts.append(_percent(SPEED, 0.1))
	var twenty := _status(&"twenty percent")
	twenty.boosts.append(_percent(SPEED, 0.2))
	unit.receive_status(ten, unit)
	unit.receive_status(twenty, unit)
	_check_equal("percent boosts from two statuses multiply (5 x 1.1 x 1.2 = 6.6)", _speed(unit), 6.6)
	_reset()

	unit = _unit("Unit")
	status = _status(&"boots", INF)
	status.boosts.append(_flat(SPEED, 4.0))
	unit.receive_status(status, unit)
	unit.status_manager._process(100000.0)
	_check("permanent status (duration = inf) keeps its boost",
			_has(unit, &"boots") and is_equal_approx(_speed(unit), 9.0),
			"walk_speed %s" % _speed(unit))
	_reset()

	unit = _unit("Unit")
	status = _status(&"vigor")
	status.boosts.append(_flat(HEALTH, 50.0))
	unit.receive_status(status, unit)
	_check_equal("boost raises a Pool's maximum (100 + 50 = 150)", unit.health.value, 150.0)
	unit.health.pool_value = 150.0
	_advance(unit, 1.0)
	_check("a Pool's current value is clamped when its maximum drops back",
			is_equal_approx(unit.health.value, 100.0) and is_equal_approx(unit.health.pool_value, 100.0),
			"maximum %s, current %s" % [unit.health.value, unit.health.pool_value])
	_reset()

	unit = _unit("Unit")
	status = _status(&"haste")
	status.max_stacks = 5
	status.modifier_scales_with_stacks = true
	status.boosts.append(_flat(SPEED, 4.0))
	unit.receive_status(status, unit, 3)
	_check_equal("boost scales with stacks when the status asks for it (5 + 3 x 4 = 17)", _speed(unit), 17.0)
	_advance(unit, 1.0)
	_check_equal("boost shrinks as a stack expires (17 -> 13)", _speed(unit), 13.0)
	unit.receive_status(status, unit)
	_check_equal("boost grows when a stack is added later (13 -> 17)", _speed(unit), 17.0)
	_reset()

	unit = _unit("Unit")
	status = _status(&"flat stacks")
	status.max_stacks = 5
	status.boosts.append(_flat(SPEED, 4.0))
	unit.receive_status(status, unit, 3)
	_check_equal("stacks do not scale the boost unless the status asks for it", _speed(unit), 9.0)
	_reset()

	var first := _unit("First")
	var second := _unit("Second")
	status = _status(&"haste")
	status.max_stacks = 5
	status.modifier_scales_with_stacks = true
	status.boosts.append(_flat(SPEED, 4.0))
	first.receive_status(status, first, 2)
	second.receive_status(status, second, 1)
	_check("the same Status on two units is tracked separately (13 and 9)",
			is_equal_approx(_speed(first), 13.0) and is_equal_approx(_speed(second), 9.0),
			"first %s, second %s" % [_speed(first), _speed(second)])
	_reset()


func _stacking_checks() -> void:
	_section = "Stacking"

	var unit := _unit("Unit")
	var status := _status(&"additive")
	status.max_stacks = 5
	status.stack_type = Status.StackType.ADDITIVE
	unit.receive_status(status, unit, 1)
	_advance(unit, 0.5)
	unit.receive_status(status, unit, 2)
	_check_equal("ADDITIVE adds the incoming stacks (1 + 2 = 3)", _stacks(unit, &"additive"), 3)
	_advance(unit, 0.5)
	_check_equal("ADDITIVE leaves the timer running (a stack still expires on time)", _stacks(unit, &"additive"), 2)
	_reset()

	unit = _unit("Unit")
	status = _status(&"stack")
	status.max_stacks = 9
	status.stack_type = Status.StackType.STACK
	unit.receive_status(status, unit, 3)
	unit.receive_status(status, unit, 1)
	var kept := _stacks(unit, &"stack")
	unit.receive_status(status, unit, 5)
	_check("STACK keeps the higher stack count (3 then 1 stays 3, then 5 gives 5)",
			kept == 3 and _stacks(unit, &"stack") == 5,
			"after 1: %d, after 5: %d" % [kept, _stacks(unit, &"stack")])
	_reset()

	_check("STACK refreshes the timer", _reapplying_refreshes_timer(Status.StackType.STACK))
	_reset()

	unit = _unit("Unit")
	status = _status(&"overwrite")
	status.max_stacks = 9
	status.stack_type = Status.StackType.OVERWRITE
	unit.receive_status(status, unit, 3)
	unit.receive_status(status, unit, 1)
	_check_equal("OVERWRITE replaces the stack count (3 then 1 gives 1)", _stacks(unit, &"overwrite"), 1)
	_reset()

	_check("OVERWRITE refreshes the timer", _reapplying_refreshes_timer(Status.StackType.OVERWRITE))
	_reset()

	unit = _unit("Unit")
	status = _status(&"capped")
	status.max_stacks = 2
	unit.receive_status(status, unit, 5)
	_check_equal("max_stacks caps the stacks a status starts with (5 applied, cap 2)", _stacks(unit, &"capped"), 2)
	_reset()

	unit = _unit("Unit")
	for i in 5:
		unit.receive_status(status, unit)
	_check_equal("max_stacks caps stacks added later (5 x 1 applied, cap 2)", _stacks(unit, &"capped"), 2)
	_reset()

	unit = _unit("Unit")
	status = _status(&"signals")
	status.max_stacks = 5
	var seen := {applied = 0, updated = 0, removed = 0}
	unit.status_manager.status_applied.connect(func(_tracker: StatusTracker) -> void: seen.applied += 1)
	unit.status_manager.status_stacks_updated.connect(func(_tracker: StatusTracker) -> void: seen.updated += 1)
	unit.status_manager.status_removed.connect(func(_tracker: StatusTracker) -> void: seen.removed += 1)
	unit.receive_status(status, unit)
	unit.receive_status(status, unit)
	var after_adding: int = seen.updated
	_advance(unit, 1.0)
	var after_expiry: int = seen.updated
	_advance(unit, 1.0)
	_check("status_applied and status_removed each fire once",
			seen.applied == 1 and seen.removed == 1,
			"applied %d, removed %d" % [seen.applied, seen.removed])
	_check_equal("status_stacks_updated fires when a stack is added", after_adding, 1)
	_check("status_stacks_updated fires when a stack expires",
			after_expiry > after_adding,
			"not emitted when the timer removes a stack")
	_reset()


func _on_apply_checks() -> void:
	_section = "On apply"

	var caster := _unit("Caster")
	var unit := _unit("Unit")
	var status := _status(&"marked")
	status.max_stacks = 5
	status.on_apply_effects.append(_recorder(&"apply"))
	var ctx := EffectContext.new(caster, unit)
	ctx.amount = 7.0
	unit.status_manager.apply_status(status, ctx)
	_check_equal("on_apply effect runs when the status is first applied", _count(&"apply"), 1)
	var record := _last(&"apply")
	_check("on_apply gets the context passed to apply_status (source, target, amount)",
			record.get("source") == caster and record.get("target") == unit and record.get("amount") == 7.0,
			_describe(record))
	unit.receive_status(status, caster)
	_check_equal("on_apply does not run again when a stack is added", _count(&"apply"), 1)
	_reset()

	unit = _unit("Unit")
	status = _status(&"vigor")
	status.boosts.append(_flat(HEALTH, 50.0))
	status.on_apply_effects.append(_pool_change(50.0))
	unit.receive_status(status, unit)
	_check_equal("boosts are granted before on_apply effects run (a 50 heal lands on the raised max of 150)",
			unit.health.pool_value, 150.0)
	_reset()


func _on_tick_checks() -> void:
	_section = "On tick"

	var caster := _unit("Caster")
	var unit := _unit("Unit")
	var status := _status(&"dot")
	status.max_stacks = 5
	status.on_tick_effects.append(_recorder(&"tick"))
	unit.receive_status(status, caster, 3)
	_advance(unit, 1.0 - STEP)
	_check_equal("on_tick does not run before the duration is up", _count(&"tick"), 0)
	_advance(unit, STEP)
	_check_equal("on_tick runs when the duration is up", _count(&"tick"), 1)
	var record := _last(&"tick")
	_check("on_tick gets the context the status was applied with (source, target)",
			record.get("source") == caster and record.get("target") == unit,
			_describe(record))
	_advance(unit, 2.0)
	_check_equal("on_tick runs once per stack that expires (3 stacks, 3 ticks)", _count(&"tick"), 3)
	_reset()

	unit = _unit("Unit")
	status = _status(&"poison")
	status.max_stacks = 5
	status.on_tick_effects.append(_pool_change(-5.0))
	unit.receive_status(status, unit, 3)
	_advance(unit, 3.0)
	_check_equal("an on_tick effect can change the target (3 ticks of 5 damage: 100 -> 85)",
			unit.health.pool_value, 85.0)
	_reset()

	unit = _unit("Unit")
	status = _status(&"dot")
	status.max_stacks = 5
	status.on_tick_effects.append(_recorder(&"tick"))
	unit.receive_status(status, unit, 3)
	unit.status_manager._process(3.0)
	_check_equal("a frame longer than the duration does not swallow ticks (3 stacks of 1s, one 3s frame)",
			_count(&"tick"), 3)
	_reset()


func _on_end_checks() -> void:
	_section = "On end"

	var caster := _unit("Caster")
	var unit := _unit("Unit")
	var status := _status(&"curse")
	status.max_stacks = 5
	status.on_tick_effects.append(_recorder(&"tick"))
	status.on_end_effect.append(_recorder(&"end"))
	unit.receive_status(status, caster, 2)
	_advance(unit, 1.0)
	_check_equal("on_end does not run while stacks remain", _count(&"end"), 0)
	_advance(unit, 1.0)
	_check_equal("on_end runs once when the last stack expires", _count(&"end"), 1)
	_check("the last on_tick runs before on_end",
			_ran_exactly([&"tick", &"tick", &"end"]),
			"order was %s" % [TestRecordEffect.labels()])
	var record := _last(&"end")
	_check("on_end gets the context the status was applied with (source, target)",
			record.get("source") == caster and record.get("target") == unit,
			_describe(record))
	_advance(unit, 2.0)
	_check("the status is gone afterwards and on_end does not repeat",
			not _has(unit, &"curse") and _count(&"end") == 1)
	_reset()

	unit = _unit("Unit")
	var weak := _status(&"armor", INF)
	weak.boosts.append(_flat(SPEED, 1.0))
	weak.on_end_effect.append(_recorder(&"weak end"))
	var strong := _status(&"armor", INF)
	strong.priority = 1
	strong.boosts.append(_flat(SPEED, 4.0))
	strong.on_apply_effects.append(_recorder(&"strong apply"))
	unit.receive_status(weak, unit)
	unit.receive_status(strong, unit)
	_check_equal("a higher-priority status with the same name ends the old one (its on_end runs)",
			_count(&"weak end"), 1)
	_check("the replacement is applied in its place (its on_apply runs, boost 5 + 4 = 9)",
			_count(&"strong apply") == 1 and is_equal_approx(_speed(unit), 9.0),
			"on_apply ran %d times, walk_speed %s" % [_count(&"strong apply"), _speed(unit)])
	unit.receive_status(weak, unit)
	_check("a lower-priority status with the same name is ignored",
			_count(&"weak end") == 1 and is_equal_approx(_speed(unit), 9.0),
			"walk_speed %s" % _speed(unit))
	_reset()


func _condition_checks() -> void:
	_section = "Conditions"

	var gate := TestFlagCondition.new()
	var gated := _recorder(&"gated")
	gated.conditions.append(gate)
	var status := _status(&"gated")
	status.on_apply_effects.append(gated)
	gate.passes = false
	var blocked_unit := _unit("Blocked")
	blocked_unit.receive_status(status, blocked_unit)
	var blocked := _count(&"gated")
	gate.passes = true
	var allowed_unit := _unit("Allowed")
	allowed_unit.receive_status(status, allowed_unit)
	_check("an effect is skipped when its condition fails and runs when it passes",
			blocked == 0 and _count(&"gated") == 1,
			"ran %d times while blocked, %d in total" % [blocked, _count(&"gated")])
	_reset()

	var unit := _unit("Unit")
	gate = TestFlagCondition.new()
	gate.passes = false
	var boost := _flat(SPEED, 4.0)
	boost.conditions.append(gate)
	status = _status(&"conditional", INF)
	status.boosts.append(boost)
	unit.receive_status(status, unit)
	_check_equal("a boost whose condition fails at apply time is not granted", _speed(unit), 5.0)
	gate.passes = true
	unit.status_manager._process(STEP)
	_check_equal("that boost is granted once its condition starts passing", _speed(unit), 9.0,
			"README known gap: conditions are only checked on apply")
	_reset()

	unit = _unit("Unit")
	gate.passes = true
	unit.receive_status(status, unit)
	gate.passes = false
	unit.status_manager._process(STEP)
	_check_equal("a granted boost is removed when its condition stops passing", _speed(unit), 5.0,
			"README known gap: conditions are only checked on apply")
	_reset()

	var mark := _status(&"mark", INF)
	var needs_mark := HasStatusCondition.new()
	needs_mark.status_name = &"mark"
	var with_mark := _unit("WithMark")
	with_mark.receive_status(mark, with_mark)
	with_mark.receive_status(_follow_up(&"with mark", needs_mark), with_mark)
	_check_equal("HasStatusCondition passes when the target has the status", _count(&"with mark"), 1)
	var without_mark := _unit("WithoutMark")
	without_mark.receive_status(_follow_up(&"without mark", needs_mark), without_mark)
	_check_equal("HasStatusCondition fails when the target lacks the status", _count(&"without mark"), 0,
			"README known gap: it returns true when the status is absent")
	var lacks_mark := HasStatusCondition.new()
	lacks_mark.status_name = &"mark"
	lacks_mark.invert = true
	with_mark.receive_status(_follow_up(&"inverted", lacks_mark), with_mark)
	_check_equal("HasStatusCondition.invert flips the result", _count(&"inverted"), 0,
			"README known gap: invert is not used")
	_reset()


func _unit_event_checks() -> void:
	_section = "Unit events"

	var unit := _unit("Unit")
	var other := _unit("Other")
	_check("StatusManager is connected to its unit's UnitEvents bus",
			unit.unit_events.unit_event_occurred.is_connected(unit.status_manager._on_unit_event),
			"StatusManager._ready connects to `unit_event_occured`; the signal is `unit_event_occurred`")

	# One status that listens for every event type with its own recorder.
	var listener := _status(&"listener", INF)
	for value: int in UnitEvents.EventType.values():
		var event := value as UnitEvents.EventType
		listener.effects.append(_on_event(event, _recorder(_event_name(event))))
	unit.receive_status(listener, unit)
	for value: int in UnitEvents.EventType.values():
		var event := value as UnitEvents.EventType
		TestRecordEffect.records.clear()
		unit.emit_event(event, EffectContext.new(other, unit))
		_check("%s runs its EventEffect and no other" % _event_name(event),
				_ran_exactly([_event_name(event)]),
				"effects that ran: %s" % [TestRecordEffect.labels()])

	TestRecordEffect.records.clear()
	var ctx := EffectContext.new(other, unit)
	ctx.amount = 12.0
	unit.emit_event(UnitEvents.EventType.ON_DAMAGED, ctx)
	var record := _last(&"ON_DAMAGED")
	_check("the EventEffect gets the emitted context (source, target, amount)",
			record.get("source") == other and record.get("target") == unit and record.get("amount") == 12.0,
			_describe(record))
	_reset()

	unit = _unit("Unit")
	var bystander := _unit("Bystander")
	var mine := _status(&"mine", INF)
	mine.effects.append(_on_event(UnitEvents.EventType.ON_DAMAGED, _recorder(&"mine")))
	var theirs := _status(&"theirs", INF)
	theirs.effects.append(_on_event(UnitEvents.EventType.ON_DAMAGED, _recorder(&"theirs")))
	unit.receive_status(mine, unit)
	bystander.receive_status(theirs, bystander)
	unit.emit_event(UnitEvents.EventType.ON_DAMAGED, EffectContext.new(bystander, unit))
	_check("an event only reaches statuses on the unit it was emitted on",
			_count(&"mine") == 1 and _count(&"theirs") == 0,
			"own status ran %d times, bystander's ran %d" % [_count(&"mine"), _count(&"theirs")])
	_reset()

	unit = _unit("Unit")
	var brief := _status(&"brief")
	brief.effects.append(_on_event(UnitEvents.EventType.ON_DAMAGED, _recorder(&"brief")))
	unit.receive_status(brief, unit)
	unit.emit_event(UnitEvents.EventType.ON_DAMAGED, EffectContext.new(unit, unit))
	var while_active := _count(&"brief")
	_advance(unit, 1.0)
	unit.emit_event(UnitEvents.EventType.ON_DAMAGED, EffectContext.new(unit, unit))
	_check("an EventEffect stops running once its status has ended",
			while_active == 1 and _count(&"brief") == 1,
			"ran %d times while active, %d in total" % [while_active, _count(&"brief")])
	_reset()

	# Thorns: when the holder is damaged, hurt whoever did it.
	var attacker := _unit("Attacker")
	var victim := _unit("Victim")
	var thorns := _status(&"thorns", INF)
	thorns.effects.append(_on_event(UnitEvents.EventType.ON_DAMAGED,
			_pool_change(-3.0, Condition.Subject.SOURCE)))
	victim.receive_status(thorns, victim)
	attacker.attack(victim, 10.0)
	_check("a hit runs the victim's ON_DAMAGED effects (thorns: victim 100 -> 90, attacker 100 -> 97)",
			is_equal_approx(victim.health.pool_value, 90.0) and is_equal_approx(attacker.health.pool_value, 97.0),
			"victim %s, attacker %s" % [victim.health.pool_value, attacker.health.pool_value])
	_reset()

	# Bloodlust: when the holder kills, heal the holder.
	attacker = _unit("Attacker")
	victim = _unit("Victim")
	var bloodlust := _status(&"bloodlust", INF)
	bloodlust.effects.append(_on_event(UnitEvents.EventType.ON_KILL,
			_pool_change(20.0, Condition.Subject.SOURCE)))
	var last_words := _status(&"last words", INF)
	last_words.effects.append(_on_event(UnitEvents.EventType.ON_DEATH, _recorder(&"death")))
	attacker.receive_status(bloodlust, attacker)
	victim.receive_status(last_words, victim)
	attacker.health.pool_value = 50.0
	attacker.attack(victim, 999.0)
	_check("a killing hit runs ON_KILL on the attacker and ON_DEATH on the victim (bloodlust: 50 -> 70)",
			is_equal_approx(attacker.health.pool_value, 70.0) and _count(&"death") == 1,
			"attacker health %s, ON_DEATH ran %d times" % [attacker.health.pool_value, _count(&"death")])
	_reset()


func _context_checks() -> void:
	_section = "Context"

	var caster := _unit("Caster")
	var unit := _unit("Unit")
	var status := _status(&"dot")
	status.on_tick_effects.append(_recorder(&"tick"))
	status.on_end_effect.append(_recorder(&"end"))
	unit.receive_status(status, caster)
	caster.free()
	_advance(unit, 1.0)
	var tick := _last(&"tick")
	var end := _last(&"end")
	_check("if the applier is freed before the tick, ctx.source reads null instead of a dead object",
			_count(&"tick") == 1 and tick.get("source") == null and tick.get("target") == unit,
			_describe(tick))
	_check("on_tick and on_end contexts are flagged from_status",
			tick.get("from_status") == true and end.get("from_status") == true,
			"nothing in the status system sets EffectContext.from_status")
	_reset()

	unit = _unit("Unit")
	status = _status(&"stacked")
	status.max_stacks = 5
	status.modifier_scales_with_stacks = true
	status.on_apply_effects.append(_recorder(&"apply"))
	unit.receive_status(status, unit, 3)
	var apply := _last(&"apply")
	_check("an effect can read the stack count (Effect.scale or ctx.magnitude) when the status scales with stacks",
			apply.get("scale") == 3 or apply.get("magnitude") == 3.0,
			"3 stacks applied, effect saw scale %s and magnitude %s" % [apply.get("scale"), apply.get("magnitude")])
	_reset()

	var holder := _unit("Holder")
	var someone_else := _unit("SomeoneElse")
	status = _status(&"haste", INF)
	status.boosts.append(_flat(SPEED, 4.0))
	holder.status_manager.apply_status(status, EffectContext.new(someone_else, someone_else))
	_check("a status applied through a unit's StatusManager boosts that unit, whatever ctx.target says",
			is_equal_approx(_speed(holder), 9.0) and is_equal_approx(_speed(someone_else), 5.0),
			"holder walk_speed %s, ctx.target walk_speed %s" % [_speed(holder), _speed(someone_else)])
	_reset()

	var doomed := _unit("Doomed")
	status = _status(&"last words", INF)
	status.on_end_effect.append(_recorder(&"end on free"))
	doomed.receive_status(status, doomed)
	doomed.free()
	_check_equal("on_end effects are skipped when the unit itself is freed", _count(&"end on free"), 0,
			"StatusManager's PREDELETE handler calls end_status(), which also runs on_end effects")
	_reset()

	unit = _unit("Unit")
	var echo := TestEmitEventEffect.new()
	echo.event = UnitEvents.EventType.ON_DAMAGED
	status = _status(&"echo", INF)
	status.effects.append(_on_event(UnitEvents.EventType.ON_DAMAGED, echo))
	unit.receive_status(status, unit)
	unit.emit_event(UnitEvents.EventType.ON_DAMAGED, EffectContext.new(unit, unit))
	var runs := TestEmitEventEffect.runs
	_check("an effect that re-triggers its own event stops by EffectContext.MAX_DEPTH (%d)" % EffectContext.MAX_DEPTH,
			runs >= 1 and runs <= EffectContext.MAX_DEPTH + 1,
			"it ran %d times; the test's own safety cap is %d (README known gap: MAX_DEPTH is not enforced)" % [
					runs, TestEmitEventEffect.SAFETY_CAP])
	_reset()


## The one check that lets the engine drive [method StatusManager._process].
func _real_time_check() -> void:
	_section = "Real time"
	var unit := TestUnit.spawn(_host, "RealTime")
	_units.append(unit)
	var status := _status(&"blink", 0.1)
	status.max_stacks = 5
	status.boosts.append(_flat(SPEED, 4.0))
	status.on_tick_effects.append(_recorder(&"tick"))
	status.on_end_effect.append(_recorder(&"end"))
	unit.receive_status(status, unit, 2)
	await _host.get_tree().create_timer(0.6).timeout
	_check("left to the engine, a 2-stack 0.1s status ticks twice, ends once and drops its boost",
			_count(&"tick") == 2 and _count(&"end") == 1 and is_equal_approx(_speed(unit), 5.0),
			"ticks %d, ends %d, walk_speed %s" % [_count(&"tick"), _count(&"end"), _speed(unit)])
	_reset()

#endregion

#region Helpers

## Applies a 1s status, re-applies it half way, and reports whether the
## re-application pushed the expiry back.
func _reapplying_refreshes_timer(stack_type: Status.StackType) -> bool:
	var unit := _unit("Unit")
	var status := _status(&"refresh")
	status.stack_type = stack_type
	unit.receive_status(status, unit)
	_advance(unit, 0.5)
	unit.receive_status(status, unit)
	_advance(unit, 0.5)
	var survived_first_expiry := _has(unit, &"refresh")
	_advance(unit, 0.5)
	return survived_first_expiry and not _has(unit, &"refresh")


## A status whose on_apply effect only runs if [param condition] passes.
func _follow_up(label: StringName, condition: Condition) -> Status:
	var effect := _recorder(label)
	effect.conditions.append(condition)
	var status := _status(label)
	status.on_apply_effects.append(effect)
	return status


func _unit(unit_name: String) -> TestUnit:
	var unit := TestUnit.spawn(_host, unit_name)
	# The checks step time themselves.
	unit.status_manager.set_process(false)
	_units.append(unit)
	return unit


## Ends a scenario: frees its units and forgets what the effects recorded.
func _reset() -> void:
	for unit in _units:
		if is_instance_valid(unit):
			unit.free()
	_units.clear()
	TestRecordEffect.records.clear()
	TestEmitEventEffect.runs = 0


func _advance(unit: TestUnit, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		unit.status_manager._process(STEP)


func _status(status_name: StringName, duration: float = 1.0) -> Status:
	var status := Status.new()
	status.status_name = status_name
	status.display_name = status_name
	status.duration = duration
	return status


func _flat(stat_name: StringName, value: float) -> StatBoost:
	var boost := StatBoost.new()
	boost.stat_name = stat_name
	boost.type = Stat.BonusType.FLAT
	boost.value = value
	return boost


func _percent(stat_name: StringName, value: float) -> StatBoost:
	var boost := _flat(stat_name, value)
	boost.type = Stat.BonusType.PERCENT
	return boost


func _recorder(label: StringName) -> TestRecordEffect:
	var effect := TestRecordEffect.new()
	effect.label = label
	return effect


func _pool_change(amount: float, subject: Condition.Subject = Condition.Subject.TARGET) -> TestPoolEffect:
	var effect := TestPoolEffect.new()
	effect.amount = amount
	effect.subject = subject
	return effect


func _on_event(event: UnitEvents.EventType, effect: Effect) -> EventEffect:
	var event_effect := EventEffect.new()
	event_effect.event = event
	event_effect.effect = effect
	return event_effect


func _event_name(event: UnitEvents.EventType) -> StringName:
	return StringName(UnitEvents.EventType.find_key(event))


func _speed(unit: TestUnit) -> float:
	return unit.stat_manager.get_stat_value(SPEED)


func _has(unit: TestUnit, status_name: StringName) -> bool:
	return unit.status_manager.active_statuses.has(status_name)


func _stacks(unit: TestUnit, status_name: StringName) -> int:
	if not _has(unit, status_name):
		return 0
	return unit.status_manager.active_statuses[status_name].stacks


## True if the recorders that ran, in order, are exactly [param labels].
func _ran_exactly(labels: Array[StringName]) -> bool:
	return TestRecordEffect.labels() == labels


func _count(label: StringName) -> int:
	return TestRecordEffect.count(label)


func _last(label: StringName) -> Dictionary:
	return TestRecordEffect.last(label)


## What a recorded context held, for failure messages.
func _describe(record: Dictionary) -> String:
	if record.is_empty():
		return "the effect did not run"
	return "source %s, target %s, amount %s" % [
		_unit_name(record.source), _unit_name(record.target), record.amount]


func _unit_name(unit: Variant) -> String:
	return str((unit as Node).name) if is_instance_valid(unit) else "null"


func _check(check_name: String, passed: bool, detail: String = "") -> void:
	var result := Result.new()
	result.section = _section
	result.name = check_name
	result.passed = passed
	result.detail = detail
	results.append(result)


## [param note] is added to the failure message, after the values.
func _check_equal(check_name: String, got: Variant, want: Variant, note: String = "") -> void:
	var same: bool
	if got is float or want is float:
		same = is_equal_approx(float(got), float(want))
	else:
		same = got == want
	var detail := "expected %s, got %s" % [want, got]
	if not note.is_empty():
		detail += " (%s)" % note
	_check(check_name, same, detail)

#endregion
