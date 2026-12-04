extends RefCounted

const MovementRule = preload("res://training/combat/movement_window.gd")
const APP: PackedScene = preload("res://app/main.tscn")


static func verify_windows() -> bool:
	var replay := MovementRule.new()
	replay.observe(10_000, 3.0, 1)
	var passed := replay.accepts(MovementRule.Mode.STRAFE, 10_000, 3.0, 3.0, true)
	passed = passed and not replay.accepts(MovementRule.Mode.STRAFE, 10_000, 2.49, 3.0, true)
	passed = passed and replay.accepts(MovementRule.Mode.STOP, 410_000, 0.5, 0.5, true)
	passed = passed and not replay.accepts(MovementRule.Mode.STOP, 410_001, 0.0, 0.0, true)
	replay.observe(20_000, 3.0, -1)
	passed = passed and not replay.accepts(MovementRule.Mode.DEADZONE, 30_000, 2.0, 2.0, true)
	passed = passed and replay.accepts(MovementRule.Mode.DEADZONE, 200_000, 0.0, 0.49, true)
	return passed and not replay.accepts(MovementRule.Mode.DEADZONE, 200_001, 0.0, 0.0, true) and not replay.accepts(MovementRule.Mode.DEADZONE, 100_000, 0.0, 0.0, false)


static func verify_route(tree: SceneTree, directory: String) -> bool:
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	menu.initial_route = &"combat_aim"
	if tree.change_scene_to_node(menu) != OK:
		menu.free()
		return false
	await tree.scene_changed
	(menu.combat_panel.find_child("COMBAT_DEADZONE", true, false) as Button).pressed.emit()
	if tree.current_scene != null:
		tree.unload_current_scene()
		return false
	await tree.scene_changed
	var arena := tree.current_scene
	var passed: bool = arena.combat_mode == MovementRule.Mode.DEADZONE and arena.player.horizontal_acceleration > 0.0
	await tree.physics_frame
	await tree.physics_frame
	var fire := InputEventAction.new()
	fire.action = &"fire"
	fire.pressed = true
	arena.shooter.process_trigger(fire)
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and arena.shot_feedback.text == "COMBAT_OFF_WINDOW" and arena.aim_metrics.summary().hits == 0
	tree.unload_current_scene()
	await tree.process_frame
	return passed
