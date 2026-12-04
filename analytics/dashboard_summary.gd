extends RefCounted


static func summarize(sessions: Array[Dictionary], today: int, offset: int) -> Dictionary:
	var days: Array[Dictionary] = []
	for index: int in 14:
		days.append({"minutes": 0.0, "shots": 0, "hits": 0, "reaction": [], "spread": []})
	for record: Dictionary in sessions:
		var date: Variant = record.get("finished_on_local")
		var day := int(record.finished_at_unix) + offset
		if date is String and date.length() == 10:
			day = Time.get_unix_time_from_datetime_string(date + "T00:00:00")
		var index := 13 - int(floorf(float(today) / 86400) - floorf(float(day) / 86400))
		if index < 0 or index >= days.size():
			continue
		var bucket := days[index]
		bucket.minutes += record.elapsed_usec / 60_000_000.0
		var metrics: Dictionary = record.metrics
		var shots: Variant = metrics.get("shots")
		var hits: Variant = metrics.get("hits")
		if _valid(shots) and _valid(hits) and hits <= shots:
			bucket.shots += int(shots)
			bucket.hits += int(hits)
		for pair: Array in [["reaction", "average_reaction_usec"], ["spread", "reaction_stddev_usec"]]:
			var value: Variant = metrics.get(pair[1])
			if _valid(value):
				bucket[pair[0]].append(value / 1000.0)
	var points: Array[Variant] = []
	var bars: Array[Variant] = []
	for day: Dictionary in days.slice(7):
		points.append(100.0 * day.hits / day.shots if day.shots > 0 else null)
		bars.append(day.minutes)
	return {"points": points, "bars": bars, "current": _period(days.slice(7)), "previous": _period(days.slice(0, 7))}


static func _period(days: Array[Dictionary]) -> Array[Variant]:
	var shots := 0
	var hits := 0
	var reaction: Array = []
	var spread: Array = []
	for day: Dictionary in days:
		shots += day.shots
		hits += day.hits
		reaction.append_array(day.reaction)
		spread.append_array(day.spread)
	return [100.0 * hits / shots if shots > 0 else null, _mean(reaction), _mean(spread)]


static func _mean(values: Array) -> Variant:
	return values.reduce(func(total: float, value: float) -> float: return total + value, 0.0) / values.size() if not values.is_empty() else null


static func _valid(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0
