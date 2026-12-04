extends VBoxContainer

const Grid = preload("res://audio/metronome_grid.gd")
const Clock = preload("res://training/aim/session/session_clock.gd")
const DURATION_USEC: int = 3_600_000_000
const SAMPLE_RATE: int = 24_000
const PULSE_SAMPLES: int = 1_080
const USEC_PER_SECOND: float = 1_000_000.0

signal beat_pulsed(index: int, scheduled_usec: int)

var _clock := Clock.new()
var _grid: Grid
var _last_beat: int = -1

@onready var bpm: SpinBox = $BPM
@onready var toggle: Button = $Toggle
@onready var position_label: Label = $Position
@onready var player: AudioStreamPlayer = $Player


func _ready() -> void:
	bpm.min_value = Grid.MIN_BPM
	bpm.max_value = Grid.MAX_BPM
	bpm.value = 120
	player.stream = _create_click()
	toggle.pressed.connect(_toggle)
	visibility_changed.connect(_stop_when_hidden)
	stop()


func stop() -> void:
	set_process(false)
	_clock.finish()
	player.stop()
	bpm.editable = true
	toggle.text = "RHYTHM_METRONOME_START"
	position_label.text = "RHYTHM_METRONOME_IDLE"


func _toggle() -> void:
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
	if is_processing():
		position_label.text = tr(&"RHYTHM_METRONOME_BEAT") % (_last_beat + 1)


func _stop_when_hidden() -> void:
	if not is_visible_in_tree():
		stop()


static func _create_click() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(PULSE_SAMPLES * 2)
	for index: int in PULSE_SAMPLES:
		var phase := float(index) / PULSE_SAMPLES
		var seconds := float(index) / SAMPLE_RATE
		var envelope := sin(PI * phase) * exp(-8.0 * phase)
		var sample := 0.45 * envelope * sin(TAU * 1050.0 * seconds)
		data.encode_s16(index * 2, roundi(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	return stream
