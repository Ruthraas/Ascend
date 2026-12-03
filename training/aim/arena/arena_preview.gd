extends Node3D

const Profile = preload("res://games/game_profile.gd")
const FPSCamera = preload("res://training/aim/camera/fps_camera.gd")
const ShotEmitter = preload("res://training/aim/player/shot_emitter.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const TargetPool = preload("res://training/aim/targets/target_pool.gd")
const Settings = preload("res://storage/settings_store.gd")
const SettingsRuntime = preload("res://app/settings_runtime.gd")

var settings_directory: String = "user://"
var _active_target: Target
var _next_position: int = 0
var _respawn_delay: float = 0.0

@onready var camera: FPSCamera = $SpawnPoints/Start/Player/FPSCamera
@onready var shooter: ShotEmitter = $SpawnPoints/Start/Player/ShotEmitter
@onready var shot_feedback: Label = $Controls/ShotFeedback
@onready var target_pool: TargetPool = $TargetPool
@onready var target_positions: Node3D = $TargetPositions
@onready var mouse_help: Label = $Controls/MouseHelp


func _ready() -> void:
	camera.capture_on_click = true
	shooter.shot_resolved.connect(_show_shot_feedback)
	var controls: Dictionary = Settings.new(settings_directory.path_join("settings.json")).load_settings().controls
	SettingsRuntime.apply_controls(controls)
	if controls != Settings.DEFAULT_CONTROLS:
		mouse_help.text = "ARENA_CUSTOM_MOVEMENT_HELP"

	var profile := Profile.load_profile()
	if profile == null:
		push_warning("VALORANT profile unavailable. The preview uses the camera defaults.")
		return
	var preferences := profile.settings_store(settings_directory).load_settings()
	if camera.apply_profile(profile, preferences) != OK:
		push_warning("VALORANT camera preferences could not be applied. Trying the profile defaults.")
		camera.apply_profile(profile, profile.default_preferences)


func _physics_process(delta: float) -> void:
	if _active_target != null:
		if _active_target.is_active():
			return
		_active_target = null
		_respawn_delay = 0.35
	if _respawn_delay > 0.0:
		_respawn_delay -= delta
		return
	var marker := target_positions.get_child(_next_position) as Marker3D
	_next_position = (_next_position + 1) % target_positions.get_child_count()
	_active_target = target_pool.spawn(target_pool.to_local(marker.global_position), 3.0)
	if _active_target == null:
		_respawn_delay = 0.15


func _show_shot_feedback(result: ShotEmitter.ShotResult) -> void:
	match result.outcome:
		ShotEmitter.Outcome.HIT:
			shot_feedback.text = "ARENA_SHOT_HIT"
			if result.collider is Target:
				target_pool.release(result.collider)
		ShotEmitter.Outcome.BLOCKED:
			shot_feedback.text = "ARENA_SHOT_BLOCKED"
		ShotEmitter.Outcome.MISS:
			shot_feedback.text = "ARENA_SHOT_MISS"
