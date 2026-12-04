extends RefCounted

const Loader = preload("res://audio/local_track_loader.gd")
const PANEL: PackedScene = preload("res://app/local_audio_panel.tscn")
const FIXTURES := "res://tests/fixtures/local_audio"


static func verify_audio(tree: SceneTree, directory: String) -> bool:
	for extension: String in ["mp3", "wav", "ogg"]:
		var audio := Loader.load_audio(FIXTURES.path_join("tone." + extension))
		if not audio.status.is_empty() or audio.stream.get_length() <= 0.1:
			return false
	var invalid := directory.path_join("invalid.wav")
	var file := FileAccess.open(invalid, FileAccess.WRITE)
	file.store_string("not an audio file")
	file.close()
	var passed: bool = Loader.load_audio(invalid).status == "RHYTHM_AUDIO_INVALID"
	passed = passed and Loader.load_audio(directory.path_join("missing.mp3")).status == "RHYTHM_AUDIO_UNREADABLE"
	passed = passed and Loader.load_audio(directory.path_join("fake.txt")).status == "RHYTHM_AUDIO_FORMAT"
	var panel := PANEL.instantiate()
	tree.root.add_child(panel)
	panel.open_track(FIXTURES.path_join("tone.ogg"))
	for index: int in 100:
		await tree.process_frame
		if not panel.pick.disabled:
			break
	passed = passed and panel.player.stream is AudioStreamOggVorbis and not panel.toggle.disabled
	panel.toggle.pressed.emit()
	passed = passed and panel.player.playing
	panel.stop_preview()
	await tree.create_timer(0.15).timeout
	panel.queue_free()
	await tree.process_frame
	return passed
