extends RefCounted

const Config = preload("res://training/classic/classic_session_config.gd")
const History = preload("res://storage/session_history.gd")
const APP: PackedScene = preload("res://app/main.tscn")


static func verify_config_and_score() -> bool:
	for invalid: Variant in [0, -1, 3601, 12.5, "30", true, null]:
		if Config.create(invalid, Config.Difficulty.NORMAL) != null:
			return false
	for invalid: Variant in [-1, 3, "1", 1.5, true, null]:
		if Config.create(30, invalid) != null:
			return false
	var easy := Config.create(1, Config.Difficulty.EASY)
	var normal := Config.create(30, Config.Difficulty.NORMAL)
	var hard := Config.create(3600, Config.Difficulty.HARD)
	return (
		easy != null and normal != null and hard != null
		and easy.duration_seconds == 1 and hard.duration_seconds == 3600
		and easy.target_lifetime_seconds() > normal.target_lifetime_seconds()
		and normal.target_lifetime_seconds() > hard.target_lifetime_seconds()
		and Config.score(0, 0) == 0
		and Config.score(0, 4) == 0
		and Config.score(2, 3) == 125
		and Config.score(1, 5) == 0
	)


static func verify_menu_session(tree: SceneTree, directory: String, mode: Config.Exercise = Config.Exercise.BASIC) -> bool:
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	if tree.change_scene_to_node(menu) != OK:
		menu.free()
		return false
	await tree.scene_changed

	var shortcut := menu.get_node("%ClassicShortcut") as Button
	shortcut.pressed.emit()
	var setup := menu.get_node("%ClassicSetup")
	if not setup.visible:
		tree.unload_current_scene()
		return false
	setup.duration.get_line_edit().text = "42"
	setup.difficulty.select(2)
	setup.exercise.select(setup.exercise.get_item_index(mode))
	var launch := setup.find_child("CLASSIC_%s_LAUNCH" % Config.Exercise.find_key(mode), true, false) as Button
	launch.pressed.emit()
	if tree.current_scene != null:
		tree.unload_current_scene()
		return false
	await tree.scene_changed
	var arena := tree.current_scene
	await tree.physics_frame
	await tree.physics_frame

	var target := arena.target_pool.get_child(0) as Area3D
	var passed: bool = arena.classic_config.exercise == mode and arena.duration_seconds == 42 and arena.classic_config.difficulty == Config.Difficulty.HARD
	passed = passed and target.remaining_time > 1.3 and target.remaining_time <= 1.5
	var press := InputEventAction.new()
	press.action = &"fire"
	press.pressed = true
	var release := press.duplicate() as InputEventAction
	release.pressed = false
	arena.shooter.process_trigger(press)
	arena.shooter.process_trigger(release)
	arena.shooter.process_trigger(press)
	arena.shooter.process_trigger(release)
	await tree.physics_frame
	await tree.physics_frame
	arena.pause_session()
	var summary: Dictionary = arena.aim_metrics.summary()
	passed = passed and summary.hits == 1 and summary.misses == 1
	passed = passed and arena.score_label.is_visible_in_tree() and arena.score_label.text == arena.tr(&"CLASSIC_SCORE") % 75
	var store := History.new(directory.path_join("session_history"))
	var previous_count := store.load_sessions().size()
	arena.finish_button.pressed.emit()
	arena.session.finish()
	var sessions := store.load_sessions()
	var saved: Array[Dictionary] = sessions.filter(func(record: Dictionary) -> bool:
		return record.id == arena._session_id)
	passed = passed and sessions.size() == previous_count + 1 and saved.size() == 1
	passed = passed and not saved.is_empty() and saved[0].metrics.score == 75 and saved[0].metrics.accuracy_percent == 50.0
	passed = passed and arena.state_label.text == "CLASSIC_RESULTS"
	passed = passed and arena.accuracy_readout.is_visible_in_tree()
	passed = passed and arena.accuracy_readout.text == arena.tr(&"CLASSIC_ACCURACY") % 50.0
	passed = passed and arena.score_label.text == arena.tr(&"CLASSIC_SCORE") % 75
	passed = passed and not arena.pause_button.is_visible_in_tree() and not arena.finish_button.is_visible_in_tree()
	arena.restart_button.pressed.emit()
	passed = passed and arena.score_label.text == arena.tr(&"CLASSIC_SCORE") % 0
	passed = passed and not arena.metrics_readout.is_visible_in_tree() and arena.finish_button.is_visible_in_tree()
	var original_locale := TranslationServer.get_locale()
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		await tree.process_frame
		arena.finish_button.pressed.emit()
		var expected := "Accuracy unavailable (no shots)" if locale == "en" else "Precisão indisponível (sem disparos)"
		passed = passed and arena.accuracy_readout.is_visible_in_tree() and arena.accuracy_readout.text == expected
		if arena.accuracy_readout.text != expected:
			printerr(locale, ": ", arena.accuracy_readout.text)
		passed = passed and arena.score_label.text == arena.tr(&"CLASSIC_SCORE") % 0
		if locale == "en":
			arena.restart_button.pressed.emit()
	TranslationServer.set_locale(original_locale)
	if not passed:
		printerr("Classic Aim menu failed to start or score the configured session: ", summary, " duration: ", arena.duration_seconds, " difficulty: ", arena.classic_config.difficulty, " score: ", arena.score_label.text)
	passed = passed and arena.menu_button.is_visible_in_tree()
	arena.menu_button.pressed.emit()
	await tree.scene_changed
	passed = passed and tree.current_scene.has_node("%ClassicShortcut")
	tree.unload_current_scene()
	await tree.process_frame
	return passed


static func verify_microshot_menu(tree: SceneTree, directory: String) -> bool:
	return await verify_menu_session(tree, directory, Config.Exercise.MICROSHOT)
