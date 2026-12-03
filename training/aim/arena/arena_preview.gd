extends Node3D

const Profile = preload("res://games/game_profile.gd")
const FPSCamera = preload("res://training/aim/camera/fps_camera.gd")

var settings_directory: String = "user://"

@onready var camera: FPSCamera = $SpawnPoints/Start/FPSCamera


func _ready() -> void:
	var profile := Profile.load_profile()
	if profile == null:
		push_warning("VALORANT profile unavailable. The preview uses the camera defaults.")
		return
	var preferences := profile.settings_store(settings_directory).load_settings()
	if camera.apply_profile(profile, preferences) != OK:
		push_warning("VALORANT camera preferences could not be applied. Trying the profile defaults.")
		camera.apply_profile(profile, profile.default_preferences)
