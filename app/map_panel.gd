extends VBoxContainer

const Layout = preload("res://maps/map_layout.gd")

var _maps: Array[Layout] = []

@onready var selector: OptionButton = $Selector
@onready var canvas = $MapCanvas


func _ready() -> void:
	selector.item_selected.connect(_choose_map)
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
