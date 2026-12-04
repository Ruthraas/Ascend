extends RefCounted

const Library = preload("res://storage/rhythm_library.gd")
const PANEL: PackedScene = preload("res://app/local_audio_panel.tscn")


static func verify_library(tree: SceneTree, directory: String) -> bool:
	var path := directory.path_join("rhythm-library")
	var library := Library.new(path)
	var analysis := {"beats": [0.25, 0.75], "segments": [], "bpm": 120.0, "confidence": 1.0, "offset_seconds": 0.25, "duration_seconds": 1.0}
	var passed := library.index_track("track-a", "C:/music/first.ogg") == OK
	passed = passed and library.save_analysis("track-a", analysis) == OK
	library = Library.new(path)
	passed = passed and library.cached("track-a").bpm == 120.0
	passed = passed and library.index_track("track-a", "C:/moved/first.ogg") == OK
	passed = passed and library.tracks()["track-a"].path == "C:/moved/first.ogg" and library.cached("track-a").bpm == 120.0
	passed = passed and library.index_track("replacement", "C:/moved/first.ogg") == OK
	passed = passed and not library.tracks().has("track-a") and library.cached("replacement").is_empty()
	passed = passed and library.remove_track("replacement") == OK and Library.new(path).tracks().is_empty()

	var panel := PANEL.instantiate()
	tree.root.add_child(panel)
	panel.open_library(path)
	panel.open_track("res://tests/fixtures/local_audio/tone.wav")
	panel.cancel.pressed.emit()
	for frame: int in 120:
		await tree.process_frame
		if not panel.is_processing():
			break
	passed = passed and panel.status.text == "RHYTHM_LIBRARY_CANCELED" and Library.new(path).tracks().is_empty()
	panel.queue_free()
	await tree.process_frame
	return passed
