extends RefCounted

const HISTORY_DIRECTORY := "rhythm_history"

var score: int = 0
var combo: int = 0
var best_combo: int = 0
var beat: int = -1
var _hit := false


func begin_beat(index: int) -> void:
	if beat >= 0 and (not _hit or index != beat + 1):
		combo = 0
	beat = index
	_hit = false


func shot(index: int, hit: bool, offset_usec: int) -> void:
	if not hit or index != beat or index < 0 or absi(offset_usec) > 250_000:
		combo = 0
		return
	if _hit:
		return
	_hit = true
	combo += 1
	best_combo = maxi(best_combo, combo)
	var offset := absi(offset_usec)
	score += 200 if offset <= 50_000 else (150 if offset <= 150_000 else 100)


static func personal_best(records: Array[Dictionary], chart_id: String, difficulty: String, score_value: int) -> bool:
	if chart_id.is_empty() or score_value <= 0:
		return false
	for record: Dictionary in records:
		var previous: Variant = record.metrics.get("score")
		if record.get("chart_id") == chart_id and record.difficulty == difficulty and (previous is int or previous is float) and previous > score_value:
			return false
	return true
