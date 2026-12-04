extends RefCounted

const Config = preload("res://training/custom/custom_exercise.gd")
const VERSION: int = 1
const FORMAT := "ascend.custom_exercise"
const MAX_BYTES: int = 65_536
const MAX_NAME_LENGTH: int = 60
const FILE_NAME := "preset.json"
const DIRECTORY := "custom_presets"

static var _io_lock := Mutex.new()
var _directory: String


func _init(directory: String = "user://") -> void:
	_directory = ProjectSettings.globalize_path(directory.path_join(DIRECTORY))


func list_presets() -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	var directory := DirAccess.open(_directory)
	if directory == null:
		return records
	for entry: String in directory.get_directories():
		if entry.length() != 64 or not entry.is_valid_hex_number(false):
			continue
		var loaded := read_file(_directory.path_join(entry).path_join(FILE_NAME))
		if loaded.error == OK and _key(loaded.name) == entry:
			records.append(loaded)
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name.nocasecmp_to(b.name) < 0)
	return records


func save_preset(name: String, config: Config) -> Error:
	var content := _encode(name.strip_edges(), config)
	if content.is_empty():
		return ERR_INVALID_PARAMETER
	_io_lock.lock()
	var result := _publish(name.strip_edges(), content)
	_io_lock.unlock()
	return result


func import_preset(path: String) -> Error:
	var imported := read_file(path)
	if imported.error != OK:
		return imported.error
	return save_preset(imported.name, imported.config)


static func export_preset(path: String, name: String, config: Config) -> Error:
	var content := _encode(name.strip_edges(), config)
	if content.is_empty() or path.get_extension().to_lower() != "json":
		return ERR_INVALID_PARAMETER
	_io_lock.lock()
	var result := _write_new(ProjectSettings.globalize_path(path), content)
	_io_lock.unlock()
	return result


static func read_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": FileAccess.get_open_error()}
	if file.get_length() > MAX_BYTES:
		return {"error": ERR_FILE_CORRUPT}
	var content := file.get_as_text()
	var read_error := file.get_error()
	if read_error != OK and read_error != ERR_FILE_EOF:
		return {"error": read_error}
	var json := JSON.new()
	if json.parse(content) != OK or not json.data is Dictionary:
		return {"error": ERR_FILE_CORRUPT}
	var document: Dictionary = json.data
	var version: Variant = document.get("version")
	if document.get("format") != FORMAT or not (version is int or version is float) or not is_finite(version) or version != floorf(version):
		return {"error": ERR_FILE_CORRUPT}
	if version != VERSION:
		return {"error": ERR_UNAVAILABLE}
	var name: Variant = document.get("name")
	var parameters: Variant = document.get("exercise")
	if not name is String or not _valid_name(name) or not parameters is Dictionary:
		return {"error": ERR_FILE_CORRUPT}
	var config := Config.create(parameters)
	if config == null:
		return {"error": ERR_FILE_CORRUPT}
	return {"error": OK, "name": name, "config": config}


func _publish(name: String, content: String) -> Error:
	var result := DirAccess.make_dir_recursive_absolute(_directory)
	if result != OK:
		return result
	var destination := _directory.path_join(_key(name))
	if DirAccess.dir_exists_absolute(destination):
		return ERR_ALREADY_EXISTS
	var staging := _directory.path_join("." + _token() + ".tmp")
	result = DirAccess.make_dir_absolute(staging)
	if result != OK:
		return result
	result = _write_new(staging.path_join(FILE_NAME), content)
	if result == OK:
		result = DirAccess.rename_absolute(staging, destination)
	if result == OK:
		return OK
	if FileAccess.file_exists(staging.path_join(FILE_NAME)):
		DirAccess.remove_absolute(staging.path_join(FILE_NAME))
	DirAccess.remove_absolute(staging)
	return ERR_ALREADY_EXISTS if DirAccess.dir_exists_absolute(destination) else result


static func _write_new(path: String, content: String) -> Error:
	if FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	var temporary := path + "." + _token() + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(content)
	file.flush()
	var result := file.get_error()
	file.close()
	if result == OK and not written:
		result = ERR_FILE_CANT_WRITE
	if result == OK:
		result = ERR_ALREADY_EXISTS if FileAccess.file_exists(path) else DirAccess.rename_absolute(temporary, path)
	if result != OK:
		DirAccess.remove_absolute(temporary)
	return result


static func _encode(name: String, config: Config) -> String:
	if not _valid_name(name) or config == null:
		return ""
	var values := config.to_dictionary()
	if not Config.invalid_field(values).is_empty():
		return ""
	return JSON.stringify({"format": FORMAT, "version": VERSION, "name": name, "exercise": values}, "\t", true, true) + "\n"


static func _valid_name(name: String) -> bool:
	if name.strip_edges() != name or name.is_empty() or name.length() > MAX_NAME_LENGTH:
		return false
	for index: int in name.length():
		var codepoint := name.unicode_at(index)
		if codepoint < 32 or codepoint == 127:
			return false
	return true


static func _key(name: String) -> String:
	return name.to_lower().sha256_text()


static func _token() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
