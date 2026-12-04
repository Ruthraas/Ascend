extends RefCounted

enum Mode { STRAFE, STOP, DEADZONE }
const MOVING: float = 2.5
const STOPPED: float = 0.5
const STOP_WINDOW: int = 400_000
const REVERSAL_WINDOW: int = 180_000

var last_moving: int = -1
var reversed: int = -1
var direction: int = 0


func observe(now: int, lateral: float, input_direction: int) -> void:
	if absf(lateral) >= MOVING:
		last_moving = now
	if input_direction != 0:
		if direction == -input_direction and absf(lateral) > STOPPED and signf(lateral) == direction:
			reversed = now
		direction = input_direction


func accepts(mode: Mode, now: int, lateral: float, speed: float, grounded: bool) -> bool:
	if not grounded:
		return false
	match mode:
		Mode.STRAFE:
			return absf(lateral) >= MOVING
		Mode.STOP:
			return speed <= STOPPED and last_moving >= 0 and now - last_moving <= STOP_WINDOW
		Mode.DEADZONE:
			return speed <= STOPPED and reversed >= 0 and now - reversed <= REVERSAL_WINDOW
	return false
