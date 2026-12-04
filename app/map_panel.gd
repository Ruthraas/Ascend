extends VBoxContainer

const Annotations = preload("res://maps/map_annotations.gd")
const Layout = preload("res://maps/map_layout.gd")

var _maps: Array[Layout] = []

@onready var selector: OptionButton = $Selector
@onready var category: OptionButton = $Filters/Category
@onready var agent: OptionButton = $Filters/Agent
@onready var situation: OptionButton = $Filters/Situation
@onready var marker_list: Label = $MarkerList
@onready var canvas = $MapCanvas


func _ready() -> void:
	selector.item_selected.connect(_choose_map)
	_setup_filter(category, "MAP_ALL_CATEGORIES", Annotations.CATEGORIES)
	_setup_filter(agent, "MAP_ALL_AGENTS", Annotations.AGENTS)
	_setup_filter(situation, "MAP_ALL_SITUATIONS", Annotations.SITUATIONS)
	$Toolbar/ZoomIn.pressed.connect(canvas.zoom_in)
	$Toolbar/ZoomOut.pressed.connect(canvas.zoom_out)
	$Toolbar/Fit.pressed.connect(canvas.reset_view)


func open() -> void:
	if not _maps.is_empty():
		return
	_maps = Layout.available()
	$Empty.visible = _maps.is_empty()
	for map: Layout in _maps:
		selector.add_item(map.name_key)
	if not _maps.is_empty():
		selector.select(0)
		_choose_map(0)


func _choose_map(index: int) -> void:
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
	var lines := PackedStringArray()
	for marker: Dictionary in items:
		lines.append("%s · %s" % [tr(Annotations.CATEGORIES[marker.category]), tr(marker.label_key)])
	marker_list.text = tr(&"MAP_NO_MATCHES") if lines.is_empty() else "\n".join(lines)
