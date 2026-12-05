extends RefCounted

const Main = preload("res://app/main.tscn")
const Config = preload("res://training/custom/custom_exercise.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const Clock = preload("res://training/aim/session/session_clock.gd")


static func verify_limits() -> bool:
	var values := {"difficulty": 2, "movement": 1}
	for field: String in Config.LIMITS:
		values[field] = Config.LIMITS[field][2]
	var config := Config.create(JSON.parse_string(JSON.stringify(values)))
	if config == null or config.count != 3 or not is_equal_approx(config.target_lifetime(), 1.5):
		return false
	for field: String in Config.LIMITS:
		var limits: Array = Config.LIMITS[field]
		var invalid := values.duplicate()
		invalid[field] = limits[1] + 1
		if Config.create(invalid) != null or Config.invalid_field(invalid) != field:
			return false
	values.count = 2.5
	if Config.create(values) != null:
		return false
	values.count = 6
	values.speed = 0.0
	if Config.create(values) != null:
		return false
	values.movement = 0
	return Config.create(values) != null and config.score(2, 1) == 175 and config.score(1, 20) == 0


static func verify_session(tree: SceneTree, directory: String) -> bool:
	var menu := Main.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	menu.initial_route = &"custom_aim"
	if tree.change_scene_to_node(menu) != OK:
		menu.free()
		return false
	await tree.scene_changed
	var editor = menu.custom_aim_panel
	var button := editor.find_child("Start", true, false) as Button
	editor._fields["count"].text = "7"
	button.pressed.emit()
	if tree.current_scene != menu or editor.status.text.is_empty():
		return false
	var inputs := {"count": "2", "distance": "10", "radius": "0,5", "speed": "2", "respawn": "0.5", "duration": "8", "hit_points": "80", "miss_penalty": "30"}
	for field: String in inputs:
		editor._fields[field].text = inputs[field]
	editor.movement.select(1)
	editor.difficulty.select(2)
	button.pressed.emit()
	await tree.scene_changed
	var arena := tree.current_scene
	var time := [0]
	arena.session._clock = func() -> int: return time[0]
	arena.restart_session()
	await tree.physics_frame
	await tree.physics_frame
	var first := arena.target_pool.get_child(0) as Target
	var second := arena.target_pool.get_child(1) as Target
	var passed: bool = arena.target_pool.get_child_count() == 2 and first.is_active() and second.is_active()
	passed = passed and is_equal_approx(first.sphere.radius, 0.5) and is_equal_approx(first.get_node("Mesh").mesh.radius, 0.5)
	passed = passed and is_equal_approx(arena.player.global_position.z - first.global_position.z, 10.0)
	passed = passed and arena.session.remaining_usec() == 8_000_000 and first.remaining_time <= 1.5 and first.remaining_time > 1.4
	var original_x := first.position.x
	time[0] = 250_000
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and is_equal_approx(first.position.x - original_x, 0.5)
	var fire := InputEventAction.new()
	fire.action = &"fire"
	fire.pressed = true
	arena.shooter.lens.look_at(first.global_position)
	arena.shooter.process_trigger(fire)
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and not first.is_active() and arena.score_label.text == arena.tr(&"CLASSIC_SCORE") % 80
	fire.pressed = false
	arena.shooter.process_trigger(fire)
	arena.shooter.lens.look_at(arena.shooter.lens.global_position + Vector3.UP + Vector3.BACK)
	fire.pressed = true
	arena.shooter.process_trigger(fire)
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and arena.score_label.text == arena.tr(&"CLASSIC_SCORE") % 50
	time[0] = 749_999
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and not first.is_active()
	time[0] = 750_000
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and first.is_active()
	arena.target_pool.release(first)
	arena.target_pool.release(second)
	await tree.physics_frame
	await tree.physics_frame
	time[0] += 500_000
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and first.is_active() and second.is_active() and not first.position.is_equal_approx(second.position)
	time[0] = 8_000_000
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and arena.session.state == Clock.State.FINISHED and arena.menu_button.visible
	arena.menu_button.pressed.emit()
	await tree.scene_changed
	var returned := tree.current_scene
	passed = passed and returned.custom_aim_panel.visible and returned.custom_aim_panel._fields["radius"].text == "0.5"
	tree.unload_current_scene()
	await tree.process_frame
	return passed
