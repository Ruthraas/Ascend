extends RefCounted

const Analysis = preload("res://labs/sensitivity_analysis.gd")
const Comparison = preload("res://labs/sensitivity_comparison.gd")


static func verify_analysis() -> bool:
	var start := Vector3.FORWARD
	var center := start.rotated(Vector3.UP, deg_to_rad(10.0))
	var over := center.rotated(Vector3.UP, deg_to_rad(2.0))
	var under := center.rotated(Vector3.UP, deg_to_rad(-2.0))
	var samples: Array[Dictionary] = [
		{"signed_error_degrees": Analysis.signed_error(start, over, center)},
		{"signed_error_degrees": Analysis.signed_error(start, under, center)},
		{"signed_error_degrees": Analysis.signed_error(start, center, center)},
		{"signed_error_degrees": Analysis.signed_error(center, center, center)},
	]
	var endpoints := Analysis.endpoint_summary(samples)
	var passed: bool = endpoints.overshoot == 1 and endpoints.undershoot == 1 and endpoints.count == 3
	passed = passed and absf(endpoints.mean_degrees) < 0.0001 and is_equal_approx(endpoints.stddev_degrees, sqrt(8.0 / 3.0))
	var records := _fixtures()
	var report := Analysis.analyze(records)
	passed = passed and report.status == "range" and report.low_votes == 6 and report.pairs == 6
	passed = passed and is_equal_approx(report.min, 0.36) and is_equal_approx(report.max, 0.4)
	passed = passed and report.rows[1].overshoot == 36 and report.rows[1].undershoot == 12
	var incomplete := records.duplicate()
	incomplete.pop_back()
	passed = passed and Analysis.analyze(incomplete).status == "insufficient"
	var tie := _fixtures()
	for record: Dictionary in tie:
		record.metrics.hits = 7
		record.metrics.signed_endpoints.stddev_degrees = 0.5
		record.metrics.signed_endpoints.mean_degrees = 0.0
	passed = passed and Analysis.analyze(tie).status == "tie"
	var noisy := _fixtures()
	for record: Dictionary in noisy:
		if record.repetition == 2:
			record.metrics.hits = 9 if record.candidate == 1 else 5
			record.metrics.signed_endpoints.stddev_degrees = 0.5 if record.candidate == 1 else 1.5
			record.metrics.signed_endpoints.mean_degrees = 0.0 if record.candidate == 1 else 0.5
	var mixed := Analysis.analyze(noisy)
	passed = passed and mixed.status == "inconclusive" and mixed.low_votes == 3 and mixed.high_votes == 3
	records[0].metrics.signed_endpoints.count = 2
	return passed and Analysis.analyze(records).status == "insufficient"


static func _fixtures() -> Array[Dictionary]:
	var plan := Comparison.create(0.4, 800, 42)
	var records: Array[Dictionary] = []
	for index: int in Comparison.TOTAL:
		var record := plan.current()
		var low: bool = record.candidate == 0
		record["comparison_id"] = "fixture"
		record["dpi"] = 800
		record["elapsed_usec"] = Comparison.SECONDS * 1_000_000
		record["metrics"] = {
			"shots": 10,
			"hits": 9 if low else 5,
			"signed_endpoints": {
				"count": 10,
				"overshoot": 2 if low else 6,
				"undershoot": 2,
				"mean_degrees": 0.0 if low else 0.5,
				"stddev_degrees": 0.5 if low else 1.5,
			},
		}
		records.append(record)
		plan.advance()
	return records
