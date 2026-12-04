extends "res://training/aim/arena/arena_preview.gd"

const Beatmap = preload("res://audio/rhythm_beatmap.gd")
const Grid = preload("res://audio/metronome_grid.gd")
const Wave = preload("res://audio/metronome_wave.gd")
const PlaybackClock = preload("res://audio/rhythm_playback_clock.gd")
const PRACTICE_SECONDS: int = 30

var imported_stream: AudioStream
var beatmap: Beatmap
var _events := PackedInt64Array()
var _duration_usec: int = PRACTICE_SECONDS * USEC_PER_SECOND
var bpm: int = 120
var playback_time_source: Callable
var _playback: PlaybackClock
var _device_latency: float
var _last_beat: int = -2

@onready var _audio: AudioStreamPlayer = $RhythmAudio
@onready var _transport: VBoxContainer = $Controls/SessionPanel/SessionLayout/RhythmTransport
@onready var _seek: SpinBox = _transport.get_node("Seek")
@onready var _seek_button: Button = _transport.get_node("ApplySeek")
@onready var _offset: SpinBox = _transport.get_node("Offset")
@onready var _latency: Label = _transport.get_node("Latency")
@onready var beat_readout: Label = $Controls/SessionPanel/SessionLayout/RhythmBeat


func _ready() -> void:
	var grid := Grid.new(bpm)
	if beatmap != null and imported_stream != null:
		_duration_usec = beatmap.duration_usec
		_events = beatmap.events()
		_audio.stream = imported_stream
	else:
		_audio.stream = Wave.timeline(grid, PRACTICE_SECONDS)
	_playback = PlaybackClock.new(grid, _duration_usec)
	_device_latency = AudioServer.get_output_latency()
	_latency.text = tr(&"RHYTHM_OUTPUT_LATENCY") % (_device_latency * 1000.0)
	_seek.max_value = maxf(0.0, _duration_usec / float(USEC_PER_SECOND) - 0.1)
	_seek_button.pressed.connect(_seek_from_controls)
	_offset.value_changed.connect(_set_offset)
	# The shared session state remains active through seek. Audio determines its end.
	duration_seconds = 3600
	super._ready()


func start_session() -> void:
	_audio.stop()
	_playback.seek(0)
	_seek.value = 0.0
	_last_beat = -2
	super.start_session()
	pause_session()
	_reset_beat()


func restart_session() -> void:
	start_session()


func pause_session() -> void:
	if session.state != SessionClock.State.RUNNING:
		return
	if _audio.playing:
		_observe_audio()
	_audio.stop()
	_seek.value = _playback.position_usec / float(USEC_PER_SECOND)
	super.pause_session()


func resume_session() -> void:
	if session.state != SessionClock.State.PAUSED:
		return
	_playback.seek(_playback.position_usec)
	super.resume_session()
	_audio.play(_playback.position_usec / float(USEC_PER_SECOND))


func _toggle_pause() -> void:
	super._toggle_pause()
	if session.state == SessionClock.State.RUNNING:
		camera.capture_mouse()


func _on_session_finished() -> void:
	_audio.stop()
	super._on_session_finished()


func _refresh_controls() -> void:
	super._refresh_controls()
	_transport.visible = session.state == SessionClock.State.PAUSED
	menu_button.visible = session.state != SessionClock.State.RUNNING
	finish_button.hide()
	metrics_readout.hide()


func _update_clock_label() -> void:
	var seconds := ceili((_duration_usec - _playback.position_usec) / float(USEC_PER_SECOND))
	if seconds != _shown_seconds:
		_shown_seconds = seconds
		clock_label.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _physics_process(_delta: float) -> void:
	if session.state != SessionClock.State.RUNNING:
		return
	if not _audio.playing:
		_playback.seek(_duration_usec)
		session.finish()
		return
	_observe_audio()
	_update_clock_label()
	if _playback.position_usec >= _duration_usec:
		session.finish()
		return
	var beat := _current_beat()
	if beat == _last_beat or (beat < 0 and not _playback.has_audible_position()):
		return
	_last_beat = beat
	_clear_targets()
	if beat < 0:
		beat_readout.text = "RHYTHM_WAITING_BEAT"
		return
	beat_readout.text = tr(&"RHYTHM_METRONOME_BEAT") % (beat + 1)
	var marker_index := beat % target_positions.get_child_count()
	var lifetime := float(PRACTICE_SECONDS)
	if beatmap != null and beatmap.difficulty == "easy":
		marker_index = 0
	elif beatmap != null and beatmap.difficulty == "hard":
		marker_index = 1 + beat % 2
		lifetime = 0.24
	var marker := target_positions.get_child(marker_index) as Marker3D
	_active_target = target_pool.spawn(target_pool.to_local(marker.global_position), lifetime)
	_target_appeared_usec = session.elapsed_usec()


func _current_beat() -> int:
	if beatmap == null:
		return _playback.current_beat()
	if not _playback.has_audible_position():
		return -1
	return _events.bsearch(_playback.position_usec - _playback.offset_usec, false) - 1


func _observe_audio() -> void:
	var seconds: float = playback_time_source.call() if playback_time_source.is_valid() else _audio.get_playback_position()
	var since_mix := 0.0 if playback_time_source.is_valid() else AudioServer.get_time_since_last_mix()
	var latency := 0.0 if playback_time_source.is_valid() else _device_latency
	_playback.observe(seconds, since_mix, latency)


func _seek_from_controls() -> void:
	_seek.apply()
	_playback.seek(roundi(_seek.value * USEC_PER_SECOND))
	_reset_beat()


func _set_offset(value: float) -> void:
	_playback.offset_usec = roundi(value * 1000.0)
	_reset_beat()


func _reset_beat() -> void:
	_last_beat = -2
	_clear_targets()
	beat_readout.text = "RHYTHM_WAITING_BEAT"
	_update_clock_label()


func _return_to_menu() -> void:
	var menu := (load("res://app/main.tscn") as PackedScene).instantiate()
	menu.initial_route = &"rhythm_aim"
	menu.get_node("%SettingsPanel").settings_directory = settings_directory
	if get_tree().change_scene_to_node(menu) != OK:
		menu.free()
		push_error("Could not return to Rhythm Aim.")
