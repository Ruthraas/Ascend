extends Control

const Presets = preload("res://storage/crosshair_store.gd")

@export var preview_background := false
var preset: Dictionary = Presets.DEFAULT_PRESET.duplicate()


func _ready() -> void:
	resized.connect(queue_redraw)


func apply_preset(values: Dictionary) -> bool:
	var normalized := Presets.validate_preset(values)
	if normalized.is_empty():
		return false
	preset = normalized
	queue_redraw()
	return true


static func strokes(style: Dictionary, center: Vector2) -> Array[Rect2]:
	var shapes: Array[Rect2] = []
	var half := float(style.thickness) / 2.0
	var length := float(style.length)
	var gap := float(style.gap)
	if length > 0.0:
		shapes.append(Rect2(center + Vector2(-gap - length, -half), Vector2(length, half * 2.0)))
		shapes.append(Rect2(center + Vector2(gap, -half), Vector2(length, half * 2.0)))
		shapes.append(Rect2(center + Vector2(-half, -gap - length), Vector2(half * 2.0, length)))
		shapes.append(Rect2(center + Vector2(-half, gap), Vector2(half * 2.0, length)))
	if style.dot:
		shapes.append(Rect2(center - Vector2(half, half), Vector2(half * 2.0, half * 2.0)))
	return shapes


static func outline_color(fill: Color) -> Color:
	return Color.BLACK if fill.srgb_to_linear().get_luminance() >= 0.179 else Color.WHITE


func _draw() -> void:
	if preview_background:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#18232e"))
		draw_rect(Rect2(Vector2(size.x / 2.0, 0.0), Vector2(size.x / 2.0, size.y)), Color("#bcc9d2"))
	var fill := Color.html(preset.color)
	var outline := outline_color(fill)
	var shapes := strokes(preset, size / 2.0)
	if preset.outline > 0:
		for shape: Rect2 in shapes:
			draw_rect(shape.grow(preset.outline), outline)
	for shape: Rect2 in shapes:
		draw_rect(shape, fill)
