class_name RhythmBeatmap
extends RefCounted

const VERSION := 1
const MAX_DURATION := 180_000_000
const DIFFICULTIES := ["easy", "normal", "hard"]

var duration_usec: int
var original: Array[int] = []
var bpm: float
var offset_usec: int
var difficulty: String


static func parse(data: Variant) -> RhythmBeatmap:
	if not data is Dictionary or data.get("version") != VERSION:
		return null
	var duration: Variant = data.get("duration_usec")
	var source: Variant = data.get("original")
	var tempo: Variant = data.get("bpm")
	var offset: Variant = data.get("offset_usec")
	var level: Variant = data.get("difficulty")
	if not _integer(duration, 1, MAX_DURATION) or not source is Array or source.is_empty() or source.size() > 1100:
		return null
	if not (tempo is int or tempo is float) or not is_finite(tempo) or (tempo != 0 and (tempo < 30 or tempo > 300)):
		return null
	if not _integer(offset, -5_000_000, 5_000_000) or level not in DIFFICULTIES:
		return null
	var map := RhythmBeatmap.new()
	var previous := -1
	for at: Variant in source:
		if not _integer(at, previous + 1, int(duration) - 1):
			return null
		previous = int(at)
		map.original.append(previous)
	map.duration_usec = int(duration)
	map.bpm = float(tempo)
	map.offset_usec = int(offset)
	map.difficulty = level
	return map


func document() -> Dictionary:
	return {"version": VERSION, "duration_usec": duration_usec, "original": original.duplicate(), "bpm": bpm, "offset_usec": offset_usec, "difficulty": difficulty}


func events() -> PackedInt64Array:
	var times := PackedInt64Array()
	var stride := 2 if difficulty == "easy" else 1
	if is_zero_approx(bpm):
		for index: int in range(0, original.size(), stride):
			_append(times, original[index] + offset_usec)
	else:
		var origin := original[0] + offset_usec
		var step := 60_000_000.0 * stride / bpm
		var index := 0
		while origin + roundi(index * step) < duration_usec:
			_append(times, origin + roundi(index * step))
			index += 1
	return times


func _append(times: PackedInt64Array, at: int) -> void:
	if at >= 0 and at < duration_usec:
		times.append(at)


static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and value == floorf(value)
