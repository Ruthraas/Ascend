extends RefCounted

const APP: PackedScene = preload("res://app/main.tscn")
const Config = preload("res://training/classic/classic_session_config.gd")
const Duel = preload("res://training/combat/bot_duel.gd")


static func verify_duel() -> bool:
	for level: int in 3:
		var delay: int = Duel.DELAYS[level]
		var bout := Duel.new()
		bout.update(0, true, level)
		bout.update(delay - 1, true, level)
		if bout.health != 3:
			return false
		bout.update(delay, false, level)
		bout.update(delay + 1, true, level)
		for index: int in [2, 3, 4]:
			bout.update(delay * index + 1, true, level)
		if bout.health != 0:
			return false
		bout.hit()
		if bout.won:
			return false
		bout = Duel.new()
		bout.hit()
		bout.update(delay * 10, true, level)
		if not bout.won or bout.health != 3:
			return false
	return true


static func verify_catalog_launch(tree: SceneTree, directory: String) -> bool:
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	menu.initial_route = &"combat_aim"
	if tree.change_scene_to_node(menu) != OK:
		menu.free()
		return false
	await tree.scene_changed
	var hard := menu.combat_panel.find_child("COMBAT_DUEL_HARD", true, false) as Button
	if hard == null or not hard.is_visible_in_tree():
		tree.unload_current_scene()
		return false
	hard.pressed.emit()
	if tree.current_scene != null:
		tree.unload_current_scene()
		return false
	await tree.scene_changed
	var arena := tree.current_scene
	var passed: bool = arena.combat_mode == Duel.MODE and arena.classic_config.difficulty == Config.Difficulty.HARD
	tree.unload_current_scene()
	await tree.process_frame
	return passed
