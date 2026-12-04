extends RefCounted

const Grid = preload("res://audio/metronome_grid.gd")
const USEC_PER_SECOND: float = 1_000_000.0

var position_usec: int = 0
var offset_usec: int = 0
var _has_audible_position := false
var _duration_usec: int
var _grid: Grid


func _init(grid: Grid, duration_usec: int) -> void:
	_grid = grid
	_duration_usec = duration_usec


func seek(at_usec: int) -> void:
	position_usec = clampi(at_usec, 0, _duration_usec)
	_has_audible_position = false


func observe(raw_seconds: float, since_mix_seconds: float, output_latency_seconds: float) -> void:
	var seconds := raw_seconds + since_mix_seconds - output_latency_seconds
	var audible_usec := roundi(clampf(seconds, 0.0, _duration_usec / USEC_PER_SECOND) * USEC_PER_SECOND)
	if seconds >= position_usec / USEC_PER_SECOND:
		_has_audible_position = true
	if audible_usec > position_usec:
		position_usec = audible_usec


func current_beat() -> int:
	return _grid.beat_at(position_usec - offset_usec) if _has_audible_position else -1


func has_audible_position() -> bool:
	return _has_audible_position
