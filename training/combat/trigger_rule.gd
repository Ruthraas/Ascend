extends RefCounted

const ONE_TAP := 8
const BURST := 9
const SPRAY := 10
const DISCIPLINE := 11

var _last := -1
var _count := 0


func accepts(mode: int, time: int, aimed: bool) -> bool:
	if mode == DISCIPLINE:
		return aimed
	var gap := time - _last
	var first := _last < 0
	_last = time
	if mode == ONE_TAP:
		return first or gap >= 280_000
	var burst := mode == BURST
	var reset := 320_000 if burst else 400_000
	if first or gap >= reset:
		_count = 1
		return true
	_count += 1
	return _count <= (3 if burst else 8) and gap >= 65_000 and gap <= (210_000 if burst else 160_000)
