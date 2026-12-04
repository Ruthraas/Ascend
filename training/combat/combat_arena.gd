extends "res://training/aim/arena/arena_preview.gd"

const MovementRule = preload("res://training/combat/movement_window.gd")
const BotDuel = preload("res://training/combat/bot_duel.gd")
const TriggerRule = preload("res://training/combat/trigger_rule.gd")
const Exposure = preload("res://training/combat/peek_exposure.gd")
const MODE_HELP := ["COMBAT_STRAFE_HELP", "COMBAT_STOP_HELP", "COMBAT_DEADZONE_HELP", "COMBAT_PEEK_HELP", "COMBAT_JIGGLE_HELP", "COMBAT_WIDE_HELP", "COMBAT_PLACEMENT_HELP", "COMBAT_HEAD_TRACKING_HELP", "COMBAT_TAP_HELP", "COMBAT_BURST_HELP", "COMBAT_SPRAY_HELP", "COMBAT_DISCIPLINE_HELP", "COMBAT_DUEL_HELP"]

const PLACEMENT: int = 6
const HEAD_TRACKING: int = 7
const HEAD_HEIGHT: float = 1.65

var _reference_error := 0.0
var _reference_samples := 0
var _duel := BotDuel.new()
var _trigger := TriggerRule.new()
var combat_mode: int
var _exposure := Exposure.new()
var _cover_ray := PhysicsRayQueryParameters3D.new()

@onready var exposure_label: Label = $Controls/SessionPanel/SessionLayout/Exposure
var _movement := MovementRule.new()
var _qualified: Dictionary[int, bool] = {}


@onready var reference_label: Label = $Controls/SessionPanel/SessionLayout/ReferenceError


func _ready() -> void:
	super._ready()
	player.horizontal_acceleration = 35.0
	mouse_help.text = MODE_HELP[combat_mode]
	if combat_mode == TriggerRule.SPRAY:
		shooter.repeat_seconds = 0.1
	if combat_mode == PLACEMENT:
		for marker: Marker3D in target_positions.get_children():
			marker.position.y = HEAD_HEIGHT
	elif combat_mode == HEAD_TRACKING:
		_tracking.vertical_amplitude = 0.0
	if _uses_reference():
		reference_label.show()
	if _uses_cover():
		_cover_ray.collision_mask = ShotEmitter.ARENA_LAYER
		_create_cover()
		exposure_label.show()
		_update_exposure_label()


func _reset_run() -> void:
	_duel = BotDuel.new()
	_reference_error = 0.0
	_reference_samples = 0
	_refresh_reference_label()
	_movement = MovementRule.new()
	_exposure = Exposure.new()
	_update_exposure_label()
	_qualified.clear()
	_trigger = TriggerRule.new()
	super._reset_run()


func _set_gameplay(active: bool) -> void:
	if not active:
		_qualified.clear()
		_movement = MovementRule.new()
		_trigger = TriggerRule.new()
		_exposure.observe(session.elapsed_usec(), false)
	super._set_gameplay(active)


func _physics_process(delta: float) -> void:
	if session.state == SessionClock.State.RUNNING:
		var input_direction := signi(roundi(Input.get_axis(&"move_left", &"move_right")))
		_movement.observe(session.elapsed_usec(), _lateral(), input_direction)
	if _uses_cover():
		_next_position = 0
	super._physics_process(delta)
	if combat_mode == BotDuel.MODE and session.state == SessionClock.State.RUNNING:
		_duel.update(session.elapsed_usec(), _has_line_of_sight(), classic_config.difficulty)
		exposure_label.text = tr(&"COMBAT_DUEL_LIFE") % _duel.health
		if _duel.health == 0:
			session.finish()
	if _uses_cover() and combat_mode != BotDuel.MODE and session.state == SessionClock.State.RUNNING:
		_exposure.observe(session.elapsed_usec(), _has_line_of_sight())
		_update_exposure_label()
	if _uses_reference() and session.state == SessionClock.State.RUNNING and camera.is_mouse_captured() and _active_target != null:
		_reference_error += reference_angle(shooter.lens.global_transform, _active_target.global_position)
		_reference_samples += 1
		_refresh_reference_label()


func _uses_reference() -> bool:
	return combat_mode in [PLACEMENT, HEAD_TRACKING]


static func reference_angle(pose: Transform3D, position: Vector3) -> float:
	return rad_to_deg((-pose.basis.z).angle_to(position - pose.origin))


func _refresh_reference_label() -> void:
	if _uses_reference():
		reference_label.text = tr(&"COMBAT_REFERENCE_ERROR") % (_reference_error / _reference_samples) if _reference_samples > 0 else tr(&"COMBAT_REFERENCE_EMPTY")


func _uses_cover() -> bool:
	return combat_mode in [Exposure.PEEK, Exposure.JIGGLE, Exposure.WIDE, BotDuel.MODE]


func _has_line_of_sight() -> bool:
	if _active_target == null or not _active_target.is_active():
		return false
	_cover_ray.from = shooter.lens.global_position
	_cover_ray.to = _active_target.global_position
	return get_world_3d().direct_space_state.intersect_ray(_cover_ray).is_empty()


func _update_exposure_label() -> void:
	if combat_mode == BotDuel.MODE:
		exposure_label.text = tr(&"COMBAT_DUEL_LIFE") % _duel.health
	elif _uses_cover():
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
	material.albedo_color = Color("#4b3843")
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
	if combat_mode == BotDuel.MODE:
		_qualified[request.get_instance_id()] = true
	elif _uses_cover():
		_qualified[request.get_instance_id()] = _exposure.accepts(combat_mode, now, absf(player.position.x), absf(_lateral()))
	elif combat_mode >= TriggerRule.ONE_TAP:
		var aimed := false
		if combat_mode == TriggerRule.DISCIPLINE and is_instance_valid(_active_target) and _active_target.is_active():
			aimed = TrackingRun.aims_at(request.pose, _active_target.global_position, _active_target.sphere.radius)
		_qualified[request.get_instance_id()] = _trigger.accepts(combat_mode, now, aimed)
	elif _uses_reference():
		_qualified[request.get_instance_id()] = true
	else:
		_qualified[request.get_instance_id()] = _movement.accepts(combat_mode as MovementRule.Mode, now, _lateral(), speed, player.is_on_floor())


func _show_shot_feedback(result: ShotEmitter.ShotResult) -> void:
	var qualified: bool = _qualified.get(result.request.get_instance_id(), false)
	_qualified.erase(result.request.get_instance_id())
	if not qualified:
		result.outcome = ShotEmitter.Outcome.MISS
	if qualified and result.outcome == ShotEmitter.Outcome.HIT and combat_mode in [TriggerRule.BURST, TriggerRule.SPRAY]:
		if aim_metrics.record(result):
			_refresh_metrics()
		shot_feedback.text = "ARENA_SHOT_HIT"
		return
	super._show_shot_feedback(result)
	if combat_mode == BotDuel.MODE and result.outcome == ShotEmitter.Outcome.HIT:
		_duel.hit()
		session.finish()
	if not qualified and combat_mode >= TriggerRule.ONE_TAP:
		shot_feedback.text = "COMBAT_TRIGGER_INVALID"
	elif not qualified:
		shot_feedback.text = "COMBAT_OFF_WINDOW"


func _on_session_finished() -> void:
	super._on_session_finished()
	if combat_mode == BotDuel.MODE:
		exposure_label.text = "COMBAT_DUEL_WON" if _duel.won else ("COMBAT_DUEL_LOST" if _duel.health <= 0 else "COMBAT_DUEL_TIMEOUT")


func _save_session_result() -> void:
	pass


func _return_to_menu() -> void:
	var menu := (load("res://app/main.tscn") as PackedScene).instantiate()
	menu.initial_route = &"combat_aim"
	menu.get_node("%SettingsPanel").settings_directory = settings_directory
	if get_tree().change_scene_to_node(menu) != OK:
		menu.free()
		push_error("Could not return to Combat Aim.")
