extends RefCounted

const Duel = preload("res://training/combat/bot_duel.gd")


static func verify_duel() -> bool:
	for level: int in 3:
		var delay: int = Duel.DELAYS[level]
		var bout := Duel.new()
		bout.update(0, true, level)
		bout.update(delay - 1, true, level)
		if bout.health != 3:
			return false
		bout.update(delay, false, level)
		bout.update(delay + 1, true, level)
		for index: int in [2, 3, 4]:
			bout.update(delay * index + 1, true, level)
		if bout.health != 0:
			return false
		bout.hit()
		if bout.won:
			return false
		bout = Duel.new()
		bout.hit()
		bout.update(delay * 10, true, level)
		if not bout.won or bout.health != 3:
			return false
	return true
