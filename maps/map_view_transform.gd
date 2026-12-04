extends RefCounted

const MIN_ZOOM: float = 1.0
const MAX_ZOOM: float = 5.0
const PADDING: float = 14.0

var viewport := Vector2.ZERO
var extent := Vector2.ONE
var zoom: float = MIN_ZOOM
var center := Vector2(0.5, 0.5)


func reset(map_size: Vector2) -> void:
	extent = map_size
	zoom = MIN_ZOOM
	center = extent * 0.5


func scale() -> float:
	var fitted := (viewport - Vector2.ONE * PADDING * 2.0) / extent
	return maxf(0.001, minf(fitted.x, fitted.y)) * zoom


func screen_at(point: Vector2) -> Vector2:
	return viewport * 0.5 + (point - center) * scale()


func map_at(point: Vector2) -> Vector2:
	return center + (point - viewport * 0.5) / scale()


func zoom_at(multiplier: float, anchor: Vector2) -> void:
	var before := map_at(anchor)
	zoom = clampf(zoom * multiplier, MIN_ZOOM, MAX_ZOOM)
	center += before - map_at(anchor)
	_limit_center()


func pan(delta: Vector2) -> void:
	center -= delta / scale()
	_limit_center()


func resize(size: Vector2) -> void:
	viewport = size
	_limit_center()


func _limit_center() -> void:
	var gutter := viewport / (2.0 * scale())
	for axis: int in 2:
		if gutter[axis] * 2.0 >= extent[axis]:
			center[axis] = extent[axis] * 0.5
		else:
			center[axis] = clampf(center[axis], gutter[axis], extent[axis] - gutter[axis])
