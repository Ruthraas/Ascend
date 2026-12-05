extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

const Annotations = preload("res://maps/map_annotations.gd")
const Layout = preload("res://maps/map_layout.gd")

var _maps: Array[Layout] = []

@onready var selector: OptionButton = $Selector
@onready var category: OptionButton = $Filters/Category
@onready var agent: OptionButton = $Filters/Agent
@onready var situation: OptionButton = $Filters/Situation
@onready var marker_list: VBoxContainer = $MarkerList
@onready var guide_title: Label = $GuideTitle
@onready var guide_body: Label = $GuideBody
@onready var canvas = $MapCanvas
@onready var empty: Label = $Empty
@onready var marker_empty: Label = $MarkerEmpty


func _ready() -> void:
	selector.item_selected.connect(_choose_map)
	canvas.marker_chosen.connect(_show_marker)
	_setup_filter(category, "MAP_ALL_CATEGORIES", Annotations.CATEGORIES)
	_setup_filter(agent, "MAP_ALL_AGENTS", Annotations.AGENTS)
	_setup_filter(situation, "MAP_ALL_SITUATIONS", Annotations.SITUATIONS)
	$Toolbar/ZoomIn.pressed.connect(canvas.zoom_in)
	$Toolbar/ZoomOut.pressed.connect(canvas.zoom_out)
	$Toolbar/Fit.pressed.connect(canvas.reset_view)
	var row := Form.pair(self, 760.0)
	move_child(row, 0)
	var map_card := Form.card(row, "MAP_SELECTOR")
	map_card.get_parent().size_flags_stretch_ratio = 1.7
	Form.move(self, map_card, ["Selector", "Help", "Toolbar", "MapCanvas", "Empty"])
	var markers := Form.card(row, "MAP_MARKERS_SECTION")
	Form.move(self, markers, ["Filters", "GuideTitle", "GuideBody", "MarkerEmpty", "MarkerList"])


func open() -> void:
	if not _maps.is_empty():
		return
	_maps = Layout.available()
	empty.visible = _maps.is_empty()
	for map: Layout in _maps:
		selector.add_item(map.name_key)
	if not _maps.is_empty():
		selector.select(0)
		_choose_map(0)


func _choose_map(index: int) -> void:
	canvas.select_marker("")
	canvas.load_map(_maps[index])
	refresh_language()


func _setup_filter(option: OptionButton, empty: String, choices: Dictionary) -> void:
	option.add_item(empty)
	option.set_item_metadata(0, "")
	for key: String in choices:
		option.add_item(choices[key])
		option.set_item_metadata(option.item_count - 1, key)
	option.item_selected.connect(func(_index: int) -> void: refresh_language())


func refresh_language() -> void:
	if selector.selected < 0 or _maps.is_empty():
		return
	var map := _maps[selector.selected]
	var items := Annotations.filter(map.annotations, category.get_selected_metadata(), agent.get_selected_metadata(), situation.get_selected_metadata())
	canvas.show_annotations(items)
	for child: Node in marker_list.get_children():
		marker_list.remove_child(child)
		child.queue_free()
	marker_empty.visible = items.is_empty()
	for marker: Dictionary in items:
		var button := Button.new()
		button.custom_minimum_size.y = 44
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s · %s" % [tr(Annotations.CATEGORIES[marker.category]), tr(marker.label_key)]
		button.pressed.connect(_show_marker.bind(marker.id))
		marker_list.add_child(button)
	_show_marker(canvas.selected_marker)


func _show_marker(id: String) -> void:
	for marker: Dictionary in canvas.displayed:
		if marker.id == id:
			canvas.select_marker(id)
			guide_title.text = tr(marker.label_key)
			guide_body.text = tr(marker.guide_key) if not marker.guide_key.is_empty() else tr(Annotations.CATEGORIES[marker.category])
			guide_title.show()
			guide_body.show()
			return
	canvas.select_marker("")
	guide_title.hide()
	guide_body.hide()