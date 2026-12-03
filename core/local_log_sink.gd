extends RefCounted

enum Level { DEBUG, INFO, WARNING, ERROR }
enum Event { STARTUP }

const MAX_FILE_BYTES: int = 128 * 1024
const CURRENT_FILE: String = "ascend.jsonl"
const PREVIOUS_FILE: String = "ascend.previous.jsonl"
const LINE_FEED: int = 10

static var _lock := Mutex.new()

var _directory: String


func _init(directory: String = "user://diagnostics") -> void:
	_directory = ProjectSettings.globalize_path(directory)


func write(level: Level, event: Event, error: Error = OK) -> Error:
	var severity: Variant = Level.find_key(level)
	var event_name: Variant = Event.find_key(event)
	if severity == null or event_name == null or error < OK or error > ERR_PRINTER_ON_FIRE:
		return ERR_INVALID_PARAMETER

	var record := {
		"utc": Time.get_datetime_string_from_system(true) + "Z",
		"level": severity,
		"event": event_name,
		"error": error,
	}
	var line := (JSON.stringify(record) + "\n").to_utf8_buffer()

	_lock.lock()
	var result := _append(line)
	_lock.unlock()
	return result


func _append(line: PackedByteArray) -> Error:
	var directory_error := DirAccess.make_dir_recursive_absolute(_directory)
	if directory_error != OK:
		return directory_error
	if not DirAccess.dir_exists_absolute(_directory):
		return ERR_CANT_CREATE

	var current_path := _directory.path_join(CURRENT_FILE)
	var previous_path := _directory.path_join(PREVIOUS_FILE)
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(current_path) else FileAccess.WRITE
	var file := FileAccess.open(current_path, mode)
	if file == null:
		return FileAccess.get_open_error()

	var length := file.get_length()
	var needs_separator := false
	if length > 0:
		file.seek(length - 1)
		needs_separator = file.get_8() != LINE_FEED

	if length + line.size() + int(needs_separator) > MAX_FILE_BYTES:
		file.close()
		if length <= MAX_FILE_BYTES:
			var rotation_error := DirAccess.rename_absolute(current_path, previous_path)
			if rotation_error != OK:
				return rotation_error
		file = FileAccess.open(current_path, FileAccess.WRITE)
		if file == null:
			return FileAccess.get_open_error()
		needs_separator = false

	file.seek_end()
	if needs_separator:
		# Keep an interrupted final record separate from the next complete record.
		line.insert(0, LINE_FEED)
	var expected_length := file.get_position() + line.size()
	var written := file.store_buffer(line)
	file.flush()
	var result := file.get_error()
	var complete := file.get_length() == expected_length
	file.close()
	if (not written or not complete) and result == OK:
		return ERR_FILE_CANT_WRITE
	return result
