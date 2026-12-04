extends RefCounted


static func filter_sessions(sessions: Array[Dictionary], exercise: String, difficulty: String) -> Array[Dictionary]:
	return sessions.filter(func(record: Dictionary) -> bool:
		return (exercise.is_empty() or record.exercise == exercise) and (difficulty.is_empty() or record.difficulty == difficulty))


static func personal_best_ids(sessions: Array[Dictionary]) -> Dictionary:
	var groups := {}
	for record: Dictionary in sessions:
		var value := record_value(record)
		if value < 0:
			continue
		var group := [record.game, record.exercise, record.difficulty, int(record.duration_seconds)]
		if not groups.has(group) or value > groups[group].value:
			groups[group] = {"value": value, "ids": [record.id]}
		elif value == groups[group].value:
			groups[group].ids.append(record.id)

	var ids := {}
	for group: Dictionary in groups.values():
		for id: String in group.ids:
			ids[id] = true
	return ids


static func record_value(record: Dictionary) -> int:
	# An early stop is still shown in history, but cannot compete with a full run.
	if record.duration_seconds <= 0 or record.elapsed_usec < record.duration_seconds * 1_000_000:
		return -1
	if record.exercise == "tracking":
		var on_target := metric(record, "on_target_usec")
		return on_target if on_target > 0 and on_target <= record.elapsed_usec else -1
	return metric(record, "score") if metric(record, "shots") > 0 else -1


static func metric(record: Dictionary, key: String) -> int:
	var value: Variant = record.metrics.get(key)
	if (value is int or value is float) and value >= 0 and value <= 9_007_199_254_740_991 and value == floorf(value):
		return int(value)
	return -1
