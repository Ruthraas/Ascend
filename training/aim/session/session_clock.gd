extends RefCounted

enum State { IDLE, RUNNING, PAUSED, FINISHED }

signal finished

var state: State = State.IDLE

var _clock: Callable
var _duration_usec: int = 0
var _elapsed_usec: int = 0
var _anchor_usec: int = 0


func _init(clock: Callable = Callable()) -> void:
	_clock = clock if clock.is_valid() else Time.get_ticks_usec


func start(duration_usec: int) -> bool:
	if duration_usec <= 0:
		return false
	_duration_usec = duration_usec
	_elapsed_usec = 0
	_anchor_usec = _clock.call()
	state = State.RUNNING
	return true


func pause() -> bool:
	if state != State.RUNNING:
		return false
	var elapsed := elapsed_usec()
	if elapsed == _duration_usec:
		finish()
		return false
	_elapsed_usec = elapsed
	state = State.PAUSED
	return true


func resume() -> bool:
	if state != State.PAUSED:
		return false
	_anchor_usec = _clock.call()
	state = State.RUNNING
	return true


func finish() -> bool:
	if state != State.RUNNING and state != State.PAUSED:
		return false
	_elapsed_usec = elapsed_usec()
	state = State.FINISHED
	finished.emit()
	return true


func restart() -> bool:
	return start(_duration_usec)


func update() -> void:
	if state == State.RUNNING and remaining_usec() == 0:
		finish()


func elapsed_usec() -> int:
	if state != State.RUNNING:
		return _elapsed_usec
	var now: int = _clock.call()
	var active_time := clampi(now - _anchor_usec, 0, _duration_usec - _elapsed_usec)
	return _elapsed_usec + active_time


func remaining_usec() -> int:
	return _duration_usec - elapsed_usec()
