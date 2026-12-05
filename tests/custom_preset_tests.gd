extends RefCounted

const Main = preload("res://app/main.tscn")
const Config = preload("res://training/custom/custom_exercise.gd")
const Store = preload("res://storage/custom_preset_store.gd")


static func verify_files(directory: String) -> bool:
	var source := Store.new(directory.path_join("preset_source"))
	var destination := Store.new(directory.path_join("preset_destination"))
	var values := {"movement": 1, "difficulty": 2}
	for field: String in Config.LIMITS:
		values[field] = Config.LIMITS[field][2]
	values["count"] = 4
	var config := Config.create(values)
	var path := directory.path_join("shared-exercise.json")
	if source.save_preset("Treino rápido", config) != OK or Store.export_preset(path, "Treino rápido", config) != OK:
		return false
	var baseline := FileAccess.get_file_as_string(path)
	if baseline.is_empty() or destination.import_preset(path) != OK:
		return false
	var stored := destination.list_presets()
	if stored.size() != 1 or stored[0].name != "Treino rápido" or stored[0].config.to_dictionary() != config.to_dictionary():
		return false
	if destination.save_preset("treino rápido", config) != ERR_ALREADY_EXISTS or destination.import_preset(path) != ERR_ALREADY_EXISTS:
		return false
	if Store.export_preset(path, "Outro", config) != ERR_ALREADY_EXISTS or FileAccess.get_file_as_string(path) != baseline:
		return false

	var invalid_path := directory.path_join("invalid-exercise.json")
	var future: Dictionary = JSON.parse_string(baseline)
	future.version = 99
	if not _write_fixture(invalid_path, JSON.stringify(future)) or destination.import_preset(invalid_path) != ERR_UNAVAILABLE:
		return false
	if not _write_fixture(invalid_path, baseline.substr(0, baseline.length() / 2)) or destination.import_preset(invalid_path) != ERR_FILE_CORRUPT:
		return false
	future.version = Store.VERSION
	future.exercise.count = 7
	if not _write_fixture(invalid_path, JSON.stringify(future)) or destination.import_preset(invalid_path) != ERR_FILE_CORRUPT:
		return false
	stored = destination.list_presets()
	return stored.size() == 1 and stored[0].config.to_dictionary() == config.to_dictionary()


static func verify_editor(tree: SceneTree, directory: String) -> bool:
	var menu := Main.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory.path_join("preset_menu")
	tree.root.add_child(menu)
	menu._open_route(&"custom_aim")
	var panel = menu.custom_aim_panel
	panel.preset_name.text = "Alvos curtos"
	panel._fields["distance"].text = "8.5"
	(panel.find_child("Save", true, false) as Button).pressed.emit()
	var passed: bool = panel.preset_picker.item_count == 2 and panel.status.text == panel.tr(&"CUSTOM_PRESET_OK")
	panel._fields["distance"].text = "12"
	panel.preset_picker.select(1)
	panel.preset_picker.item_selected.emit(1)
	passed = passed and panel._fields["distance"].text == "8.5" and panel.preset_name.text == "Alvos curtos"
	var invalid := directory.path_join("invalid-menu-import.json")
	passed = passed and _write_fixture(invalid, "{")
	panel.import_dialog.file_selected.emit(invalid)
	passed = passed and panel.preset_picker.item_count == 2 and panel._fields["distance"].text == "8.5"
	passed = passed and panel.status.text == panel.tr(&"CUSTOM_PRESET_CORRUPT")
	menu.queue_free()
	await tree.process_frame
	return passed


static func _write_fixture(path: String, content: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and file.store_string(content)
