extends Control
## Test level for the status / boost / effect systems.
##
## On start it runs [StatusTestChecks] and lists the results on the left.
## After that the right-hand side is a sandbox: two units, a few sample
## statuses, and a log of every status change, unit event and effect, with
## the [EffectContext] each effect was handed.
##
## Run it from the editor with F6, or headless:
## [codeblock]
## godot --headless res://src/test_kit/status_test_level/status_test_level.tscn -- --quit-after-checks
## [/codeblock]
## The headless run prints the report and exits with code 1 if a check failed.

const QUIT_FLAG := "--quit-after-checks"
const MAX_LOG_LINES := 200

@export_group("Sandbox statuses")
## Key 1. Stacking flat boost with on_apply / on_tick / on_end recorders.
@export var haste: Status
## Key 2. Percent boost that refreshes when re-applied.
@export var might: Status
## Key 3. Damage over time: one tick per stack.
@export var poison: Status
## Key 4. Unit event: hurts whoever damages the holder.
@export var thorns: Status
## Key 5. Unit event: heals the holder when it kills.
@export var bloodlust: Status

var hero: TestUnit
var dummy: TestUnit

var _log: PackedStringArray = []
## How many of [member TestRecordEffect.records] are already in the log.
var _records_logged := 0

@onready var _units: Node = %Units
@onready var _summary: Label = %Summary
@onready var _checks_text: RichTextLabel = %ChecksText
@onready var _units_text: RichTextLabel = %UnitsText
@onready var _log_text: RichTextLabel = %LogText


func _ready() -> void:
	_summary.text = "Running checks..."
	var checks := StatusTestChecks.new()
	await checks.run(_units)
	print(checks.to_text())
	_summary.text = checks.summary()
	_checks_text.text = checks.to_bbcode()
	if QUIT_FLAG in OS.get_cmdline_user_args():
		get_tree().quit(1 if checks.failed_count() > 0 else 0)
		return
	_spawn_units()


func _process(_delta: float) -> void:
	if hero == null:
		return
	_log_new_records()
	_units_text.text = "%s\n\n%s" % [_describe_unit(hero), _describe_unit(dummy)]


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or hero == null:
		return
	_log_new_records()
	match key.physical_keycode:
		KEY_1:
			hero.receive_status(haste, hero)
		KEY_2:
			hero.receive_status(might, hero)
		KEY_3:
			dummy.receive_status(poison, hero, 5)
		KEY_4:
			dummy.receive_status(thorns, dummy)
		KEY_5:
			hero.receive_status(bloodlust, hero)
		KEY_SPACE:
			_hero_attacks()
		KEY_R:
			_spawn_units()


func _hero_attacks() -> void:
	if dummy.is_dead:
		_add_log("[color=gray]Dummy is dead. Press R to reset.[/color]")
		return
	hero.attack(dummy, hero.stat_manager.get_stat_value(&"attack_strength"))


## Creates the two sandbox units, replacing the old ones if there are any.
func _spawn_units() -> void:
	for unit: TestUnit in [hero, dummy]:
		if is_instance_valid(unit):
			unit.free()
	TestRecordEffect.records.clear()
	_records_logged = 0
	_log.clear()
	hero = _spawn_watched("Hero")
	dummy = _spawn_watched("Dummy")
	_add_log("[color=gray]Hero and Dummy are ready.[/color]")


## The log connects before the unit enters the tree, so it hears each unit
## event before the unit's own [StatusManager] reacts to it.
func _spawn_watched(unit_name: String) -> TestUnit:
	var unit := TestUnit.create(unit_name)
	_watch(unit)
	_units.add_child(unit)
	return unit


## Logs everything [param unit]'s components announce.
func _watch(unit: TestUnit) -> void:
	var who := unit.name
	unit.status_manager.status_applied.connect(func(tracker: StatusTracker) -> void:
		_add_log("%s: [color=#6fcf97]+ %s[/color] x%d" % [who, tracker.status.status_name, tracker.stacks]))
	unit.status_manager.status_stacks_updated.connect(func(tracker: StatusTracker) -> void:
		_add_log("%s: %s is now x%d" % [who, tracker.status.status_name, tracker.stacks]))
	unit.status_manager.status_removed.connect(func(tracker: StatusTracker) -> void:
		_add_log("%s: [color=#ff6b6b]- %s[/color]" % [who, tracker.status.status_name]))
	unit.stat_manager.stat_changed.connect(func(stat_name: StringName, value: float) -> void:
		_add_log("%s: %s = %s" % [who, stat_name, _number(value)]))
	unit.stat_manager.pool_changed.connect(func(pool_name: StringName, value: float) -> void:
		_add_log("%s: %s = %s" % [who, pool_name, _number(value)]))
	unit.unit_events.unit_event_occurred.connect(func(event: UnitEvents.EventType, ctx: EffectContext) -> void:
		_add_log("%s: [color=#f2c94c]event %s[/color]  %s -> %s, amount %s" % [
				who, UnitEvents.EventType.find_key(event),
				_unit_name(ctx.source), _unit_name(ctx.target), _number(ctx.amount)]))


func _describe_unit(unit: TestUnit) -> String:
	var stats := unit.stat_manager
	var lines := PackedStringArray()
	lines.append("[b]%s[/b]%s    health %s / %s    walk_speed %s    attack_strength %s" % [
			unit.name,
			"  [color=#ff6b6b](dead)[/color]" if unit.is_dead else "",
			_number(unit.health.pool_value), _number(unit.health.value),
			_number(stats.get_stat_value(&"walk_speed")),
			_number(stats.get_stat_value(&"attack_strength"))])
	if unit.status_manager.active_statuses.is_empty():
		lines.append("      [color=gray]no statuses[/color]")
	for tracker: StatusTracker in unit.status_manager.active_statuses.values():
		var timing := "permanent"
		if not is_inf(tracker.status.duration):
			timing = "next tick in %.1fs" % tracker._timer
		lines.append("      %s x%d    [color=gray]%s[/color]" % [
				tracker.status.status_name, tracker.stacks, timing])
	return "\n".join(lines)


## Everything an effect could read from the context it was handed.
func _describe_context(ctx: EffectContext) -> String:
	return "%s -> %s, amount %s, magnitude %s, from_status %s, depth %d" % [
			_unit_name(ctx.source), _unit_name(ctx.target), _number(ctx.amount),
			_number(ctx.magnitude), ctx.from_status, ctx.depth()]


func _unit_name(unit: Node) -> String:
	return str(unit.name) if unit else "null"


func _number(value: float) -> String:
	return String.num(value, 2)


## Adds the effects that ran since the last call to the log, so they land in
## order between the signal lines around them.
func _log_new_records() -> void:
	var records := TestRecordEffect.records
	while _records_logged < records.size():
		var record := records[_records_logged]
		_records_logged += 1
		_append_log_line("      [color=#56ccf2]effect \"%s\"[/color] got  %s" % [
				record.label, _describe_context(record.ctx)])


func _add_log(line: String) -> void:
	_log_new_records()
	_append_log_line(line)


func _append_log_line(line: String) -> void:
	_log.append(line)
	if _log.size() > MAX_LOG_LINES:
		_log = _log.slice(_log.size() - MAX_LOG_LINES)
	_log_text.text = "\n".join(_log)
