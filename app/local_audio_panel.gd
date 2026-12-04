extends VBoxContainer

signal preview_started

const BeatAnalysis = preload("res://audio/local_beat_analysis.gd")
const Loader = preload("res://audio/local_track_loader.gd")

var _worker: Thread
var _analyzing := false
var _analysis: Dictionary = {}
var _pending_path: String

@onready var analyze_button: Button = $Analyze
@onready var analysis_result: Label = $AnalysisResult
@onready var pick: Button = $Pick
@onready var toggle: Button = $Preview
@onready var status: Label = $Status
@onready var player: AudioStreamPlayer = $Player
@onready var chooser: FileDialog = $Chooser


func _ready() -> void:
	set_process(false)
	analyze_button.pressed.connect(_analyze_track)
	pick.pressed.connect(func() -> void: chooser.popup_centered_ratio(0.75))
	chooser.file_selected.connect(open_track)
	toggle.pressed.connect(_toggle)
	player.finished.connect(stop_preview)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			stop_preview())


func open_track(path: String) -> void:
	if _worker != null:
		return
	stop_preview()
	player.stream = null
	_analysis.clear()
	analysis_result.hide()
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
	set_process(true)


func _process(_delta: float) -> void:
	if _worker.is_alive():
		return
	var result: Dictionary = _worker.wait_to_finish()
	_worker = null
	set_process(false)
	pick.disabled = false
	if _analyzing:
		_analyzing = false
		_analysis = result
		refresh_analysis_language()
		status.text = _pending_path.get_file()
		toggle.disabled = false
		analyze_button.disabled = false
		return
	if result.status.is_empty():
		_analysis.clear()
		analysis_result.hide()
		player.stream = result.stream
		status.text = _pending_path.get_file()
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
	set_process(true)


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
