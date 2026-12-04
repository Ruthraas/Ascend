extends "res://training/aim/arena/arena_preview.gd"

const MovementRule = preload("res://training/combat/movement_window.gd")
const Exposure = preload("res://training/combat/peek_exposure.gd")
const MODE_HELP := ["COMBAT_STRAFE_HELP", "COMBAT_STOP_HELP", "COMBAT_DEADZONE_HELP", "COMBAT_PEEK_HELP", "COMBAT_JIGGLE_HELP", "COMBAT_WIDE_HELP"]

var combat_mode: int
var _exposure := Exposure.new()
var _cover_ray := PhysicsRayQueryParameters3D.new()

@onready var exposure_label: Label = $Controls/SessionPanel/SessionLayout/Exposure
var _movement := MovementRule.new()
var _qualified: Dictionary[int, bool] = {}


func _ready() -> void:
	super._ready()
	player.horizontal_acceleration = 35.0
	mouse_help.text = MODE_HELP[combat_mode]
	if _uses_cover():
		_cover_ray.collision_mask = ShotEmitter.ARENA_LAYER
		_create_cover()
		exposure_label.show()
		_update_exposure_label()


func _reset_run() -> void:
	_movement = MovementRule.new()
	_exposure = Exposure.new()
	_update_exposure_label()
	_qualified.clear()
	super._reset_run()


func _set_gameplay(active: bool) -> void:
	if not active:
		_qualified.clear()
		_movement = MovementRule.new()
		_exposure.observe(session.elapsed_usec(), false)
	super._set_gameplay(active)


func _physics_process(delta: float) -> void:
	if session.state == SessionClock.State.RUNNING:
		var input_direction := signi(roundi(Input.get_axis(&"move_left", &"move_right")))
		_movement.observe(session.elapsed_usec(), _lateral(), input_direction)
	if _uses_cover():
		_next_position = 0
	super._physics_process(delta)
	if _uses_cover() and session.state == SessionClock.State.RUNNING:
		_exposure.observe(session.elapsed_usec(), _has_line_of_sight())
		_update_exposure_label()


func _uses_cover() -> bool:
	return combat_mode in [Exposure.PEEK, Exposure.JIGGLE, Exposure.WIDE]


func _has_line_of_sight() -> bool:
	if _active_target == null or not _active_target.is_active():
		return false
	_cover_ray.from = shooter.lens.global_position
	_cover_ray.to = _active_target.global_position
	return get_world_3d().direct_space_state.intersect_ray(_cover_ray).is_empty()


func _update_exposure_label() -> void:
	if _uses_cover():
		exposure_label.text = tr(&"COMBAT_EXPOSURE") % (_exposure.total_usec / 1_000_000.0)


func _create_cover() -> void:
	var cover := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.95, 4.0, 0.5)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	cover.add_child(collision)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#426178")
	mesh.material_override = material
	cover.add_child(mesh)
	cover.position = Vector3(0.0, 2.0, 3.0)
	add_child(cover)


func _lateral() -> float:
	return player.velocity.dot(camera.global_basis.x.normalized())


func _capture_shot_metrics(request: ShotEmitter.ShotRequest) -> void:
	super._capture_shot_metrics(request)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var now := session.elapsed_usec()
	if _uses_cover():
		_qualified[request.get_instance_id()] = _exposure.accepts(combat_mode, now, absf(player.position.x), absf(_lateral()))
	else:
		_qualified[request.get_instance_id()] = _movement.accepts(combat_mode as MovementRule.Mode, now, _lateral(), speed, player.is_on_floor())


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
