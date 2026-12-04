extends "res://storage/settings_store.gd"

const PRESET_COUNT: int = 3
const SLIDERS := {"thickness": Vector2i(1, 8), "length": Vector2i(0, 24), "gap": Vector2i(0, 20), "outline": Vector2i(0, 4)}
const DEFAULT_PRESET := {"color": "ebfcff", "thickness": 4, "length": 0, "gap": 0, "outline": 0, "dot": true}


func _init(directory: String = "user://") -> void:
	super(directory.path_join("crosshair.json"))


func _default_preferences() -> Dictionary:
	return {"active": 0, "presets": [
		DEFAULT_PRESET.duplicate(),
		{"color": "65ffaa", "thickness": 2, "length": 7, "gap": 4, "outline": 1, "dot": false},
		{"color": "ff75cb", "thickness": 2, "length": 4, "gap": 3, "outline": 1, "dot": true},
	]}


func _normalize(preferences: Dictionary) -> Dictionary:
	var active: Variant = preferences.get("active")
	var raw: Variant = preferences.get("presets")
	if not _is_nonnegative_integer(active) or active >= PRESET_COUNT or not raw is Array or raw.size() != PRESET_COUNT:
		return {}
	var presets: Array[Dictionary] = []
	for item: Variant in raw:
		if not item is Dictionary:
			return {}
		var preset := validate_preset(item)
		if preset.is_empty():
			return {}
		presets.append(preset)
	return {"active": int(active), "presets": presets}


static func validate_preset(preset: Dictionary) -> Dictionary:
	var color: Variant = preset.get("color")
	var dot: Variant = preset.get("dot")
	if not color is String or color.length() != 6 or not Color.html_is_valid(color) or not dot is bool:
		return {}
	var result := {"color": color.to_lower(), "dot": dot}
	for field: String in SLIDERS:
		var value: Variant = preset.get(field)
		var bounds: Vector2i = SLIDERS[field]
		if not _is_nonnegative_integer(value) or value < bounds.x or value > bounds.y:
			return {}
		result[field] = int(value)
	if result.length == 0 and not result.dot:
		return {}
	return result
