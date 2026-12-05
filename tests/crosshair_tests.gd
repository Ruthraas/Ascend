extends RefCounted

const Store = preload("res://storage/crosshair_store.gd")
const Reticle = preload("res://ui/crosshair_reticle.gd")
const CrosshairPanel = preload("res://app/crosshair_panel.gd")
const Main = preload("res://app/main.tscn")
const Arena = preload("res://training/aim/arena/arena_preview.gd")


static func verify_geometry() -> bool:
	var style := {"color": "20e6bc", "thickness": 3, "length": 8, "gap": 5, "outline": 2, "dot": true}
	var first := Vector2(160.0, 90.0)
	var second := Vector2(640.0, 360.0)
	var small := Reticle.strokes(style, first)
	var large := Reticle.strokes(style, second)
	if small.size() != 5 or large.size() != 5 or small[0].size != Vector2(8.0, 3.0):
		return false
	for index: int in small.size():
		if small[index].position - first != large[index].position - second or small[index].size != large[index].size:
			return false
	for html: String in ["151515", "767676", "9a9a9a", "ffffff", "00ff00", "ff0000"]:
		var color := Color.html(html)
		var fill := color.srgb_to_linear().get_luminance()
		var outline := Reticle.outline_color(color).get_luminance()
		var ratio := (maxf(fill, outline) + 0.05) / (minf(fill, outline) + 0.05)
		if ratio < 4.5:
			return false
	return Reticle.strokes(Store.DEFAULT_PRESET, first) == [Rect2(first - Vector2(2, 2), Vector2(4, 4))]


static func verify_practice(tree: SceneTree, root: String) -> bool:
	var directory := root.path_join("crosshair-lab-test")
	DirAccess.make_dir_recursive_absolute(directory)
	var main := Main.instantiate()
	main.get_node("%SettingsPanel").settings_directory = directory
	if tree.change_scene_to_node(main) != OK:
		main.free()
		return false
	await tree.scene_changed
	main._open_route(&"crosshair_lab")
	var panel := main.get_node("%CrosshairPanel") as CrosshairPanel
	var passed: bool = panel.visible and not main.unavailable.visible
	panel.picker.select(1)
	panel.picker.item_selected.emit(1)
	panel.color.color = Color("#ff3412")
	panel.color.color_changed.emit(panel.color.color)
	panel.dot.button_pressed = true
	for field: String in panel.controls:
		var spin: SpinBox = panel.controls[field]
		spin.get_line_edit().text = str(3 if field == "thickness" else 6 if field == "length" else 2)
		spin.apply()
	var edited := panel.preview.preset.duplicate()
	passed = passed and edited.color == "ff3412" and edited.dot and edited.thickness == 3
	(panel.find_child("Practice", true, false) as Button).pressed.emit()
	if tree.current_scene != null:
		tree.unload_current_scene()
		await tree.process_frame
		return false
	await tree.scene_changed
	var arena := tree.current_scene as Arena
	var applied := arena.get_node("Controls/AimPoint") as Reticle
	var saved := Store.new(directory).load_settings()
	passed = passed and applied.preset == edited and saved.active == 1 and saved.presets[1] == edited
	passed = passed and saved.presets[0] == Store.DEFAULT_PRESET
	arena.pause_session()
	passed = passed and arena.menu_button.visible
	arena.menu_button.pressed.emit()
	await tree.scene_changed
	passed = passed and tree.current_scene.crosshair_panel.is_visible_in_tree()
	passed = passed and tree.current_scene.crosshair_panel.preview.preset == edited
	tree.unload_current_scene()
	await tree.process_frame
	return passed
