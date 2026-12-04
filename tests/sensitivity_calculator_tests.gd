extends RefCounted

const Calculator = preload("res://labs/sensitivity_calculator.gd")
const Profile = preload("res://games/game_profile.gd")
const APP: PackedScene = preload("res://app/main.tscn")


static func verify_math() -> bool:
	var valorant := Profile.load_profile()
	var other := Profile.new()
	other.yaw_degrees_per_count = 0.02
	var distance := Calculator.centimeters_per_turn(0.4, 800, valorant)
	var converted := Calculator.convert(0.4, 800, valorant, 1600, other)
	var result := Calculator.convert(converted, 1600, other, 800, valorant)
	return (
		Calculator.edpi(0.4, 800) == 320.0
		and is_equal_approx(distance, 40.84476843910806)
		and is_equal_approx(converted, 0.6996)
		and is_equal_approx(result, 0.4)
		and is_equal_approx(Calculator.centimeters_per_turn(converted, 1600, other), distance)
		and is_finite(Calculator.edpi(1.0, Calculator.MAX_EXACT_DPI))
		and is_nan(Calculator.edpi(1.0, Calculator.MAX_EXACT_DPI + 1))
		and is_nan(Calculator.edpi(1.0, 800.5))
		and is_nan(Calculator.edpi(1.0, 0.0))
		and is_nan(Calculator.edpi(-0.1, 800))
		and is_nan(Calculator.edpi(INF, 800))
		and is_nan(Calculator.edpi(1.0e308, 800))
		and is_nan(Calculator.centimeters_per_turn(0.0, 800, valorant))
		and is_nan(Calculator.centimeters_per_turn(0.4, 800, Profile.new()))
		and is_nan(Calculator.convert(0.4, 800, valorant, 800, null))
	)


static func verify_panel(tree: SceneTree, root: String) -> bool:
	var directory := root.path_join("sensitivity-lab-test")
	DirAccess.make_dir_recursive_absolute(directory)
	var profile := Profile.load_profile()
	var preferences := profile.default_preferences.duplicate()
	preferences.sensitivity = 0.25
	preferences.dpi = 1000
	if profile.settings_store(directory).save_settings(preferences) != OK:
		return false

	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	tree.root.add_child(menu)
	menu._open_route(&"sensitivity_lab")
	var panel := menu.get_node("%SensitivityPanel")
	var passed: bool = panel.visible and not menu.unavailable.visible and panel.source.get_item_text(0) == "VALORANT"
	passed = passed and panel.sensitivity.text == "0.25" and panel.dpi.text == "1000"
	panel.sensitivity.text = "0,4"
	panel.dpi.text = "800"
	panel.target_dpi.text = "1600"
	panel.target_dpi.text_changed.emit("1600")
	passed = passed and panel.result.text.contains("320") and panel.converted.text.ends_with("0.2")
	panel.dpi.text = "0"
	panel.dpi.text_changed.emit("0")
	passed = passed and panel.result.text == panel.tr(&"SENS_LAB_INVALID")
	passed = passed and profile.settings_store(directory).load_settings().sensitivity == 0.25
	menu.queue_free()
	await tree.process_frame
	return passed
