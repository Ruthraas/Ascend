extends Control

signal marker_chosen(id: String)

const Layout = preload("res://maps/map_layout.gd")
const Annotations = preload("res://maps/map_annotations.gd")
const View = preload("res://maps/map_view_transform.gd")
const BACKGROUND := Color("#101921")
const ROOM := Color("#334e60")
const ROOM_EDGE := Color("#7299aa")
const MARKER := Color("#f2ca79")
const ZOOM_STEP: float = 1.25

var layout_data: Layout
var view := View.new()
var displayed: Array[Dictionary] = []
var selected_marker := ""
var _dragging := false
var _drag_origin := Vector2.ZERO
var _moved := false


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(func() -> void:
		view.resize(size)
		queue_redraw())


func load_map(map: Layout) -> void:
	layout_data = map
	reset_view()


func show_annotations(entries: Array[Dictionary]) -> void:
	displayed = entries
	queue_redraw()


func select_marker(id: String) -> void:
	selected_marker = id
	queue_redraw()


func reset_view() -> void:
	if layout_data != null:
		view.reset(layout_data.extent)
		view.resize(size)
		queue_redraw()


func zoom_in() -> void:
	_zoom(ZOOM_STEP, size * 0.5)


func zoom_out() -> void:
	_zoom(1.0 / ZOOM_STEP, size * 0.5)


func _gui_input(event: InputEvent) -> void:
	if layout_data == null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_drag_origin = event.position
				_moved = false
				grab_focus()
			elif _dragging:
				_dragging = false
				if not _moved:
					_pick_marker(event.position)
			accept_event()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.ctrl_pressed:
			_zoom(ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP, event.position)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		if _moved or event.position.distance_to(_drag_origin) >= 4.0:
			_moved = true
			_pan(event.relative)
		accept_event()
	elif event is InputEventScreenDrag:
		_pan(event.relative)
		accept_event()
	elif event is InputEventMagnifyGesture:
		_zoom(event.factor, event.position)
		accept_event()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT:
				_pan(Vector2(40, 0))
			KEY_RIGHT:
				_pan(Vector2(-40, 0))
			KEY_UP:
				_pan(Vector2(0, 40))
			KEY_DOWN:
				_pan(Vector2(0, -40))
			_:
				return
		accept_event()


func _pick_marker(at: Vector2) -> void:
	var best := 12.0
	var chosen := ""
	for marker: Dictionary in displayed:
		var distance := view.screen_at(marker.position).distance_to(at)
		if distance < best:
			best = distance
			chosen = marker.id
	if not chosen.is_empty():
		marker_chosen.emit(chosen)


func _zoom(multiplier: float, anchor: Vector2) -> void:
	view.zoom_at(multiplier, anchor)
	queue_redraw()


func _pan(delta: Vector2) -> void:
	view.pan(delta)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	if layout_data == null:
		return
	for room: Rect2 in layout_data.rooms:
		var projected := Rect2(view.screen_at(room.position), room.size * view.scale())
		draw_rect(projected, ROOM)
		draw_rect(projected, ROOM_EDGE, false, 1.0)
	if layout_data.annotations.is_empty():
		for marker: Vector2 in layout_data.markers:
			draw_circle(view.screen_at(marker), 4.0, MARKER, true, -1.0, true)
	for annotation: Dictionary in displayed:
		var point := view.screen_at(annotation.position)
		draw_circle(point, 7.0, BACKGROUND, true, -1.0, true)
		draw_circle(point, 5.0, Annotations.COLORS[annotation.category], true, -1.0, true)
		if selected_marker == annotation.id:
			draw_arc(point, 10.0, 0.0, TAU, 16, MARKER, 2.0, true)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), MARKER, false, 2.0)
