extends RefCounted

const APP: PackedScene = preload("res://app/main.tscn")
const Config = preload("res://training/classic/classic_session_config.gd")
const Run = preload("res://training/classic/tracking_run.gd")
const History = preload("res://storage/session_history.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const TICKS: int = 60
const END_USEC: int = 1_000_000


static func verify_replay(tree: SceneTree) -> bool:
	var previous_fps := Engine.max_fps
	var passed := true
	for frame_rate: int in [30, 60, 144]:
		Engine.max_fps = frame_rate
		var continuous := Run.new(Config.Difficulty.NORMAL)
		var interrupted := Run.new(Config.Difficulty.NORMAL)
		var eye := Vector3(0.0, 1.65, 9.0)
		for tick: int in range(TICKS + 1):
			await tree.physics_frame
			var time := roundi(float(tick) * END_USEC / TICKS)
			var center := continuous.position_at(time)
			var pose := Transform3D(Basis.looking_at(center - eye), eye)
			continuous.sample(time, Run.aims_at(pose, center, 0.25))
			if tick >= 15 and tick < 30:
				pose.basis = Basis.looking_at(center + Vector3.UP - eye)
			interrupted.sample(time, Run.aims_at(pose, center, 0.25))
		passed = passed and continuous.on_target_usec == END_USEC and interrupted.on_target_usec == 750_000
		interrupted.reset()
		passed = passed and interrupted.on_target_usec == 0
	Engine.max_fps = previous_fps
	return passed and not Run.aims_at(Transform3D.IDENTITY, Vector3.BACK, 0.25)


static func verify_menu(tree: SceneTree, directory: String) -> bool:
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	if tree.change_scene_to_node(menu) != OK:
		menu.free()
		return false
	await tree.scene_changed

	(menu.get_node("%ClassicShortcut") as Button).pressed.emit()
	var setup := menu.get_node("%ClassicSetup")
	setup.exercise.select(setup.exercise.get_item_index(Config.Exercise.TRACKING))
	(setup.get_node("Start") as Button).pressed.emit()
	if tree.current_scene != null:
		tree.unload_current_scene()
		return false
	await tree.scene_changed

	var arena := tree.current_scene
	var passed: bool = arena.classic_config.exercise == Config.Exercise.TRACKING
	# Headless physics ticks can run without advancing the wall clock.
	var time_usec: Array[int] = [0]
	arena.session._clock = func() -> int: return time_usec[0]
	arena.restart_session()
	await tree.physics_frame
	await tree.physics_frame
	var target := arena.target_pool.get_child(0) as Target
	var initial := target.position
	passed = passed and target.is_active() and not arena.shooter.accepting_input
	time_usec[0] += 100_000
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and target.position.distance_to(initial) > 0.001
	arena.pause_session()
	var paused_position := target.position
	time_usec[0] += 100_000
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and target.position == paused_position and arena.tracking_readout.is_visible_in_tree()
	passed = passed and arena.tracking_readout.text == arena.tr(&"TRACKING_RESULT") % [0.0, 0.0]
	arena.restart_session()
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and target.is_active()
	arena.session.finish()
	var history := History.new(directory.path_join("session_history"))
	var sessions := history.load_sessions()
	var saved: Array[Dictionary] = sessions.filter(func(record: Dictionary) -> bool:
		return record.id == arena._session_id)
	passed = passed and saved.size() == 1 and saved[0].exercise == "tracking" and saved[0].metrics.on_target_usec == 0
	passed = passed and not target.is_active() and arena.tracking_readout.is_visible_in_tree()
	tree.unload_current_scene()
	await tree.process_frame
	return passed
