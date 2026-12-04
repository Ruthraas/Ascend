extends RefCounted

const Rule = preload("res://training/combat/trigger_rule.gd")


static func verify_cadence() -> bool:
	var burst := Rule.new()
	var points := 0
	for time: int in [0, 65_000, 130_000, 195_000, 515_000, 725_001]:
		if burst.accepts(Rule.BURST, time, true):
			points += 100
	var tap := Rule.new()
	var spray := Rule.new()
	var shots := 0
	for index: int in 9:
		if spray.accepts(Rule.SPRAY, index * 100_000, true):
			shots += 1
	return points == 400 and shots == 8 and spray.accepts(Rule.SPRAY, 1_200_000, true) and tap.accepts(Rule.ONE_TAP, 0, true) and not tap.accepts(Rule.ONE_TAP, 279_999, true) and tap.accepts(Rule.ONE_TAP, 559_999, true) and not tap.accepts(Rule.DISCIPLINE, 0, false) and tap.accepts(Rule.DISCIPLINE, 0, true)
