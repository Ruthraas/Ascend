extends RefCounted

const Score = preload("res://audio/rhythm_score.gd")


static func verify_score() -> bool:
	var score := Score.new()
	score.begin_beat(0)
	score.shot(0, true, 50_000)
	score.shot(0, true, 0)
	score.begin_beat(1)
	score.shot(1, true, -150_000)
	score.begin_beat(2)
	score.shot(2, true, 250_000)
	var passed := score.score == 450 and score.combo == 3 and score.best_combo == 3
	score.begin_beat(3)
	score.shot(3, true, 250_001)
	passed = passed and score.score == 450 and score.combo == 0
	score.begin_beat(4)
	score.shot(4, true, 0)
	score.begin_beat(6)
	passed = passed and score.score == 650 and score.combo == 0 and score.best_combo == 3
	var records: Array[Dictionary] = [
		{"chart_id": "first", "difficulty": "normal", "metrics": {"score": 650}},
		{"chart_id": "first", "difficulty": "hard", "metrics": {"score": 900}},
		{"chart_id": "second", "difficulty": "normal", "metrics": {"score": 900}},
	]
	return passed and Score.personal_best(records, "first", "normal", 650) and not Score.personal_best(records, "first", "normal", 649)
