class_name GameProfile
extends RefCounted

const Store = preload("res://storage/game_settings_store.gd")
const SCHEMA_VERSION: int = 1
const DEFAULT_ID: String = "valorant"

var id: String
var display_name: String
var yaw_degrees_per_count: float
var yaw_source: String
var default_preferences: Dictionary


static func load_profile(game_id: String = DEFAULT_ID, directory: String = "res://games/profiles") -> GameProfile:
	if not game_id.is_valid_ascii_identifier() or game_id != game_id.to_lower():
		return null
	var file := FileAccess.open(directory.path_join(game_id + ".json"), FileAccess.READ)
	if file == null:
		return null
	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()
	if error != OK or not json.data is Dictionary:
		return null

	var data: Dictionary = json.data
	var version: Variant = data.get("version")
	var yaw: Variant = data.get("yaw_degrees_per_count")
	var name: Variant = data.get("display_name")
	var source: Variant = data.get("yaw_source")
	var preferences: Variant = data.get("default_preferences")
	if not (version is int or version is float) or version != SCHEMA_VERSION:
		return null
	if data.get("id") != game_id or not name is String or name.strip_edges().is_empty():
		return null
	if not (yaw is int or yaw is float) or not is_finite(yaw) or yaw <= 0.0:
		return null
	if not source is String or source.strip_edges().is_empty() or not preferences is Dictionary:
		return null
	var defaults := Store.validate_preferences(preferences)
	if defaults.is_empty():
		return null

	var profile := GameProfile.new()
	profile.id = game_id
	profile.display_name = name
	profile.yaw_degrees_per_count = yaw
	profile.yaw_source = source
	profile.default_preferences = defaults
	return profile


func settings_store(directory: String = "user://") -> Store:
	return Store.new(directory.path_join("settings-%s.json" % id), default_preferences)
