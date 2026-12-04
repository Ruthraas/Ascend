extends RefCounted

const History = preload("res://storage/session_history.gd")


static func verify_store(root: String) -> bool:
	var directory := root.path_join("history-store-test")
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return false
	var store := History.new(directory)
	var record := _record("0123456789abcdef0123456789abcdef", 200)
	var legacy := _record("0123456789abcdef0123456789abcdea", 100)
	var legacy_path: String = directory.path_join(legacy.id + ".json")
	var old_document := legacy.duplicate(true)
	old_document["version"] = 0
	if not _write(legacy_path, JSON.stringify(old_document)):
		return false
	var record_path: String = directory.path_join(record.id + ".json")
	if not _write(record_path + ".interrupted.tmp", "{"):
		return false
	if DirAccess.make_dir_absolute(record_path) != OK:
		return false
	var passed := store.save(record) != OK
	passed = passed and store.load_sessions() == JSON.parse_string(JSON.stringify([legacy]))
	passed = passed and DirAccess.get_files_at(directory).size() == 2
	var removed := DirAccess.remove_absolute(record_path)
	passed = passed and removed == OK and store.save(record) == OK and store.save(record) == OK
	var changed := record.duplicate(true)
	changed.metrics.hits = 2
	passed = passed and store.save(changed) == ERR_ALREADY_EXISTS
	var sessions := History.new(directory).load_sessions()
	passed = passed and sessions == JSON.parse_string(JSON.stringify([record, legacy]))
	passed = passed and store.save(legacy) == OK and FileAccess.get_file_as_string(legacy_path) == JSON.stringify(old_document)
	var unknown := _record("0123456789abcdef0123456789abcdeb", 300)
	var future_path: String = directory.path_join(unknown.id + ".json")
	var future := JSON.stringify({"version": 999, "session": unknown})
	passed = passed and _write(future_path, future) and store.save(unknown) != OK
	return passed and store.load_sessions() == sessions and FileAccess.get_file_as_string(future_path) == future


static func _record(id: String, unix_time: int) -> Dictionary:
	return {
		"id": id,
		"game": "valorant",
		"exercise": "gridshot",
		"difficulty": "normal",
		"seed": 77,
		"duration_seconds": 30,
		"elapsed_usec": 29_000_000,
		"finished_at_unix": unix_time,
		"metrics": {"hits": 1},
	}


static func _write(path: String, content: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	return file.store_string(content)
