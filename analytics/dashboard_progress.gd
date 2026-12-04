extends RefCounted

const Records = preload("res://analytics/session_records.gd")
const ROUTINE: Array[String] = ["gridshot", "microshot", "tracking"]


static func summarize(sessions: Array[Dictionary], local_day: String, offset_minutes: int) -> Dictionary:
	var today: Dictionary = {}
	var completed := 0
	var recent: Array[Dictionary] = []
	var shot_sessions := 0
	var shots := 0
	var hits := 0
	var tracking_sessions := 0
	var tracking_total := 0
	var tracking_on_target := 0
	for record: Dictionary in sessions:
		if record.game != "valorant" or record.exercise not in ["basic", "gridshot", "microshot", "tracking"]:
			continue
		if recent.size() < 3:
			recent.append(record)
		if record.duration_seconds <= 0 or record.elapsed_usec < record.duration_seconds * 1_000_000:
			continue
		completed += 1
		var day: String = record.get("finished_on_local", "") if record.get("finished_on_local") is String else ""
		if day.is_empty():
			var local_time := int(record.finished_at_unix) + offset_minutes * 60
			day = Time.get_date_string_from_unix_time(local_time)
		if day == local_day and record.exercise in ROUTINE:
			today[record.exercise] = true
		if record.exercise == "tracking":
			var on_target := Records.metric(record, "on_target_usec")
			if tracking_sessions < 5 and on_target >= 0 and on_target <= record.elapsed_usec:
				tracking_sessions += 1
				tracking_on_target += on_target
				tracking_total += int(record.elapsed_usec)
		elif shot_sessions < 5:
			var attempts := Records.metric(record, "shots")
			var successful := Records.metric(record, "hits")
			if attempts > 0 and successful >= 0 and successful <= attempts:
				shot_sessions += 1
				shots += attempts
				hits += successful

	var next := ""
	for exercise: String in ROUTINE:
		if not today.has(exercise):
			next = exercise
			break
	var recommendation := {"exercise": next, "reason": "routine", "percent": 0.0, "count": 0}
	var accuracy := 100.0 * hits / shots if shot_sessions >= 3 and shots >= 30 else -1.0
	var tracking := 100.0 * tracking_on_target / tracking_total if tracking_sessions >= 3 else -1.0
	if accuracy >= 0.0 and accuracy < 70.0:
		recommendation = {"exercise": "microshot", "reason": "accuracy", "percent": accuracy, "count": shot_sessions}
	elif tracking >= 0.0 and tracking < 60.0:
		recommendation = {"exercise": "tracking", "reason": "tracking", "percent": tracking, "count": tracking_sessions}
	elif accuracy < 0.0 and tracking < 0.0:
		recommendation.reason = "insufficient"
	return {"today": today, "completed": completed, "recent": recent, "recommendation": recommendation}
