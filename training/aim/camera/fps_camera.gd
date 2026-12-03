extends Node3D

const PITCH_LIMIT: float = deg_to_rad(89.0)

@export_range(0.001, 1.0, 0.001, "or_greater") var degrees_per_count: float = 0.1
@export var capture_on_click: bool = false

@onready var pitch: Node3D = $Pitch

var _owns_mouse: bool = false
var _previous_mouse_mode: Input.MouseMode
var _previous_accumulation: bool


func _ready() -> void:
	get_window().focus_exited.connect(release_mouse)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_DISABLED:
		release_mouse()


func _exit_tree() -> void:
	release_mouse()


func _input(event: InputEvent) -> void:
	if not _owns_mouse:
		return
	if event is InputEventMouseMotion:
		apply_mouse_motion(event)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel"):
		release_mouse()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _owns_mouse or not capture_on_click or not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and capture_mouse():
		get_viewport().set_input_as_handled()


func capture_mouse() -> bool:
	if _owns_mouse:
		return true
	if not is_inside_tree() or not get_window().has_focus():
		return false
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return false

	_previous_mouse_mode = Input.mouse_mode
	_previous_accumulation = Input.use_accumulated_input
	Input.use_accumulated_input = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_owns_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if not _owns_mouse:
		Input.use_accumulated_input = _previous_accumulation
	return _owns_mouse


func release_mouse() -> void:
	if not _owns_mouse:
		return
	_owns_mouse = false
	Input.use_accumulated_input = _previous_accumulation
	Input.mouse_mode = _previous_mouse_mode


func apply_mouse_motion(event: InputEventMouseMotion) -> void:
	var angular_delta := event.screen_relative * deg_to_rad(degrees_per_count)
	rotation.y = wrapf(rotation.y - angular_delta.x, -PI, PI)
	pitch.rotation.x = clampf(pitch.rotation.x - angular_delta.y, -PITCH_LIMIT, PITCH_LIMIT)
