extends RefCounted

const Comparison = preload("res://labs/sensitivity_comparison.gd")
const DEADBAND_DEGREES: float = 0.1
const MIN_ENDPOINTS: int = 3
const ACCURACY_MARGIN: float = 5.0
const ANGULAR_MARGIN: float = 0.25
const MIN_VOTES: int = 5


static func signed_error(start: Vector3, aim: Vector3, target: Vector3) -> Variant:
	var center := target.normalized()
	var start_ray := start.normalized()
	var shot_ray := aim.normalized()
	var tangent := start_ray.cross(center).cross(center)
	var forward := shot_ray.dot(center)
	if start_ray.dot(center) <= 0.0 or forward <= 0.0 or tangent.length_squared() <= 0.000003046:
		return null
	return rad_to_deg(atan2(shot_ray.dot(tangent.normalized()), forward))


static func endpoint_summary(events: Array[Dictionary]) -> Dictionary:
	var count := 0
	var over := 0
	var under := 0
	var mean := 0.0
	var deviations := 0.0
	for event: Dictionary in events:
		var value: Variant = event.get("signed_error_degrees")
		if not _number(value):
			continue
		count += 1
		if value > DEADBAND_DEGREES:
			over += 1
		elif value < -DEADBAND_DEGREES:
			under += 1
		var delta := float(value) - mean
		mean += delta / count
		deviations += delta * (float(value) - mean)
	return {
		"count": count, "overshoot": over, "undershoot": under,
		"mean_degrees": mean if count > 0 else null,
		"stddev_degrees": sqrt(maxf(0.0, deviations / count)) if count > 1 else null,
	}


static func analyze(records: Array[Dictionary]) -> Dictionary:
	var samples := {}
	var candidates := {}
	var comparison_id := ""
	var dpi := 0
	var result := {"status": "insufficient", "rows": [], "pairs": 0, "low_votes": 0, "high_votes": 0}
	for record: Dictionary in records:
		var id: Variant = record.get("comparison_id")
		if not id is String or id.is_empty():
			continue
		if comparison_id.is_empty():
			comparison_id = id
		if id != comparison_id:
			continue
		var sample := _sample(record)
		if sample.is_empty():
			continue
		var key := "%s/%d/%d" % [sample.task, sample.repetition, sample.candidate]
		if samples.has(key):
			return result
		if dpi != 0 and dpi != sample.dpi:
			return result
		dpi = sample.dpi
		if candidates.has(sample.candidate) and candidates[sample.candidate] != sample.sensitivity:
			return result
		candidates[sample.candidate] = sample.sensitivity
		samples[key] = sample

	var rows: Array[Dictionary] = []
	for candidate: int in range(2):
		if candidates.has(candidate):
			rows.append(_candidate_summary(samples.values(), candidate, candidates[candidate]))
	result.rows = rows
	result["dpi"] = dpi
	if samples.size() != Comparison.TOTAL or candidates.size() != 2 or candidates[0] >= candidates[1]:
		return result

	var all_close := true
	for task: String in Comparison.TASKS:
		for repetition: int in [1, 2]:
			var low: Dictionary = samples["%s/%d/0" % [task, repetition]]
			var high: Dictionary = samples["%s/%d/1" % [task, repetition]]
			result.pairs += 1
			var low_wins := _wins(low, high)
			var high_wins := _wins(high, low)
			if low_wins and not high_wins:
				result.low_votes += 1
			elif high_wins and not low_wins:
				result.high_votes += 1
			all_close = all_close and absf(low.accuracy - high.accuracy) < ACCURACY_MARGIN and absf(low.spread - high.spread) < ANGULAR_MARGIN and absf(absf(low.bias) - absf(high.bias)) < ANGULAR_MARGIN

	result.status = "inconclusive"
	if all_close:
		result.status = "tie"
	elif (result.low_votes >= MIN_VOTES and result.high_votes == 0) or (result.high_votes >= MIN_VOTES and result.low_votes == 0):
		var middle: float = candidates[0] + (candidates[1] - candidates[0]) / 2.0
		var lower_wins: bool = result.low_votes > result.high_votes
		result.status = "range"
		result["min"] = candidates[0] if lower_wins else middle
		result["max"] = middle if lower_wins else candidates[1]
	return result


static func _wins(a: Dictionary, b: Dictionary) -> bool:
	var precision: float = a.accuracy - b.accuracy
	var stability: float = b.spread - a.spread
	var bias: float = absf(b.bias) - absf(a.bias)
	return precision >= -ACCURACY_MARGIN and stability >= -ANGULAR_MARGIN and bias >= -ANGULAR_MARGIN and (
		precision >= ACCURACY_MARGIN or stability >= ANGULAR_MARGIN or bias >= ANGULAR_MARGIN
	)


static func _candidate_summary(samples: Array, candidate: int, sensitivity: float) -> Dictionary:
	var row := {"sensitivity": sensitivity, "shots": 0, "hits": 0, "endpoints": 0, "overshoot": 0, "undershoot": 0, "spread": 0.0, "samples": 0}
	for sample: Dictionary in samples:
		if sample.candidate != candidate:
			continue
		for key: String in ["hits", "shots", "endpoints", "overshoot", "undershoot", "spread"]:
			row[key] += sample[key]
		row.samples += 1
	row["accuracy"] = 100.0 * row.hits / row.shots
	row.spread /= row.samples
	return row


static func _sample(record: Dictionary) -> Dictionary:
	var metrics: Dictionary = record.metrics
	var endpoints: Variant = metrics.get("signed_endpoints")
	if not endpoints is Dictionary:
		return {}
	var candidate := _count(record.get("candidate"))
	var repetition := _count(record.get("repetition"))
	var dpi := _count(record.get("dpi"))
	var sensitivity: Variant = record.get("sensitivity")
	var shots := _count(metrics.get("shots"))
	var hits := _count(metrics.get("hits"))
	var count := _count(endpoints.get("count"))
	var over := _count(endpoints.get("overshoot"))
	var under := _count(endpoints.get("undershoot"))
	var bias: Variant = endpoints.get("mean_degrees")
	var spread: Variant = endpoints.get("stddev_degrees")
	if not Comparison.TASKS.has(record.get("task")) or candidate not in [0, 1] or repetition not in [1, 2] or dpi <= 0 or not _number(sensitivity) or sensitivity <= 0:
		return {}
	if record.elapsed_usec != Comparison.SECONDS * 1_000_000 or count < MIN_ENDPOINTS or count > shots or hits < 0 or hits > shots or over < 0 or under < 0 or over + under > count:
		return {}
	if not _number(bias) or absf(bias) > 90.0 or not _number(spread) or spread < 0.0 or spread > 90.0:
		return {}
	return {
		"candidate": candidate, "repetition": repetition, "task": record.task, "sensitivity": float(sensitivity), "dpi": dpi,
		"accuracy": 100.0 * hits / shots, "spread": float(spread), "bias": float(bias),
		"shots": shots, "hits": hits, "endpoints": count, "overshoot": over, "undershoot": under,
	}


static func _count(value: Variant) -> int:
	return int(value) if _number(value) and value >= 0 and value <= 9_007_199_254_740_991 and value == floorf(value) else -1


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)
