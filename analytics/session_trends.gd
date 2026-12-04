extends RefCounted

enum Metric { ACCURACY, REACTION, SPEED, CONSISTENCY, MICROADJUST, ANGULAR_ERROR }
const SESSION_LIMIT: int = 30
const KEYS := {
	Metric.REACTION: "average_reaction_usec",
	Metric.CONSISTENCY: "reaction_stddev_usec",
	Metric.MICROADJUST: "average_microadjust_degrees",
	Metric.ANGULAR_ERROR: "average_angular_error_degrees",
}


static func series(recent_first: Array[Dictionary], metric: Metric) -> Array[Variant]:
	var points: Array[Variant] = []
	for index: int in range(mini(recent_first.size(), SESSION_LIMIT) - 1, -1, -1):
		points.append(_value(recent_first[index], metric))
	return points


static func _value(session: Dictionary, metric: Metric) -> Variant:
	var values: Dictionary = session.metrics
	var shots := _number(values.get("shots"))
	if metric == Metric.ACCURACY:
		var accuracy := _number(values.get("accuracy_percent"))
		return accuracy if shots > 0 and accuracy >= 0.0 and accuracy <= 100.0 else null
	if metric == Metric.SPEED:
		var hits := _number(values.get("hits"))
		var elapsed := _number(session.get("elapsed_usec"))
		return hits * 60_000_000.0 / elapsed if shots > 0 and hits >= 0 and hits <= shots and elapsed > 0 else null

	var value := _number(values.get(KEYS[metric]))
	if value < 0:
		return null
	return value / 1000.0 if metric in [Metric.REACTION, Metric.CONSISTENCY] else value


static func _number(value: Variant) -> float:
	if (value is int or value is float) and is_finite(value) and value >= 0.0:
		return float(value)
	return -1.0
