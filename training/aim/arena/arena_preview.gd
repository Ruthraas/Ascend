extends Node3D

const AimMetrics = preload("res://analytics/aim_session_metrics.gd")
const ClassicConfig = preload("res://training/classic/classic_session_config.gd")
const Profile = preload("res://games/game_profile.gd")
const FPSCamera = preload("res://training/aim/camera/fps_camera.gd")
const GridshotBoard = preload("res://training/classic/gridshot_board.gd")
const MicroshotPattern = preload("res://training/classic/microshot_pattern.gd")
const TrackingRun = preload("res://training/classic/tracking_run.gd")
const FPSPlayer = preload("res://training/aim/player/fps_player.gd")
const ShotEmitter = preload("res://training/aim/player/shot_emitter.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const TargetPool = preload("res://training/aim/targets/target_pool.gd")
const SensitivityAnalysis = preload("res://labs/sensitivity_analysis.gd")
const Comparison = preload("res://labs/sensitivity_comparison.gd")
const SessionHistory = preload("res://storage/session_history.gd")
const SessionClock = preload("res://training/aim/session/session_clock.gd")
const CrosshairPresets = preload("res://storage/crosshair_store.gd")
const Settings = preload("res://storage/settings_store.gd")
const SettingsRuntime = preload("res://app/settings_runtime.gd")
const USEC_PER_SECOND: int = 1_000_000

@export_range(1, 3600, 1) var duration_seconds: int = 30

var comparison: Comparison
var _trial_record: Dictionary = {}
var _trial_saved := false
var _trial_yaw: float
var _trial_starting_aim := Vector3.ZERO
var classic_config: ClassicConfig
var return_route: StringName = &"dashboard"
var settings_directory: String = "user://"
var session_time_source: Callable
var session: SessionClock
var aim_metrics := AimMetrics.new()
var _gridshot: GridshotBoard
var _microshot: MicroshotPattern
var _tracking: TrackingRun
var _target_appeared_usec: int = -1
var _active_target: Target
var _next_position: int = 0
var _respawn_delay: float = 0.0
var _session_id: String
var _shown_seconds: int = -1

@onready var player: FPSPlayer = $SpawnPoints/Start/Player
@onready var camera: FPSCamera = $SpawnPoints/Start/Player/FPSCamera
@onready var shooter: ShotEmitter = $SpawnPoints/Start/Player/ShotEmitter
@onready var shot_feedback: Label = $Controls/ShotFeedback
@onready var target_pool: TargetPool = $TargetPool
@onready var target_positions: Node3D = $TargetPositions
@onready var mouse_help: Label = $Controls/MouseHelp
@onready var clock_label: Label = %SessionTime
@onready var state_label: Label = %SessionState
@onready var pause_button: Button = %SessionPause
@onready var session_panel: PanelContainer = $Controls/SessionPanel
@onready var metrics_readout: VBoxContainer = %MetricsReadout
@onready var shot_counts: Label = %ShotCounts
@onready var reaction_readout: Label = %ReactionReadout
@onready var angular_readout: Label = %AngularReadout
@onready var score_label: Label = %ClassicScore
@onready var tracking_readout: Label = %TrackingReadout
@onready var accuracy_readout: Label = %ClassicAccuracy
@onready var restart_button: Button = %SessionRestart
@onready var trial_readout: Label = %TrialReadout
@onready var trial_next: Button = %TrialNext
@onready var menu_button: Button = %SessionMenu
@onready var finish_button: Button = %SessionFinish


func _enter_tree() -> void:
	if classic_config != null and classic_config.exercise == ClassicConfig.Exercise.GRIDSHOT:
		$TargetPool.capacity = GridshotBoard.DEFAULT_ACTIVE_COUNT


func _ready() -> void:
	if classic_config != null and classic_config.exercise == ClassicConfig.Exercise.GRIDSHOT:
		_gridshot = GridshotBoard.new(target_pool, classic_config.seed_value)
	if classic_config != null and classic_config.exercise == ClassicConfig.Exercise.MICROSHOT:
		_microshot = MicroshotPattern.new(target_pool, classic_config.seed_value)
	if classic_config != null and classic_config.exercise == ClassicConfig.Exercise.TRACKING:
		_tracking = TrackingRun.new(classic_config.difficulty)
		player.set_physics_process(false)
		mouse_help.text = "TRACKING_HELP"
		shot_counts.hide()
		reaction_readout.hide()
		angular_readout.hide()
		tracking_readout.show()
	camera.capture_on_click = true
	camera.mouse_released.connect(pause_session)
	get_window().focus_exited.connect(pause_session)
	shooter.shot_requested.connect(_capture_shot_metrics)
	shooter.shot_resolved.connect(_show_shot_feedback)
	session = SessionClock.new(session_time_source)
	session.finished.connect(_on_session_finished)
	pause_button.pressed.connect(_toggle_pause)
	finish_button.pressed.connect(session.finish)
	restart_button.pressed.connect(restart_session)
	menu_button.pressed.connect(_return_to_menu)
	trial_next.pressed.connect(_advance_trial)
	get_viewport().size_changed.connect(_layout_hud)
	session_panel.resized.connect(_position_hud)
	_apply_preferences()
	if comparison != null:
		player.set_physics_process(false)
		mouse_help.text = "TRIAL_AIM_HELP"
		menu_button.text = "TRIAL_EXIT"
	if classic_config != null:
		duration_seconds = classic_config.duration_seconds
		score_label.visible = _tracking == null
	if comparison != null:
		_prepare_trial()
	else:
		start_session()


func _apply_preferences() -> void:
	var crosshair := CrosshairPresets.new(settings_directory).load_settings()
	$Controls/AimPoint.apply_preset(crosshair.presets[crosshair.active])
	var controls: Dictionary = Settings.new(settings_directory.path_join("settings.json")).load_settings().controls
	SettingsRuntime.apply_controls(controls)
	if controls != Settings.DEFAULT_CONTROLS and _tracking == null:
		mouse_help.text = "ARENA_CUSTOM_MOVEMENT_HELP"

	var profile := Profile.load_profile()
	if profile == null:
		push_warning("VALORANT profile unavailable. The preview uses the camera defaults.")
		return
	_trial_yaw = profile.yaw_degrees_per_count
	var preferences := profile.settings_store(settings_directory).load_settings()
	if camera.apply_profile(profile, preferences) != OK:
		push_warning("VALORANT camera preferences could not be applied. Trying the profile defaults.")
		camera.apply_profile(profile, profile.default_preferences)


func start_session() -> void:
	if duration_seconds <= 0:
		return
	camera.release_mouse()
	session.start(duration_seconds * USEC_PER_SECOND)
	_reset_run()


func restart_session() -> void:
	if comparison != null:
		if session.state != SessionClock.State.FINISHED:
			_prepare_trial()
		return
	camera.release_mouse()
	if session.restart():
		_reset_run()


func pause_session() -> void:
	if session.pause():
		_finish_tracking_segment()
		_set_gameplay(false)
		_refresh_controls()


func resume_session() -> void:
	if session.resume():
		_set_gameplay(true)
		_refresh_controls()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and session.state == SessionClock.State.RUNNING:
		pause_session()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	if session.state == SessionClock.State.PAUSED:
		resume_session()
		if comparison != null:
			camera.capture_mouse()
	else:
		pause_session()


func _reset_run() -> void:
	_trial_record.clear()
	_trial_saved = false
	if classic_config != null:
		_session_id = SessionHistory.new_id()
	aim_metrics.reset()
	if _tracking != null:
		_tracking.reset()
	_refresh_metrics()
	_clear_targets()
	if _microshot != null:
		_microshot.reset()
	shooter.reset_trigger()
	_next_position = 0
	_respawn_delay = 0.0
	player.position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	camera.pitch.rotation = Vector3.ZERO
	shot_feedback.text = ""
	_set_gameplay(true)
	_refresh_controls()


func _on_session_finished() -> void:
	_finish_tracking_segment()
	if classic_config != null and _tracking == null:
		_refresh_metrics()
		var summary := aim_metrics.summary()
		if summary.hits + summary.misses == 0:
			accuracy_readout.text = tr(&"CLASSIC_NO_SHOTS")
		else:
			accuracy_readout.text = tr(&"CLASSIC_ACCURACY") % summary.accuracy_percent
	_set_gameplay(false)
	_clear_targets()
	_refresh_controls()
	if comparison != null:
		_save_session_result()
		_refresh_controls()
		trial_next.grab_focus()
	elif classic_config != null:
		restart_button.grab_focus()
		_save_session_result()


func _save_session_result() -> void:
	var metrics: Dictionary
	if _tracking != null:
		metrics = {"on_target_usec": _tracking.on_target_usec}
	else:
		metrics = aim_metrics.summary()
		metrics["score"] = ClassicConfig.score(metrics.hits, metrics.misses)
	var record := {
		"id": _session_id,
		"game": Profile.DEFAULT_ID,
		"exercise": ClassicConfig.Exercise.find_key(classic_config.exercise).to_lower(),
		"difficulty": ClassicConfig.Difficulty.find_key(classic_config.difficulty).to_lower(),
		"seed": classic_config.seed_value,
		"duration_seconds": duration_seconds,
		"elapsed_usec": session.elapsed_usec(),
		"finished_at_unix": int(Time.get_unix_time_from_system()),
		"finished_on_local": Time.get_date_string_from_system(),
		"metrics": metrics,
	}
	if comparison != null:
		if session.elapsed_usec() >= duration_seconds * USEC_PER_SECOND:
			record.merge(comparison.current())
			metrics["signed_endpoints"] = SensitivityAnalysis.endpoint_summary(aim_metrics.events())
			record["comparison_id"] = comparison.id
			record["dpi"] = comparison.dpi
			record["exercise"] = "sensitivity_" + record.task
			_trial_record = record
			_write_trial()
		return
	var error := SessionHistory.new(settings_directory.path_join("session_history")).save(record)
	if error != OK:
		push_warning("Unable to save Classic Aim session: %s" % error_string(error))


func _prepare_trial() -> void:
	var sample := comparison.current()
	camera.degrees_per_count = _trial_yaw * sample.sensitivity
	_microshot = MicroshotPattern.new(target_pool, comparison.seed_value) if sample.task == "micro" else null
	var offset := 1.5 if sample.task == "short" else 4.5
	target_positions.get_node("Left").position = Vector3(-offset, 1.65, -6)
	target_positions.get_node("Right").position = Vector3(offset, 1.65, -6)
	trial_readout.text = Comparison.description(sample, Comparison.TOTAL)
	trial_readout.show()
	start_session()
	pause_session()


func _write_trial() -> void:
	var error := SessionHistory.new(settings_directory.path_join(Comparison.DIRECTORY)).save(_trial_record)
	_trial_saved = error == OK
	if not _trial_saved:
		push_warning("Unable to save sensitivity sample: %s" % error_string(error))


func _advance_trial() -> void:
	if session.state != SessionClock.State.FINISHED or _trial_record.is_empty():
		return
	if not _trial_saved:
		_write_trial()
		_refresh_controls()
		return
	if comparison.advance():
		_prepare_trial()
	else:
		_return_to_menu()


func _clear_targets() -> void:
	if _gridshot != null:
		_gridshot.reset()
	else:
		target_pool.clear()
	_active_target = null
	_trial_starting_aim = Vector3.ZERO


func _set_gameplay(active: bool) -> void:
	shooter.accepting_input = active and _tracking == null
	if not active:
		aim_metrics.clear_pending()
		camera.release_mouse()
		shooter.reset_trigger()
	player.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	target_pool.set_physics_process(active and _tracking == null)
	mouse_help.visible = active


func _refresh_controls() -> void:
	var paused := session.state == SessionClock.State.PAUSED
	var finished := session.state == SessionClock.State.FINISHED
	var classic_finished := finished and classic_config != null
	metrics_readout.visible = paused or finished
	accuracy_readout.visible = classic_finished and _tracking == null
	clock_label.visible = not classic_finished
	pause_button.visible = not classic_finished
	finish_button.visible = not classic_finished and comparison == null
	restart_button.visible = comparison == null or not finished
	trial_next.visible = comparison != null and finished and not _trial_record.is_empty()
	if trial_next.visible:
		trial_next.text = "TRIAL_RETRY" if not _trial_saved else ("TRIAL_NEXT" if comparison.has_next() else "TRIAL_DONE")
	$Controls/PauseShade.visible = paused or finished
	$Controls/AimPoint.visible = not (paused or finished)
	pause_button.theme_type_variation = &"PrimaryButton" if paused else &"Button"
	restart_button.theme_type_variation = &"PrimaryButton" if finished else &"Button"
	_layout_hud.call_deferred()
	menu_button.visible = (classic_config != null or return_route != &"dashboard") and (paused or finished)
	pause_button.disabled = finished
	finish_button.disabled = finished
	pause_button.text = "SESSION_RESUME" if paused else "SESSION_PAUSE"
	if finished:
		state_label.text = "CLASSIC_RESULTS" if classic_finished else "SESSION_FINISHED"
	elif paused:
		state_label.text = "SESSION_PAUSED"
	else:
		state_label.text = "SESSION_RUNNING"
	_update_clock_label()


func _layout_hud() -> void:
	if not is_inside_tree():
		return
	var area := get_viewport().get_visible_rect().size
	var width := 420.0 if $Controls/PauseShade.visible else 330.0
	session_panel.custom_minimum_size.x = minf(width, maxf(0.0, area.x - 24.0))
	session_panel.reset_size()
	_position_hud()


func _position_hud() -> void:
	var area := get_viewport().get_visible_rect().size
	var center := (area - session_panel.size) * 0.5
	session_panel.position = center.max(Vector2(12, 12)) if $Controls/PauseShade.visible else Vector2(12, 12)


func _update_clock_label() -> void:
	var seconds := ceili(float(session.remaining_usec()) / USEC_PER_SECOND)
	if seconds != _shown_seconds:
		_shown_seconds = seconds
		clock_label.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _physics_process(delta: float) -> void:
	session.update()
	if session.state != SessionClock.State.RUNNING:
		return
	_update_clock_label()
	if _tracking != null:
		_step_tracking()
		return
	if _gridshot != null:
		_gridshot.fill(classic_config.target_lifetime_seconds(), session.elapsed_usec())
		return
	if _active_target != null:
		if _active_target.is_active():
			return
		_active_target = null
		_respawn_delay = 0.35
	if _respawn_delay > 0.0:
		_respawn_delay -= delta
		return
	var lifetime := classic_config.target_lifetime_seconds() if classic_config != null else 3.0
	if _microshot != null:
		_active_target = _microshot.spawn(lifetime)
	else:
		var marker := target_positions.get_child(_next_position) as Marker3D
		_next_position = (_next_position + 1) % target_positions.get_child_count()
		_active_target = target_pool.spawn(target_pool.to_local(marker.global_position), lifetime)
	if _active_target == null:
		_respawn_delay = 0.15
	else:
		_target_appeared_usec = session.elapsed_usec()
		if comparison != null:
			_trial_starting_aim = -shooter.lens.global_basis.z


func _step_tracking() -> void:
	var elapsed := session.elapsed_usec()
	var position := _tracking.position_at(elapsed)
	if _active_target == null:
		_active_target = target_pool.spawn(position, float(duration_seconds))
	if _active_target == null:
		return
	_active_target.position = position
	var on_target := camera.is_mouse_captured() and TrackingRun.aims_at(
		shooter.lens.global_transform, _active_target.global_position, _active_target.sphere.radius)
	_tracking.sample(elapsed, on_target)


func _finish_tracking_segment() -> void:
	if _tracking != null:
		_tracking.sample(session.elapsed_usec(), false)
		_refresh_metrics()


func _capture_shot_metrics(request: ShotEmitter.ShotRequest) -> void:
	var elapsed := session.elapsed_usec()
	if _gridshot == null:
		aim_metrics.capture(request, elapsed, _active_target, _target_appeared_usec, _trial_starting_aim)
		_trial_starting_aim = Vector3.ZERO
		return
	var cell := _gridshot.reference_for(request.pose)
	if cell == null:
		aim_metrics.capture(request, elapsed, null, -1)
	else:
		aim_metrics.capture(request, elapsed, cell.target, cell.appeared_usec)


func _refresh_metrics() -> void:
	if _tracking != null:
		var elapsed := session.elapsed_usec()
		var seconds := float(_tracking.on_target_usec) / USEC_PER_SECOND
		var percent := 100.0 * _tracking.on_target_usec / elapsed if elapsed > 0 else 0.0
		tracking_readout.text = tr(&"TRACKING_RESULT") % [seconds, percent]
		return
	var summary := aim_metrics.summary()
	shot_counts.text = tr(&"AIM_SHOT_COUNTS") % [summary.hits, summary.misses]
	if classic_config != null:
		score_label.text = tr(&"CLASSIC_SCORE") % ClassicConfig.score(summary.hits, summary.misses)
	var reaction := "—"
	if summary.average_reaction_usec != null:
		reaction = "%.1f ms" % (summary.average_reaction_usec / 1000.0)
	reaction_readout.text = tr(&"AIM_MEAN_REACTION") % reaction
	var error := "—"
	if summary.average_angular_error_degrees != null:
		error = "%.2f°" % summary.average_angular_error_degrees
	angular_readout.text = tr(&"AIM_MEAN_ANGLE") % error


func _show_shot_feedback(result: ShotEmitter.ShotResult) -> void:
	if aim_metrics.record(result):
		_refresh_metrics()
	match result.outcome:
		ShotEmitter.Outcome.HIT:
			shot_feedback.text = "ARENA_SHOT_HIT"
			if result.collider is Target:
				target_pool.release(result.collider)
		ShotEmitter.Outcome.BLOCKED:
			shot_feedback.text = "ARENA_SHOT_BLOCKED"
		ShotEmitter.Outcome.MISS:
			shot_feedback.text = "ARENA_SHOT_MISS"


func _return_to_menu() -> void:
	var result: Error
	if comparison == null and return_route == &"dashboard":
		result = get_tree().change_scene_to_file("res://app/main.tscn")
	else:
		var menu := (load("res://app/main.tscn") as PackedScene).instantiate()
		menu.initial_route = &"sensitivity_lab" if comparison != null else return_route
		menu.get_node("%SettingsPanel").settings_directory = settings_directory
		result = get_tree().change_scene_to_node(menu)
		if result != OK:
			menu.free()
	if result != OK:
		push_error("Could not return to the Ascend menu.")
