class_name UnitEvents
extends Node

signal on_attack(ctx: EffectContext)    # this unit attacks someone
signal on_attacked(ctx: EffectContext)  # this unit is attacked
signal on_damage(ctx: EffectContext)    # this unit deals damage
signal on_damaged(ctx: EffectContext)   # this unit takes damage

enum EventType {
	ON_ATTACK,
	ON_ATTACKED,
	ON_DAMAGE,
	ON_DAMAGED
}
