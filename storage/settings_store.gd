class_name SettingsStore
extends RefCounted

const SCHEMA_VERSION: int = 1
const MAX_EXACT_JSON_INTEGER: int = 9_007_199_254_740_991
const DEFAULT_CONTROLS: Dictionary = {
	"move_forward": KEY_W,
	"move_backward": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_SPACE,
	"fire": -MOUSE_BUTTON_LEFT,
}
const DEFAULTS: Dictionary = {
	"locale": "",
	"fullscreen": false,
	"resolution": [1152, 648],
	"graphics_quality": 0,
	"controls": DEFAULT_CONTROLS,
	"max_fps": 0,
	"master_volume": 1.0,
	"reduced_motion": false,
}

class Snapshot:
	var error: Error = ERR_FILE_NOT_FOUND
	var preferences: Dictionary = {}

static var _io_lock := Mutex.new()
var _path: String


func _init(path: String = "user://settings.json") -> void:
	_path = ProjectSettings.globalize_path(path)


func load_settings() -> Dictionary:
	_io_lock.lock()
	var snapshot := _read(_path)
	if snapshot.error != OK:
		snapshot = _read(_path + ".bak")
	_io_lock.unlock()
	return snapshot.preferences if snapshot.error == OK else _default_preferences()


func save_settings(preferences: Dictionary) -> Error:
	var normalized := _normalize(preferences)
	if normalized.is_empty():
		return ERR_INVALID_PARAMETER

	_io_lock.lock()
	var result := _save(normalized)
	_io_lock.unlock()
	return result


func _save(preferences: Dictionary) -> Error:
	var backup_path := _path + ".bak"
	var current := _read(_path)
	var backup := _read(backup_path)
	for snapshot: Snapshot in [current, backup]:
		match snapshot.error:
			OK, ERR_FILE_NOT_FOUND, ERR_FILE_CORRUPT:
				pass
			_:
				return snapshot.error

	if current.error == OK:
		var backup_error := _replace(backup_path, current.preferences)
		if backup_error != OK:
			return backup_error
	return _replace(_path, preferences)


func _read(path: String) -> Snapshot:
	var snapshot := Snapshot.new()
	if not FileAccess.file_exists(path):
		return snapshot

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		snapshot.error = FileAccess.get_open_error()
		return snapshot
	var content := file.get_as_text()
	var read_error := file.get_error()
	file.close()
	if read_error != OK and read_error != ERR_FILE_EOF:
		snapshot.error = read_error
		return snapshot

	snapshot.error = ERR_FILE_CORRUPT
	var json := JSON.new()
	if json.parse(content) != OK or not json.data is Dictionary:
		return snapshot

	var document: Dictionary = json.data
	var version: Variant = document.get("version")
	if not _is_nonnegative_integer(version):
		return snapshot
	if version > SCHEMA_VERSION:
		snapshot.error = ERR_UNAVAILABLE
		return snapshot

	var preferences: Variant = document.get("preferences")
	if version == 0:
		# Version 0 uses the flat migration format.
		document.erase("version")
		preferences = document
	if not preferences is Dictionary:
		return snapshot
	snapshot.preferences = _normalize(preferences)
	if not snapshot.preferences.is_empty():
		snapshot.error = OK
	return snapshot


func _replace(path: String, preferences: Dictionary) -> Error:
	var temp := "%s.%d.%d.tmp" % [path, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()

	var document := {"version": SCHEMA_VERSION, "preferences": preferences}
	var written := file.store_string(JSON.stringify(document, "\t", true, true) + "\n")
	file.flush()
	var result := file.get_error()
	file.close()
	if not written and result == OK:
		result = ERR_FILE_CANT_WRITE
	if result == OK:
		result = DirAccess.rename_absolute(temp, path)
	if result != OK:
		DirAccess.remove_absolute(temp)
	return result


func _default_preferences() -> Dictionary:
	return DEFAULTS.duplicate(true)


func _normalize(preferences: Dictionary) -> Dictionary:
	var normalized := _default_preferences()
	for key: Variant in preferences:
		var value: Variant = preferences[key]
		match key:
			"locale":
				if not value is String or value not in ["", "en", "pt_BR"]:
					return {}
			"fullscreen", "reduced_motion":
				if not value is bool:
					return {}
			"resolution":
				if not value is Array or value.size() != 2:
					return {}
				if not _is_nonnegative_integer(value[0]) or not _is_nonnegative_integer(value[1]):
					return {}
				if value[0] == 0 or value[1] == 0 or value[0] > 16_384 or value[1] > 16_384:
					return {}
				value = [int(value[0]), int(value[1])]
			"graphics_quality":
				if not _is_nonnegative_integer(value) or value > 2:
					return {}
				value = int(value)
			"controls":
				if not value is Dictionary:
					return {}
				value = normalize_controls(value)
				if value.is_empty():
					return {}
			"max_fps":
				if not _is_nonnegative_integer(value):
					return {}
				value = int(value)
			"master_volume":
				if not (value is float or value is int) or not (0.0 <= value and value <= 1.0):
					return {}
				value = float(value)
			_:
				return {}
		normalized[key] = value
	return normalized


static func _is_nonnegative_integer(value: Variant) -> bool:
	return (
		(value is int or value is float)
		and 0 <= value
		and value <= MAX_EXACT_JSON_INTEGER
		and floorf(value) == value
	)

static func normalize_controls(controls: Dictionary) -> Dictionary:
	var normalized := DEFAULT_CONTROLS.duplicate()
	var valid_codes := binding_codes()
	for action: Variant in controls:
		var binding: Variant = controls[action]
		if not normalized.has(action) or not (binding is int or binding is float):
			return {}
		if not is_finite(binding) or not (absf(binding) <= KEY_UNKNOWN and floorf(binding) == binding):
			return {}
		if not valid_codes.has(int(binding)):
			return {}
		normalized[action] = int(binding)
	var claimed: Dictionary = {}
	for binding: int in normalized.values():
		if claimed.has(binding):
			return {}
		claimed[binding] = true
	return normalized


static func binding_codes() -> Array[int]:
	var codes: Array[int] = [
		KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT, KEY_SPACE, KEY_SHIFT, KEY_CTRL,
		-MOUSE_BUTTON_LEFT, -MOUSE_BUTTON_RIGHT, -MOUSE_BUTTON_MIDDLE,
	]
	for letter: int in range(KEY_A, KEY_Z + 1):
		codes.append(letter)
	return codes
