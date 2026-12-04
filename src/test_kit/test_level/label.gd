extends Label

@export var player: Player

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player.stat_manager.get_stat(&"walk_speed").value_changed.connect(update_text)
	update_text(player.walk_speed)


func update_text(new_value: float) -> void:
	text = str(new_value)
