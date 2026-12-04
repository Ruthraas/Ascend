extends RefCounted

const Layout = preload("res://maps/map_layout.gd")
const View = preload("res://maps/map_view_transform.gd")
const APP: PackedScene = preload("res://app/main.tscn")


static func verify_schema_and_view() -> bool:
	var layouts := Layout.available()
	if layouts.size() != 2:
		return false
	var invalid := {
		"version": 1, "id": "test", "name_key": "MAP_TEST", "width": 100, "height": 100,
		"rooms": [[0, 0, 100, 100]], "markers": [[100, 50]],
	}
	if Layout.parse(invalid) != null:
		return false
	invalid.markers = [[80, 50]]
	invalid.rooms = [[0, 0, 101, 100]]
	if Layout.parse(invalid) != null:
		return false
	var view := View.new()
	var map := layouts[0]
	view.reset(map.extent)
	view.resize(Vector2(640, 440))
	var marker := map.markers[1]
	var screen := view.screen_at(marker)
	view.zoom_at(2.0, screen)
	var passed := view.screen_at(marker).is_equal_approx(screen)
	view.pan(Vector2(20, 10))
	passed = passed and view.screen_at(marker).is_equal_approx(screen + Vector2(20, 10))
	view.resize(Vector2(400, 300))
	passed = passed and view.map_at(view.screen_at(marker)).is_equal_approx(marker)
	view.zoom_at(100, Vector2(200, 150))
	passed = passed and view.zoom == View.MAX_ZOOM
	view.zoom_at(0.001, Vector2(200, 150))
	return passed and view.zoom == View.MIN_ZOOM and view.center.is_equal_approx(map.extent * 0.5)


static func verify_panel(tree: SceneTree, directory: String) -> bool:
	var menu := APP.instantiate()
	menu.get_node("%SettingsPanel").settings_directory = directory
	tree.root.add_child(menu)
	menu._open_route(&"map_academy")
	var panel := menu.get_node("%MapPanel")
	var passed: bool = panel.visible and not menu.unavailable.visible and panel.selector.item_count == 2
	passed = passed and panel.canvas.displayed.size() == 8
	(panel.marker_list.get_child(0) as Button).pressed.emit()
	passed = passed and panel.guide_body.is_visible_in_tree() and panel.guide_body.text == panel.tr(&"MAP_GUIDE_GALLERY")
	var marker: Dictionary = panel.canvas.displayed[1]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = panel.canvas.view.screen_at(marker.position)
	click.pressed = true
	panel.canvas._gui_input(click)
	click.pressed = false
	panel.canvas._gui_input(click)
	passed = passed and panel.canvas.selected_marker == "site_e" and panel.guide_body.text == panel.tr(&"MAP_GUIDE_ATRIUM_SITE")
	panel.category.select(5)
	panel.category.item_selected.emit(5)
	passed = passed and not panel.guide_body.visible
	passed = passed and panel.canvas.displayed.size() == 1 and panel.canvas.displayed[0].id == "entry"
	panel.agent.select(2)
	panel.agent.item_selected.emit(2)
	passed = passed and panel.canvas.displayed.is_empty()
	panel.agent.select(1)
	panel.situation.select(1)
	panel.situation.item_selected.emit(1)
	passed = passed and panel.canvas.displayed.size() == 1 and panel.canvas.displayed[0].id == "entry"
	panel.situation.select(2)
	panel.situation.item_selected.emit(2)
	passed = passed and panel.canvas.displayed.is_empty()
	panel.situation.select(1)
	panel.selector.select(1)
	panel.selector.item_selected.emit(1)
	passed = passed and panel.canvas.layout_data.id == "crossing" and panel.canvas.displayed.size() == 1 and panel.canvas.displayed[0].id == "choke"
	var gesture := InputEventMagnifyGesture.new()
	gesture.factor = 2.0
	gesture.position = panel.canvas.size * 0.5
	panel.canvas._gui_input(gesture)
	passed = passed and panel.canvas.view.zoom == 2.0
	panel.canvas.reset_view()
	passed = passed and panel.canvas.view.zoom == 1.0
	menu.queue_free()
	await tree.process_frame
	return passed
