extends CharacterBody3D

const FPSCamera = preload("res://training/aim/camera/fps_camera.gd")

@export_range(0.1, 20.0, 0.1, "or_greater") var move_speed: float = 5.0
@export_range(0.1, 20.0, 0.1, "or_greater") var jump_speed: float = 4.5

var horizontal_acceleration: float = 0.0

@onready var camera: FPSCamera = $FPSCamera


func _physics_process(delta: float) -> void:
	var axes := Vector2.ZERO
	var jump := false
	if camera.is_mouse_captured():
		axes = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")
		jump = Input.is_action_just_pressed(&"jump")
	step_movement(axes, jump, delta)


func step_movement(axes: Vector2, jump: bool, delta: float) -> void:
	var input_direction := axes.limit_length()
	var direction := camera.global_basis * Vector3(input_direction.x, 0.0, input_direction.y)
	var horizontal := Vector2(direction.x, direction.z) * move_speed
	if horizontal_acceleration > 0.0:
		horizontal = Vector2(velocity.x, velocity.z).move_toward(horizontal, horizontal_acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y

	if jump and is_on_floor():
		velocity.y = jump_speed
	elif not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
