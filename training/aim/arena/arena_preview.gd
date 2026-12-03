extends Node3D

const Profile = preload("res://games/game_profile.gd")
const FPSCamera = preload("res://training/aim/camera/fps_camera.gd")
const ShotEmitter = preload("res://training/aim/player/shot_emitter.gd")
const Settings = preload("res://storage/settings_store.gd")
const SettingsRuntime = preload("res://app/settings_runtime.gd")

var settings_directory: String = "user://"

@onready var camera: FPSCamera = $SpawnPoints/Start/Player/FPSCamera
@onready var shooter: ShotEmitter = $SpawnPoints/Start/Player/ShotEmitter
@onready var shot_feedback: Label = $Controls/ShotFeedback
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


func _show_shot_feedback(result: ShotEmitter.ShotResult) -> void:
	match result.outcome:
		ShotEmitter.Outcome.HIT:
			shot_feedback.text = "ARENA_SHOT_HIT"
		ShotEmitter.Outcome.BLOCKED:
			shot_feedback.text = "ARENA_SHOT_BLOCKED"
		ShotEmitter.Outcome.MISS:
			shot_feedback.text = "ARENA_SHOT_MISS"
