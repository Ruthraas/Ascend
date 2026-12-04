extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

signal preview_started
signal chart_requested(stream: AudioStream, beatmap: Beatmap, track_id: String)

const Library = preload("res://storage/rhythm_library.gd")
const Beatmap = preload("res://audio/rhythm_beatmap.gd")
const BeatAnalysis = preload("res://audio/local_beat_analysis.gd")
const Loader = preload("res://audio/local_track_loader.gd")

var _worker: Thread
var _library: Library
var _canceled := false
var _analyzing := false
var _analysis: Dictionary = {}
var _pending_path: String
var _track_id: String

@onready var library_picker: OptionButton = $LibraryPicker
@onready var cancel: Button = $Cancel
@onready var analyze_button: Button = $Analyze
@onready var analysis_result: Label = $AnalysisResult
@onready var pick: Button = $Pick
@onready var toggle: Button = $Preview
@onready var status: Label = $Status
@onready var player: AudioStreamPlayer = $Player
@onready var chooser: FileDialog = $Chooser


func _ready() -> void:
	set_process(false)
	$LibraryActions/OpenSaved.pressed.connect(_open_saved)
	$LibraryActions/RemoveSaved.pressed.connect(_remove_saved)
	cancel.pressed.connect(func() -> void:
		_canceled = true
		cancel.hide())
	analyze_button.pressed.connect(_analyze_track)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	add_child(actions)
	move_child(actions, pick.get_index())
	Form.move(self, actions, ["Pick", "Preview", "Analyze"])
	Form.action(pick, true, 168.0)
	Form.action(toggle, false, 168.0)
	Form.action(analyze_button, false, 168.0)
	$BeatmapEditor/Train.pressed.connect(_launch_chart)
	for level: String in Beatmap.DIFFICULTIES:
		$BeatmapEditor/Difficulty.add_item("CLASSIC_" + level.to_upper())
	$BeatmapEditor/Difficulty.select(1)
	var downloads := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if not downloads.is_empty() and DirAccess.dir_exists_absolute(downloads):
		chooser.current_dir = downloads
	pick.pressed.connect(func() -> void: chooser.popup_centered_ratio(0.75))
	chooser.file_selected.connect(open_track)
	toggle.pressed.connect(_toggle)
	player.finished.connect(stop_preview)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			stop_preview())


func open_library(directory: String) -> void:
	if _library == null:
		_library = Library.new(directory)
		_refresh_library()


func _refresh_library() -> void:
	var tracks := _library.tracks()
	library_picker.clear()
	for id: String in tracks:
		library_picker.add_item(str(tracks[id].path).get_file())
		var index := library_picker.item_count - 1
		library_picker.set_item_metadata(index, id)
		library_picker.set_item_tooltip(index, tracks[id].path)
	$LibraryActions.visible = not tracks.is_empty()
	library_picker.visible = not tracks.is_empty()


func _open_saved() -> void:
	if _worker != null or library_picker.selected < 0:
		return
	var id: String = library_picker.get_selected_metadata()
	var path: String = _library.tracks()[id].path
	if not FileAccess.file_exists(path):
		status.text = "RHYTHM_LIBRARY_MOVED"
		return
	open_track(path)


func _remove_saved() -> void:
	if _worker != null or library_picker.selected < 0:
		return
	var id: String = library_picker.get_selected_metadata()
	if _library.remove_track(id) == OK:
		_refresh_library()
	else:
		status.text = "RHYTHM_LIBRARY_ERROR"


func open_track(path: String) -> void:
	if _worker != null:
		return
	stop_preview()
	player.stream = null
	_analysis.clear()
	analysis_result.hide()
	$BeatmapEditor.hide()
	_pending_path = path
	_worker = Thread.new()
	if _worker.start(Loader.load_audio.bind(path)) != OK:
		_worker = null
		status.text = "RHYTHM_AUDIO_UNREADABLE"
		return
	status.text = "RHYTHM_AUDIO_LOADING"
	pick.disabled = true
	toggle.disabled = true
	analyze_button.disabled = true
	_canceled = false
	cancel.show()
	set_process(true)


func _process(_delta: float) -> void:
	if _worker.is_alive():
		return
	var result: Dictionary = _worker.wait_to_finish()
	_worker = null
	set_process(false)
	pick.disabled = false
	cancel.hide()
	if _canceled:
		_analyzing = false
		status.text = "RHYTHM_LIBRARY_CANCELED"
		toggle.disabled = player.stream == null
		analyze_button.disabled = player.stream == null
		return
	if _analyzing:
		_analyzing = false
		_analysis = result
		$BeatmapEditor.visible = not result.beats.is_empty()
		refresh_analysis_language()
		status.text = _pending_path.get_file()
		if _library != null and _library.save_analysis(_track_id, result) != OK:
			status.text = "RHYTHM_LIBRARY_ERROR"
		toggle.disabled = false
		analyze_button.disabled = false
		return
	if result.status.is_empty():
		_analysis.clear()
		analysis_result.hide()
		player.stream = result.stream
		_track_id = result.track_id
		status.text = _pending_path.get_file()
		if _library != null:
			if _library.index_track(_track_id, _pending_path) != OK:
				status.text = "RHYTHM_LIBRARY_ERROR"
			else:
				_refresh_library()
				_analysis = _library.cached(_track_id)
				if not _analysis.is_empty():
					$BeatmapEditor.visible = not _analysis.beats.is_empty()
					refresh_analysis_language()
					status.text = tr(&"RHYTHM_LIBRARY_CACHED") % _pending_path.get_file()
	else:
		status.text = result.status
	toggle.disabled = player.stream == null
	analyze_button.disabled = player.stream == null


func _analyze_track() -> void:
	if _worker != null or player.stream == null:
		return
	stop_preview()
	_worker = Thread.new()
	if _worker.start(BeatAnalysis.analyze.bind(player.stream, AudioServer.get_mix_rate())) != OK:
		_worker = null
		status.text = "RHYTHM_AUDIO_UNREADABLE"
		return
	_analyzing = true
	status.text = "RHYTHM_ANALYZING"
	pick.disabled = true
	toggle.disabled = true
	analyze_button.disabled = true
	_canceled = false
	cancel.show()
	set_process(true)


func _launch_chart() -> void:
	if _worker != null or player.stream == null or _analysis.is_empty():
		return
	var tempo: SpinBox = $BeatmapEditor/BPM
	var offset: SpinBox = $BeatmapEditor/Offset
	tempo.apply()
	offset.apply()
	var original: Array[int] = []
	for seconds: float in _analysis.beats:
		original.append(roundi(seconds * 1_000_000.0))
	var map := Beatmap.parse({
		"version": Beatmap.VERSION,
		"duration_usec": roundi(_analysis.duration_seconds * 1_000_000.0),
		"original": original,
		"bpm": tempo.value,
		"offset_usec": roundi(offset.value * 1000.0),
		"difficulty": Beatmap.DIFFICULTIES[$BeatmapEditor/Difficulty.selected],
	})
	if map == null or map.events().is_empty():
		status.text = "RHYTHM_CHART_EMPTY"
		return
	stop_preview()
	chart_requested.emit(player.stream, map, _track_id)


func refresh_analysis_language() -> void:
	if _analysis.is_empty():
		return
	analysis_result.show()
	if _analysis.bpm <= 0.0:
		analysis_result.text = tr(&"RHYTHM_ANALYSIS_NO_TEMPO")
		return
	analysis_result.text = tr(&"RHYTHM_ANALYSIS_SUMMARY") % [_analysis.bpm, 100.0 * _analysis.confidence, _analysis.offset_seconds, _analysis.beats.size()]
	for segment: Dictionary in _analysis.segments.slice(1, 10):
		analysis_result.text += "\n" + tr(&"RHYTHM_ANALYSIS_CHANGE") % [segment.time_seconds, segment.bpm]


func _exit_tree() -> void:
	if _worker != null:
		_worker.wait_to_finish()


func stop_preview() -> void:
	player.stop()
	toggle.text = "RHYTHM_AUDIO_PREVIEW"


func _toggle() -> void:
	if player.playing:
		stop_preview()
	elif player.stream != null:
		preview_started.emit()
		player.play()
		toggle.text = "RHYTHM_AUDIO_STOP"
