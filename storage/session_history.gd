extends RefCounted

const VERSION: int = 1

static var _write_lock := Mutex.new()
var _directory: String


func _init(directory: String = "user://session_history") -> void:
	_directory = ProjectSettings.globalize_path(directory)


static func new_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


func save(record: Dictionary) -> Error:
	if not _is_record(record):
		return ERR_INVALID_PARAMETER
	_write_lock.lock()
	var result := _save(record)
	_write_lock.unlock()
	return result


func load_sessions() -> Array[Dictionary]:
	var sessions: Array[Dictionary] = []
	var directory := DirAccess.open(_directory)
	if directory == null:
		return sessions
	for filename: String in directory.get_files():
		if filename.get_extension() != "json":
			continue
		var record := _read(_directory.path_join(filename))
		if not record.is_empty() and record.id == filename.get_basename():
			sessions.append(record)
	sessions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.finished_at_unix == b.finished_at_unix:
			return a.id < b.id
		return a.finished_at_unix > b.finished_at_unix)
	return sessions


func _save(record: Dictionary) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(_directory)
	if error != OK:
		return error
	var path := _directory.path_join(record.id + ".json")
	if FileAccess.file_exists(path):
		var previous := _read(path)
		if previous.is_empty():
			return ERR_FILE_CORRUPT
		var normalized: Variant = JSON.parse_string(JSON.stringify(record, "", true, true))
		return OK if previous == normalized else ERR_ALREADY_EXISTS

	var temp := path + "." + new_id() + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(JSON.stringify({"version": VERSION, "session": record}, "", true, true) + "\n")
	file.flush()
	error = file.get_error()
	file.close()
	if not written and error == OK:
		error = ERR_FILE_CANT_WRITE
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
	return error


func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var document: Variant = JSON.parse_string(file.get_as_text())
	if not document is Dictionary:
		return {}
	var record: Variant
	match document.get("version"):
		0.0:
			document.erase("version")
			record = document
		1.0:
			record = document.get("session")
		_:
			return {}
	return record if record is Dictionary and _is_record(record) else {}


static func _is_record(record: Dictionary) -> bool:
	var id: Variant = record.get("id")
	return (
		id is String and id.length() == 32 and id == id.to_lower() and id.is_valid_hex_number() and not id.begins_with("-") and not id.begins_with("+")
		and record.get("game") is String and record.get("exercise") is String
		and record.get("difficulty") is String and record.get("metrics") is Dictionary
		and _is_count(record.get("finished_at_unix")) and _is_count(record.get("elapsed_usec"))
		and _is_count(record.get("duration_seconds")) and _is_exact_integer(record.get("seed"))
	)


static func _is_count(value: Variant) -> bool:
	return _is_exact_integer(value) and value >= 0


static func _is_exact_integer(value: Variant) -> bool:
	return (value is int or value is float) and absf(value) <= 9_007_199_254_740_991 and value == floorf(value)
