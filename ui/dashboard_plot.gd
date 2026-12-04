extends Control

enum Kind { RING, BARS, LINE }
const ACCENT := Color("#ff3658")
const TRACK := Color("#292c35")

var kind: Kind
var values: Array[Variant] = []
var captions: PackedStringArray = []


func update_plot(new_values: Array[Variant], new_captions: PackedStringArray = []) -> void:
	values = new_values
	captions = new_captions
	tooltip_text = " " if not captions.is_empty() else ""
	queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	if captions.is_empty() or size.x <= 0:
		return ""
	return captions[clampi(floori(at.x / size.x * captions.size()), 0, captions.size() - 1)]


func _draw() -> void:
	if values.is_empty():
		return
	if kind == Kind.RING:
		var radius := minf(size.x, size.y) * 0.5 - 9.0
		if radius > 0:
			draw_arc(size * 0.5, radius, 0, TAU, 64, TRACK, 9.0, true)
			if values[0] > 0:
				draw_arc(size * 0.5, radius, -PI / 2, -PI / 2 + TAU * values[0], 64, ACCENT, 9.0, true)
		return
	var peak := 1.0
	for value: Variant in values:
		if value != null:
			peak = maxf(peak, value)
	if kind == Kind.LINE:
		peak = 100.0
	var cell := size.x / values.size()
	var previous := Vector2.ZERO
	var connected := false
	for index: int in values.size():
		if values[index] == null:
			connected = false
			continue
		var height := (size.y - 8.0) * float(values[index]) / peak
		var point := Vector2((index + 0.5) * cell, size.y - height - 4.0)
		if kind == Kind.BARS:
			var color := ACCENT if index == values.size() - 1 else Color("#9d2d48")
			draw_rect(Rect2(point.x - cell * 0.28, point.y, cell * 0.56, maxf(2.0, height)), color if height > 0 else TRACK)
		else:
			if connected:
				draw_line(previous, point, ACCENT, 2.0, true)
			draw_circle(point, 3.2, ACCENT, true, -1.0, true)
			previous = point
			connected = true
