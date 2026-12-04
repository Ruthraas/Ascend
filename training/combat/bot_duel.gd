extends RefCounted

const MODE := 12
const DELAYS := [850_000, 550_000, 300_000]

var health := 3
var won := false
var _next := -1


func update(now: int, exposed: bool, difficulty: int) -> void:
	if health <= 0 or won:
		return
	if not exposed:
		_next = -1
		return
	var delay: int = DELAYS[difficulty]
	if _next < 0:
		_next = now + delay
	elif now >= _next:
		health -= 1
		_next = now + delay


func hit() -> void:
	if health > 0:
		won = true
