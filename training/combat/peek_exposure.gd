extends RefCounted

const PEEK: int = 3
const JIGGLE: int = 4
const WIDE: int = 5

var total_usec: int = 0
var visible_since: int = -1
var _last_usec: int = -1


func observe(now: int, exposed: bool) -> void:
	if visible_since >= 0 and _last_usec >= 0:
		total_usec += maxi(0, now - _last_usec)
	if not exposed:
		visible_since = -1
	elif visible_since < 0:
		visible_since = now
	_last_usec = now


func accepts(mode: int, now: int, displacement: float, speed: float) -> bool:
	if visible_since < 0:
		return false
	match mode:
		JIGGLE:
			return displacement <= 1.65 and now - visible_since <= 350_000
		WIDE:
			return displacement >= 2.0 and speed >= 2.5
		_:
			return true
