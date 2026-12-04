extends RefCounted

const History = preload("res://storage/session_history.gd")
const Records = preload("res://analytics/session_records.gd")
const APP: PackedScene = preload("res://app/main.tscn")


static func verify_history(tree: SceneTree, root: String) -> bool:
	var directory := root.path_join("history-panel-test")
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	tree.root.add_child(menu)
	menu._open_route(&"performance")
	var panel := menu.get_node("%HistoryPanel")
	var passed: bool = panel.visible and panel.empty.visible and panel.empty.text == "HISTORY_EMPTY"
	var store := History.new(directory.path_join("session_history"))
	var fixtures: Array[Dictionary] = [
		_record(1, "gridshot", "normal", 30, 30, {"shots": 1, "score": 100}),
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
	panel.bests_only.button_pressed = true
	passed = passed and panel.rows.get_child_count() == expected.size()
	panel.exercise.select(3)
	panel.exercise.item_selected.emit(3)
	passed = passed and panel.empty.visible and panel.empty.text == "HISTORY_NO_MATCHES"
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
