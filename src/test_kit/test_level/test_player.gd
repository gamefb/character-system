class_name Player
extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5

@export var haste: Status
@export var boots: Status

@export var stat_manager: StatManager
@export var status_manager: StatusManager
const walk_speed_stat: StringName = &"walk_speed"
var walk_speed: float:
	get: return stat_manager.get_stat(walk_speed_stat).value

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("upgrade"):
		status_manager.apply_status(haste, EffectContext.new(self, self))
	if Input.is_action_just_pressed("ui_text_backspace"):
		status_manager.apply_status(boots, EffectContext.new(self, self))

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
	else:
		velocity.x = move_toward(velocity.x, 0, walk_speed)
		velocity.z = move_toward(velocity.z, 0, walk_speed)

	move_and_slide()
