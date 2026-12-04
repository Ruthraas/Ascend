extends RefCounted

const APP: PackedScene = preload("res://app/main.tscn")
const Comparison = preload("res://labs/sensitivity_comparison.gd")
const History = preload("res://storage/session_history.gd")
const Clock = preload("res://training/aim/session/session_clock.gd")
const Profile = preload("res://games/game_profile.gd")

class ManualClock:
	var now: int = 10_000_000


static func verify_order() -> bool:
	var plan := Comparison.create(0.4, 800, 42)
	if plan == null:
		return false
	var candidates := [0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 0]
	for index: int in candidates.size():
		var sample := plan.current()
		var task := ["short", "long", "micro"][index % 3] as String
		var sensitivity := 0.36 if candidates[index] == 0 else 0.44
		if sample.order != index + 1 or sample.task != task or sample.repetition != (1 if index < 6 else 2) or not is_equal_approx(sample.sensitivity, sensitivity):
			return false
		if plan.advance() != (index + 1 < candidates.size()):
			return false
	return Comparison.create(0.4, 0, 42) == null


static func verify_flow(tree: SceneTree, root: String) -> bool:
	var directory := root.path_join("sensitivity-comparison-test")
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	menu.initial_route = &"sensitivity_lab"
	if tree.change_scene_to_node(menu) != OK:
		menu.free()
		return false
	await tree.scene_changed
	(menu.sensitivity_panel.get_node("StartComparison") as Button).pressed.emit()
	if tree.current_scene != null:
		tree.unload_current_scene()
		return false
	await tree.scene_changed
	var arena := tree.current_scene
	var manual := ManualClock.new()
	arena.session._clock = func() -> int: return manual.now
	arena.restart_session()
	var store := History.new(directory.path_join(Comparison.DIRECTORY))
	var passed: bool = arena.session.state == Clock.State.PAUSED and arena.comparison.current().order == 1
	var coefficient := Profile.load_profile().yaw_degrees_per_count
	passed = passed and is_equal_approx(arena.camera.degrees_per_count, coefficient * 0.36)
	var id_before: String = arena._session_id
	arena.resume_session()
	manual.now += 3_000_000
	arena.restart_button.pressed.emit()
	passed = passed and arena.session.state == Clock.State.PAUSED and arena.comparison.current().order == 1
	passed = passed and arena.session.elapsed_usec() == 0 and arena._session_id != id_before and store.load_sessions().is_empty()
	for index: int in 4:
		arena.resume_session()
		if index == 0:
			arena.camera.rotation_degrees.y = 10.0
			await tree.physics_frame
			await tree.physics_frame
			arena.camera.rotation_degrees.y = 0.0
			var fire := InputEventAction.new()
			fire.action = &"fire"
			fire.pressed = true
			arena.shooter.process_trigger(fire)
			await tree.physics_frame
			await tree.physics_frame
		manual.now += Comparison.SECONDS * 1_000_000
		arena.session.update()
		passed = passed and arena.session.state == Clock.State.FINISHED and arena.trial_next.visible
		passed = passed and not arena.restart_button.visible and store.load_sessions().size() == index + 1
		arena.trial_next.pressed.emit()
		passed = passed and arena.session.state == Clock.State.PAUSED
	var saved := store.load_sessions()
	var by_order := {}
	for sample: Dictionary in saved:
		by_order[int(sample.order)] = sample
	passed = passed and by_order.has(4) and by_order[4].task == "short" and by_order[4].repetition == 1
	passed = passed and is_equal_approx(by_order[4].sensitivity, 0.44) and by_order[4].dpi == 800
	passed = passed and by_order[4].comparison_id == by_order[1].comparison_id
	passed = passed and by_order[1].metrics.signed_endpoints.count == 1 and by_order[1].metrics.hits == 1
	passed = passed and is_equal_approx(arena.camera.degrees_per_count, coefficient * 0.44)
	arena.menu_button.pressed.emit()
	await tree.scene_changed
	passed = passed and tree.current_scene.sensitivity_panel.visible
	passed = passed and tree.current_scene.sensitivity_panel.get_node("TrialHistory").get_child_count() == 4
	passed = passed and store.load_sessions().size() == 4
	passed = passed and History.new(directory.path_join("session_history")).load_sessions().is_empty()
	tree.unload_current_scene()
	await tree.process_frame
	return passed
