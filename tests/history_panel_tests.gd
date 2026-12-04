extends RefCounted

const History = preload("res://storage/session_history.gd")
const Records = preload("res://analytics/session_records.gd")
const Trends = preload("res://analytics/session_trends.gd")
const APP: PackedScene = preload("res://app/main.tscn")


static func verify_history(tree: SceneTree, root: String) -> bool:
	var directory := root.path_join("history-panel-test")
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	tree.root.add_child(menu)
	menu._open_route(&"performance")
	var panel := menu.get_node("%HistoryPanel")
	var passed: bool = panel.visible and panel.empty.visible and panel.empty.text == "HISTORY_EMPTY"
	passed = passed and not panel.chart.visible and panel.chart_status.text == panel.tr(&"HISTORY_CHART_EMPTY")
	var store := History.new(directory.path_join("session_history"))
	var fixtures: Array[Dictionary] = [
		_record(1, "gridshot", "normal", 30, 30, {"shots": 1, "hits": 1, "score": 100, "accuracy_percent": 100.0, "average_reaction_usec": 120_000, "reaction_stddev_usec": 25_000, "average_microadjust_degrees": 2.0, "average_angular_error_degrees": 4.0}),
		_record(2, "gridshot", "normal", 30, 30, {"shots": 1, "score": 100}),
		_record(3, "gridshot", "normal", 30, 30, {"shots": 1, "score": 50}),
		_record(4, "gridshot", "normal", 60, 60, {"shots": 1, "score": 40}),
		_record(5, "gridshot", "hard", 30, 30, {"shots": 1, "score": 20}),
		_record(6, "gridshot", "normal", 30, 25, {"shots": 5, "score": 500}),
		_record(7, "microshot", "easy", 30, 30, {"shots": 0, "score": 0}),
		_record(8, "tracking", "hard", 30, 30, {"on_target_usec": 15_000_000}),
		_record(9, "tracking", "hard", 30, 30, {"on_target_usec": 2_000_000}),
	]
	for record: Dictionary in fixtures:
		var error := store.save(record)
		passed = passed and error == OK
	var sessions := store.load_sessions()
	var bests := Records.personal_best_ids(sessions)
	var expected: Array[String] = []
	for index: int in [1, 2, 4, 5, 8]:
		expected.append(fixtures[index - 1].id)
	passed = passed and bests.size() == expected.size()
	for id: String in expected:
		passed = passed and bests.has(id)
	var filtered := Records.filter_sessions(sessions, "gridshot", "normal")
	var indices: Array[int] = [6, 4, 3, 2, 1]
	passed = passed and filtered.size() == indices.size()
	for index: int in mini(filtered.size(), indices.size()):
		passed = passed and filtered[index].id == fixtures[indices[index] - 1].id
	menu._open_route(&"performance")
	passed = passed and panel.rows.get_child_count() == fixtures.size()
	panel.metric_picker.select(Trends.Metric.REACTION)
	panel.metric_picker.item_selected.emit(Trends.Metric.REACTION)
	passed = passed and panel.chart.visible and panel.chart.points[0] == 120.0 and panel.chart.points[1] == null
	passed = passed and panel.chart_status.text == panel.tr(&"HISTORY_CHART_SCALE") % [120.0, 120.0]
	panel.bests_only.button_pressed = true
	passed = passed and panel.rows.get_child_count() == expected.size()
	panel.exercise.select(3)
	panel.exercise.item_selected.emit(3)
	passed = passed and panel.empty.visible and panel.empty.text == "HISTORY_NO_MATCHES"
	menu._open_route(&"classic_aim")
	var catalog = menu.classic_setup
	passed = passed and catalog._records[1].text == catalog.tr(&"CLASSIC_RECORD_SCORE") % 100
	catalog.duration.value = 60
	passed = passed and catalog._records[1].text == catalog.tr(&"CLASSIC_RECORD_SCORE") % 40
	catalog._filter.select(2)
	catalog._filter.item_selected.emit(2)
	passed = passed and not catalog._cards[1].visible and catalog._cards[3].visible
	menu.queue_free()
	await tree.process_frame
	return passed


static func _record(index: int, exercise: String, difficulty: String, duration: int, elapsed: int, metrics: Dictionary) -> Dictionary:
	return {
		"id": "%032x" % index,
		"game": "valorant",
		"exercise": exercise,
		"difficulty": difficulty,
		"seed": index,
		"duration_seconds": duration,
		"elapsed_usec": elapsed * 1_000_000,
		"finished_at_unix": 1_788_000_000 + index,
		"metrics": metrics,
	}


static func verify_series() -> bool:
	var recent_first: Array[Dictionary] = [
		{"elapsed_usec": 30_000_000, "metrics": {"shots": 4, "hits": 0, "accuracy_percent": 0.0}},
		{"elapsed_usec": 30_000_000, "metrics": {"shots": 0, "hits": 0, "accuracy_percent": 0.0}},
		{"elapsed_usec": 30_000_000, "metrics": {
			"shots": 4, "hits": 2, "accuracy_percent": 50.0,
			"average_reaction_usec": 120_000, "reaction_stddev_usec": 25_000,
			"average_microadjust_degrees": 2.0, "average_angular_error_degrees": 4.0,
		}},
	]
	return (
		Trends.series([], Trends.Metric.ACCURACY).is_empty()
		and Trends.series(recent_first, Trends.Metric.ACCURACY) == [50.0, null, 0.0]
		and Trends.series(recent_first, Trends.Metric.REACTION) == [120.0, null, null]
		and Trends.series(recent_first, Trends.Metric.SPEED) == [4.0, null, 0.0]
		and Trends.series(recent_first, Trends.Metric.CONSISTENCY) == [25.0, null, null]
		and Trends.series(recent_first, Trends.Metric.MICROADJUST) == [2.0, null, null]
		and Trends.series(recent_first, Trends.Metric.ANGULAR_ERROR) == [4.0, null, null]
	)
