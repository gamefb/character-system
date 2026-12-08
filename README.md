# Character System

A data-driven stats, status-effect, and equipment framework for **Godot 4.8**, written in GDScript.

Stats, buffs/debuffs, effects, and conditions are all `Resource`s, so you build characters and abilities in the Inspector and save them as `.tres` files. Each unit gets a few component nodes that track its own runtime state.

> **Status: work in progress.** The core stat and status pipeline runs in the test level. Equipment, leveling, and some lifecycle hooks are mid-refactor. See [Known gaps](#known-gaps).

## Features

- **Stats**: named values with base, min, and max, modified by flat and percent boosts. Boost totals are cached and only recalculated when a boost changes.
- **Pools**: stats with a current value that moves between min and max, such as health, mana, or stamina. Optionally start full and keep their fill fraction when the max changes.
- **Statuses**: timed or permanent buffs and debuffs with stacking rules (`STACK`, `OVERWRITE`, `ADDITIVE`), priority-based replacement, and boosts that can scale with stack count.
- **Effects**: one-shot actions that fire on apply, on tick, on end, or in response to unit events (attack, damaged, kill, and so on).
- **Conditions**: pluggable checks that gate effects and boosts, evaluated against an `EffectContext`.
- **Per-unit event bus**: `UnitEvents` sends combat events to one unit's statuses instead of broadcasting to the whole scene.
- **Chain protection**: `EffectContext` records what caused it, and `MAX_DEPTH` is there to stop effects from triggering each other forever.

## Project layout

```
src/
├── core/                  # The framework itself
│   ├── stats/             # Stat, Pool, StatManager, StatPreset
│   ├── statuses/          # Status, StatusManager, StatusTracker
│   │   ├── boost/         # Boost (abstract), StatBoost
│   │   └── effects/       # Effect (abstract), EventEffect
│   ├── conditions/        # Condition (abstract), EffectContext, UnitEvents
│   ├── equipment/         # Equipment, EquipmentManager
│   └── leveling_component.gd
├── starter_kit/           # Ready-made concrete implementations
│   └── conditions/        # HasStatusCondition
└── test_kit/              # Sample resources and a playable test level
    ├── resources/         # health, walk_speed, attack_strength, walk_speed_boost
    └── test_level/        # test_level.tscn, player, sample statuses
```

## Core concepts

| Class | Type | Role |
|---|---|---|
| `Stat` | Resource | A named value. `value = clamp(base_value * percent_mult + flat_add, min, max)` |
| `Pool` | Resource (extends `Stat`) | Adds `pool_value`, a current value clamped between `min_value` and `value` |
| `StatPreset` | Resource | A list of `Stat`s describing a unit archetype |
| `StatManager` | Node | Owns one unit's stat copies; emits `stat_changed` / `pool_changed` |
| `Boost` / `StatBoost` | Resource | A continuous modifier granted while a status is active |
| `Effect` | Resource (abstract) | A one-shot action; override `_execute(ctx)` |
| `EventEffect` | Resource | Pairs an `Effect` with a `UnitEvents.EventType` |
| `Condition` | Resource (abstract) | Override `_check(ctx) -> bool` |
| `Status` | Resource | The definition of a buff or debuff: duration, stacking, boosts, effects |
| `StatusTracker` | RefCounted | The runtime instance of a `Status` on one unit |
| `StatusManager` | Node | Applies, ticks, stacks, and removes statuses on one unit |
| `UnitEvents` | Node | A per-unit event bus that triggers `EventEffect`s |
| `EffectContext` | RefCounted | Source, target, amount, magnitude, tags, and cause chain for an effect |

### How percent boosts stack

Percent boosts multiply together. A +10% and a +20% boost give `1.1 × 1.2 = 1.32`. Flat boosts are added after the multiplier.

### Stacking types

| `StackType` | When the same status is applied again |
|---|---|
| `STACK` | Keeps the higher stack count and refreshes the timer |
| `OVERWRITE` | Replaces the stack count and refreshes the timer |
| `ADDITIVE` | Adds the incoming stacks; the timer keeps running |

Each time `duration` runs out, one stack is removed and `on_tick_effects` fire. The status ends when it has no stacks left. Set `duration` to `inf` for a permanent status, such as one granted by equipment.

If a status with the same `status_name` but a **higher `priority`** is applied, it replaces the existing one. A lower-priority one is ignored.

## Getting started

### 1. Set up a unit

Add these nodes to your character scene and wire up their exported references:

```
Player (CharacterBody3D)
├── StatManager        # assign a StatPreset
├── StatusManager      # stat_manager → StatManager, unit_events → UnitEvents
└── UnitEvents
```

The unit's root script needs `stat_manager` and `status_manager` properties. `StatBoost` and `HasStatusCondition` find them with `target.get(&"stat_manager")` / `get(&"status_manager")`.

```gdscript
@export var stat_manager: StatManager
@export var status_manager: StatusManager
```

### 2. Define stats

Create `Stat` or `Pool` resources (right-click in the FileSystem dock, then **New Resource**) and give each one a unique `stat_name`. Add them to a `StatPreset` and assign it to the `StatManager`. Every manager duplicates the preset's stats, so units never share runtime state.

### 3. Read stats

```gdscript
var speed := stat_manager.get_stat_value(&"walk_speed")

var health := stat_manager.get_pool(&"health")
health.pool_changed.connect(_on_health_changed)

stat_manager.get_stat(&"walk_speed").value_changed.connect(_on_speed_changed)
```

### 4. Apply a status

```gdscript
@export var haste: Status

func _cast_haste() -> void:
    status_manager.apply_status(haste, EffectContext.new(self, self))
```

`EffectContext.new(source, target)` records who caused the effect and who receives it.

### 5. Fire unit events

```gdscript
var ctx := EffectContext.new(attacker, self)
ctx.amount = damage
unit_events.unit_event_occurred.emit(UnitEvents.EventType.ON_DAMAGED, ctx)
```

Every active status on that unit gets the event, and any `EventEffect` that matches it runs its `Effect`, provided the effect's conditions pass.

## Extending

### Custom effect

```gdscript
class_name HealEffect
extends Effect

@export var amount: float = 10.0

func _execute(ctx: EffectContext) -> void:
    var stats := ctx.target.get(&"stat_manager") as StatManager
    if stats:
        stats.get_pool(&"health").pool_value += amount * scale
```

### Custom condition

```gdscript
class_name HealthBelowCondition
extends Condition

@export var subject: Subject = Subject.TARGET
@export var threshold: float = 0.5

func _check(ctx: EffectContext) -> bool:
    var unit := ctx.target if subject == Subject.TARGET else ctx.source
    var health := (unit.get(&"stat_manager") as StatManager).get_pool(&"health")
    return health.pool_value / health.value < threshold
```

### Custom boost

Extend `Boost` and implement `grant(ctx)` and `revoke()`. Use the `scale` property if the boost should grow with stack count.

## Test level

Open `src/test_kit/test_level/test_level.tscn` and press **F6**.

| Input | Action |
|---|---|
| Arrow keys | Move |
| Space / Enter | Jump |
| `Q` | Apply **Haste**: +4 walk speed for 3s per stack, scales with stacks |
| Backspace | Apply **Boots of Speed**: a permanent +4 walk speed |

A label in the scene shows the current walk speed.

## Known gaps

The project is mid-refactor, so a few pieces don't line up yet:

- `StatusManager._ready` connects to `unit_event_occured`, but the signal in `UnitEvents` is spelled `unit_event_occurred`.
- `EquipmentManager` and `StatManager.add_modifier` / `remove_modifiers_from_source` still use the older "modifier" API (`item.modifiers`, `stat.add_modifier`, `stat.modifiers`). `Equipment` now holds `statuses`, and `Stat` uses `add_boost` / `boosts`.
- `LevelingComponent` calls `Stat._add_stat_point()` and reads `max_upgrades`, and neither exists on `Stat` yet.
- Conditional boosts are only checked when a status is first applied, not re-evaluated as conditions change.
- `EffectContext.MAX_DEPTH` is defined but not enforced yet.
- `Stat.is_integer` is not implemented.
- `HasStatusCondition` doesn't use its `invert` flag yet, and it returns `true` when the status is absent.

## License

[MIT](LICENSE) © 2026 Corey W
