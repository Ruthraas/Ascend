class_name GameSettingsStore
extends "res://storage/settings_store.gd"

const MIN_HORIZONTAL_FOV: float = 1.0
const MAX_HORIZONTAL_FOV: float = 179.0

var _game_defaults: Dictionary


func _init(path: String, defaults: Dictionary) -> void:
	super(path)
	_game_defaults = defaults.duplicate()


func _default_preferences() -> Dictionary:
	return _game_defaults.duplicate()


func _normalize(preferences: Dictionary) -> Dictionary:
	var merged := _game_defaults.merged(preferences, true)
	var fov: Variant = merged.get("horizontal_fov_degrees")
	if _is_positive_number(fov) and fov < 180.0:
		# Older saves allowed the full open interval (0°, 180°).
		merged["horizontal_fov_degrees"] = clampf(fov, MIN_HORIZONTAL_FOV, MAX_HORIZONTAL_FOV)
	return validate_preferences(merged)


static func validate_preferences(preferences: Dictionary) -> Dictionary:
	var sensitivity: Variant = preferences.get("sensitivity")
	var dpi: Variant = preferences.get("dpi")
	var fov: Variant = preferences.get("horizontal_fov_degrees")
	if preferences.size() != 3:
		return {}
	if not _is_positive_number(sensitivity):
		return {}
	if not _is_nonnegative_integer(dpi) or dpi == 0:
		return {}
	if not _is_positive_number(fov) or fov < MIN_HORIZONTAL_FOV or fov > MAX_HORIZONTAL_FOV:
		return {}
	return {
		"sensitivity": float(sensitivity),
		"dpi": int(dpi),
		"horizontal_fov_degrees": float(fov),
	}


static func _is_positive_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value > 0.0
