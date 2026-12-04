extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

const Grid = preload("res://audio/metronome_grid.gd")
const Wave = preload("res://audio/metronome_wave.gd")
const Clock = preload("res://training/aim/session/session_clock.gd")
const DURATION_USEC: int = 3_600_000_000

signal beat_pulsed(index: int, scheduled_usec: int)
signal practice_requested(bpm_value: int)

var _clock := Clock.new()
var _grid: Grid
var _last_beat: int = -1

@onready var bpm: SpinBox = $BPM
@onready var toggle: Button = $Toggle
@onready var position_label: Label = $Position
@onready var player: AudioStreamPlayer = $Player


func _ready() -> void:
	%LocalAudio.preview_started.connect(stop)
	bpm.min_value = Grid.MIN_BPM
	bpm.max_value = Grid.MAX_BPM
	bpm.value = 120
	player.stream = Wave.click()
	toggle.pressed.connect(_toggle)
	%Practice.pressed.connect(_start_practice)
	Form.action(toggle)
	Form.action(%Practice, true)
	var row := Form.pair(self, 620.0)
	var metronome := Form.card(row, "RHYTHM_METRONOME_BPM")
	get_node("BPMLabel").hide()
	Form.move(self, metronome, ["BPM", "Toggle", "Position", "Practice"])
	Form.move(self, Form.card(row, "RHYTHM_LIBRARY_TITLE"), ["LocalAudio"])
	visibility_changed.connect(_stop_when_hidden)
	stop()


func _start_practice() -> void:
	bpm.apply()
	var value := int(bpm.value)
	if Grid.supports(value):
		stop()
		practice_requested.emit(value)


func stop() -> void:
	set_process(false)
	_clock.finish()
	player.stop()
	bpm.editable = true
	toggle.text = "RHYTHM_METRONOME_START"
	position_label.text = "RHYTHM_METRONOME_IDLE"


func _toggle() -> void:
	%LocalAudio.stop_preview()
	if is_processing():
		stop()
		return
	bpm.apply()
	var value := int(bpm.value)
	if not Grid.supports(value):
		return
	_grid = Grid.new(value)
	_last_beat = -1
	_clock.start(DURATION_USEC)
	bpm.editable = false
	toggle.text = "RHYTHM_METRONOME_STOP"
	set_process(true)
	_emit_current_beat(0)


func _process(_delta: float) -> void:
	_clock.update()
	if _clock.state == Clock.State.RUNNING:
		_emit_current_beat(_clock.elapsed_usec())
	else:
		stop()


func _emit_current_beat(elapsed_usec: int) -> void:
	var index := _grid.beat_at(elapsed_usec)
	if index <= _last_beat:
		return
	# After a stalled frame, play only the latest beat.
	_last_beat = index
	player.play()
	refresh_language()
	beat_pulsed.emit(index, _grid.beat_usec(index))


func refresh_language() -> void:
	%LocalAudio.refresh_analysis_language()
	if is_processing():
		position_label.text = tr(&"RHYTHM_METRONOME_BEAT") % (_last_beat + 1)


func _stop_when_hidden() -> void:
	if not is_visible_in_tree():
		stop()
