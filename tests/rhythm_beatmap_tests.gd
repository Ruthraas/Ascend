extends RefCounted

const Chart = preload("res://audio/rhythm_beatmap.gd")


static func verify_chart() -> bool:
	var document := {"version": 1, "duration_usec": 3_000_000, "original": [250_000, 750_000, 1_350_000], "difficulty": "normal", "bpm": 0, "offset_usec": -100_000}
	var map := Chart.parse(JSON.parse_string(JSON.stringify(document)))
	if map == null or map.events() != PackedInt64Array([150_000, 650_000, 1_250_000]):
		return false
	map.difficulty = "easy"
	if map.events() != PackedInt64Array([150_000, 1_250_000]):
		return false
	map.bpm = 120
	map.difficulty = "hard"
	map.offset_usec = 100_000
	var rebuilt := Chart.parse(JSON.parse_string(JSON.stringify(map.document())))
	return rebuilt != null and rebuilt.original == map.original and rebuilt.events() == PackedInt64Array([350_000, 850_000, 1_350_000, 1_850_000, 2_350_000, 2_850_000])
