extends RefCounted

const Summary = preload("res://analytics/dashboard_summary.gd")
const Progress = preload("res://analytics/dashboard_progress.gd")
const History = preload("res://storage/session_history.gd")
const Config = preload("res://training/classic/classic_session_config.gd")
const APP: PackedScene = preload("res://app/main.tscn")


static func verify_dashboard(tree: SceneTree, root: String) -> bool:
	var today := Time.get_date_string_from_system()
	var fixtures: Array[Dictionary] = [
		_record(3, "gridshot", 30, today),
		_record(2, "microshot", 30, today),
		_record(1, "tracking", 15, today),
	]
	var partial := Progress.summarize(fixtures, today, 0)
	var passed: bool = partial.today.size() == 2 and partial.completed == 2
	var timestamp := int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().bias) * 60
	var empty_period := Summary.summarize([], timestamp, 0)
	var measured_period := Summary.summarize(fixtures, timestamp, 0)
	passed = passed and empty_period.current == [null, null, null]
	passed = passed and measured_period.current[0] == 50.0 and measured_period.current[1] == null
	passed = passed and partial.recommendation.reason == "insufficient" and partial.recommendation.exercise == "tracking"
	fixtures.append(_record(4, "gridshot", 30, "2020-01-01"))
	var measured := Progress.summarize(fixtures, today, 0)
	passed = passed and measured.today.size() == 2 and measured.recommendation.exercise == "microshot"
	passed = passed and measured.recommendation.reason == "accuracy" and measured.recommendation.percent == 50.0
	var tracking: Array[Dictionary] = [_record(5, "tracking", 30, today), _record(6, "tracking", 30, today), _record(7, "tracking", 30, today)]
	var measured_tracking := Progress.summarize(tracking, today, 0)
	passed = passed and measured_tracking.recommendation.reason == "tracking" and measured_tracking.recommendation.percent == 40.0

	var directory := root.path_join("dashboard-test")
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	tree.root.add_child(menu)
	var dashboard := menu.get_node("%Dashboard")
	passed = passed and dashboard.empty.visible and not dashboard.recommendation.visible and dashboard.routine.get_child_count() == 3
	(dashboard.routine.get_child(0) as Button).pressed.emit()
	passed = passed and menu.classic_setup.visible and menu.classic_setup.exercise.get_selected_id() == Config.Exercise.GRIDSHOT
	var store := History.new(directory.path_join("session_history"))
	for record: Dictionary in fixtures:
		var error := store.save(record)
		passed = passed and error == OK
	menu._open_route(&"dashboard")
	passed = passed and dashboard.daily.text == dashboard.tr(&"HOME_DAILY_PROGRESS") % 2
	passed = passed and dashboard.recent.get_child_count() == 3 and dashboard.recommendation.visible
	dashboard.recommendation.pressed.emit()
	passed = passed and menu.classic_setup.exercise.get_selected_id() == Config.Exercise.MICROSHOT
	menu._open_route(&"dashboard")
	(dashboard.recent.get_child(0) as Button).pressed.emit()
	passed = passed and menu.classic_setup.visible and menu.classic_setup.exercise.get_selected_id() == Config.Exercise.GRIDSHOT
	passed = passed and menu.classic_setup.difficulty.get_selected_id() == Config.Difficulty.HARD and menu.classic_setup.duration.value == 30
	menu.queue_free()
	await tree.process_frame
	return passed


static func _record(index: int, exercise: String, elapsed: int, day: String) -> Dictionary:
	return {
		"id": "%032x" % index,
		"game": "valorant",
		"exercise": exercise,
		"difficulty": "hard",
		"seed": index,
		"duration_seconds": 30,
		"elapsed_usec": elapsed * 1_000_000,
		"finished_at_unix": 1_788_000_000 + index,
		"finished_on_local": day,
		"metrics": {"on_target_usec": 12_000_000} if exercise == "tracking" else {"shots": 10, "hits": 5},
	}
