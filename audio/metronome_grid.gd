extends RefCounted

const MIN_BPM: int = 30
const MAX_BPM: int = 300
const USEC_PER_MINUTE: int = 60_000_000

var bpm: int


static func supports(value: int) -> bool:
	return value >= MIN_BPM and value <= MAX_BPM


func _init(value: int) -> void:
	assert(supports(value))
	bpm = value


func beat_usec(index: int) -> int:
	# Round up to the first integral microsecond at or after the beat.
	@warning_ignore("integer_division")
	return (index * USEC_PER_MINUTE + bpm - 1) / bpm


func beat_at(elapsed_usec: int) -> int:
	if elapsed_usec < 0:
		return -1
	@warning_ignore("integer_division")
	return elapsed_usec * bpm / USEC_PER_MINUTE
