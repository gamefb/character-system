extends Area3D

@export var status: Status

var unit_cache: Dictionary[Node3D, StatusManager]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_body_entered(body: Node3D) -> void:
	for child in body.get_children():
		if child is StatusManager:
			apply_status(body, child)
			unit_cache[body] = child
			return

func _on_body_exited(body: Node3D) -> void:
	var status_manager: StatusManager = unit_cache[body]
	if status_manager:
		status_manager.remove_status(status.status_name)

func apply_status(parent: Node3D, status_manager: StatusManager):
	var ctx := EffectContext.new(self, parent)
	status_manager.apply_status(status,ctx)

func remove_status(status_manager: StatusManager) -> void:
	status_manager.remove_status(status.status_name)
