extends Node3D

signal mouse_released

const Profile = preload("res://games/game_profile.gd")
const GameSettings = preload("res://storage/game_settings_store.gd")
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


func is_mouse_captured() -> bool:
	return _owns_mouse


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
	mouse_released.emit()


func apply_profile(profile: Profile, preferences: Dictionary) -> Error:
	if profile == null:
		return ERR_INVALID_PARAMETER
	var coefficient := profile.yaw_degrees_per_count
	if not is_finite(coefficient) or coefficient <= 0.0:
		return ERR_INVALID_PARAMETER
	var validated := GameSettings.validate_preferences(preferences)
	if validated.is_empty():
		return ERR_INVALID_PARAMETER
	var scale: float = coefficient * validated.sensitivity
	if not is_finite(scale) or deg_to_rad(scale) <= 0.0:
		return ERR_INVALID_PARAMETER
	var lens := $Pitch/Camera as Camera3D
	lens.keep_aspect = Camera3D.KEEP_WIDTH
	lens.fov = validated.horizontal_fov_degrees
	degrees_per_count = scale
	return OK


func apply_mouse_motion(event: InputEventMouseMotion) -> void:
	var radians_per_count := deg_to_rad(degrees_per_count)
	var yaw_delta := event.screen_relative.x * radians_per_count
	var pitch_delta := event.screen_relative.y * radians_per_count
	if is_finite(yaw_delta):
		rotation.y = wrapf(rotation.y - yaw_delta, -PI, PI)
	if not is_nan(pitch_delta):
		pitch.rotation.x = clampf(pitch.rotation.x - pitch_delta, -PITCH_LIMIT, PITCH_LIMIT)
