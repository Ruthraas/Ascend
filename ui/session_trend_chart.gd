extends Control

const GRID_COLOR := Color("#465771")
const POINT_COLOR := Color("#8bc6ff")
const GAP_COLOR := Color("#8893a1")

var points: Array[Variant] = []
var upper: float = 1.0


func set_series(values: Array[Variant], maximum: float) -> void:
	points = values
	upper = maximum
	queue_redraw()


func _draw() -> void:
	var chart := Rect2(Vector2(8, 10), size - Vector2(16, 20))
	if points.is_empty() or not chart.has_area():
		return
	for division: int in 5:
		var y := chart.position.y + chart.size.y * division / 4.0
		draw_line(Vector2(chart.position.x, y), Vector2(chart.end.x, y), GRID_COLOR)

	var has_previous := false
	var previous := Vector2.ZERO
	for index: int in points.size():
		var x := chart.get_center().x if points.size() == 1 else chart.position.x + chart.size.x * index / (points.size() - 1)
		var sample: Variant = points[index]
		if sample == null:
			draw_line(Vector2(x, chart.end.y - 5), Vector2(x, chart.end.y + 4), GAP_COLOR, 2.0)
			has_previous = false
			continue
		var point := Vector2(x, chart.end.y - chart.size.y * (float(sample) / upper))
		if has_previous:
			draw_line(previous, point, POINT_COLOR, 2.0, true)
		draw_circle(point, 3.5, POINT_COLOR, true, -1.0, true)
		previous = point
		has_previous = true
