extends RefCounted

const VERSION: int = 1
const ANALYSIS_VERSION: int = 1

var _path: String
var _entries: Dictionary = {}
var _read_only := false


func _init(directory: String) -> void:
	_path = ProjectSettings.globalize_path(directory.path_join("rhythm_library.json"))
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return
	var saved: Variant = JSON.parse_string(file.get_as_text())
	if not saved is Dictionary or saved.get("version") != VERSION or not saved.get("tracks") is Dictionary:
		_read_only = true
		return
	for id: String in saved.tracks:
		var entry: Variant = saved.tracks[id]
		if entry is Dictionary and entry.get("path") is String and not entry.path.is_empty():
			_entries[id] = entry


func tracks() -> Dictionary:
	return _entries.duplicate(true)


func cached(id: String) -> Dictionary:
	var entry: Dictionary = _entries.get(id, {})
	var analysis: Variant = entry.get("analysis")
	if entry.get("analysis_version") != ANALYSIS_VERSION or not analysis is Dictionary:
		return {}
	if not analysis.get("beats") is Array or not analysis.get("segments") is Array:
		return {}
	for key: String in ["bpm", "confidence", "duration_seconds"]:
		var value: Variant = analysis.get(key)
		if not (value is int or value is float) or not is_finite(value):
			return {}
	var previous := -1.0
	for beat: Variant in analysis.beats:
		if not _number(beat) or beat <= previous or beat < 0.0 or beat >= analysis.duration_seconds:
			return {}
		previous = beat
	if analysis.bpm > 0.0 and not _number(analysis.get("offset_seconds")):
		return {}
	for segment: Variant in analysis.segments:
		if not segment is Dictionary or not _number(segment.get("bpm")) or not _number(segment.get("time_seconds")):
			return {}
	return analysis.duplicate(true)


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


func index_track(id: String, path: String) -> Error:
	if id.is_empty() or path.is_empty():
		return ERR_INVALID_PARAMETER
	if _entries.has(id) and _entries[id].path == path:
		return OK
	var updated := _entries.duplicate()
	for key: String in _entries:
		if key != id and _entries[key].path == path:
			updated.erase(key)
	var entry: Dictionary = updated.get(id, {}).duplicate()
	entry["path"] = path
	updated[id] = entry
	return _commit(updated)


func save_analysis(id: String, analysis: Dictionary) -> Error:
	if not _entries.has(id):
		return ERR_FILE_NOT_FOUND
	var updated := _entries.duplicate()
	var entry: Dictionary = _entries[id].duplicate()
	entry["analysis_version"] = ANALYSIS_VERSION
	entry["analysis"] = analysis.duplicate(true)
	updated[id] = entry
	return _commit(updated)


func remove_track(id: String) -> Error:
	var updated := _entries.duplicate()
	if not updated.erase(id):
		return OK
	return _commit(updated)


func _commit(updated: Dictionary) -> Error:
	if _read_only:
		return ERR_FILE_UNRECOGNIZED
	var error := DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	if error != OK:
		return error
	var temp := "%s.%d.%d.tmp" % [_path, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(JSON.stringify({"version": VERSION, "tracks": updated}, "", true, true))
	file.flush()
	error = file.get_error()
	file.close()
	if not written and error == OK:
		error = ERR_FILE_CANT_WRITE
	if error == OK:
		error = DirAccess.rename_absolute(temp, _path)
	if error == OK:
		_entries = updated
	else:
		DirAccess.remove_absolute(temp)
	return error
