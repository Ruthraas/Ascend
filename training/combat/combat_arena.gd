extends "res://training/aim/arena/arena_preview.gd"

const MovementRule = preload("res://training/combat/movement_window.gd")
const MODE_HELP := ["COMBAT_STRAFE_HELP", "COMBAT_STOP_HELP", "COMBAT_DEADZONE_HELP"]

var combat_mode: MovementRule.Mode
var _movement := MovementRule.new()
var _qualified: Dictionary[int, bool] = {}


func _ready() -> void:
	super._ready()
	player.horizontal_acceleration = 35.0
	mouse_help.text = MODE_HELP[combat_mode]


func _reset_run() -> void:
	_movement = MovementRule.new()
	_qualified.clear()
	super._reset_run()


func _set_gameplay(active: bool) -> void:
	if not active:
		_qualified.clear()
		_movement = MovementRule.new()
	super._set_gameplay(active)


func _physics_process(delta: float) -> void:
	if session.state == SessionClock.State.RUNNING:
		var input_direction := signi(roundi(Input.get_axis(&"move_left", &"move_right")))
		_movement.observe(session.elapsed_usec(), _lateral(), input_direction)
	super._physics_process(delta)


func _lateral() -> float:
	return player.velocity.dot(camera.global_basis.x.normalized())


func _capture_shot_metrics(request: ShotEmitter.ShotRequest) -> void:
	super._capture_shot_metrics(request)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_qualified[request.get_instance_id()] = _movement.accepts(combat_mode, session.elapsed_usec(), _lateral(), speed, player.is_on_floor())


func _show_shot_feedback(result: ShotEmitter.ShotResult) -> void:
	var qualified: bool = _qualified.get(result.request.get_instance_id(), false)
	_qualified.erase(result.request.get_instance_id())
	if not qualified:
		result.outcome = ShotEmitter.Outcome.MISS
	super._show_shot_feedback(result)
	if not qualified:
		shot_feedback.text = "COMBAT_OFF_WINDOW"


func _save_session_result() -> void:
	pass


func _return_to_menu() -> void:
	var menu := (load("res://app/main.tscn") as PackedScene).instantiate()
	menu.initial_route = &"combat_aim"
	menu.get_node("%SettingsPanel").settings_directory = settings_directory
	if get_tree().change_scene_to_node(menu) != OK:
		menu.free()
		push_error("Could not return to Combat Aim.")
