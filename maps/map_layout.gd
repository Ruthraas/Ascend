class_name AcademyMapLayout
extends RefCounted

const Annotations = preload("res://maps/map_annotations.gd")
const CONTENT := "res://maps/content/"

var id: String
var name_key: String
var extent: Vector2
var rooms: Array[Rect2] = []
var markers: Array[Vector2] = []
var annotations: Array[Dictionary] = []


static func available() -> Array[AcademyMapLayout]:
	var maps: Array[AcademyMapLayout] = []
	for filename: String in DirAccess.get_files_at(CONTENT):
		if filename.get_extension() != "json":
			continue
		var path := CONTENT.path_join(filename)
		var map := parse(JSON.parse_string(FileAccess.get_file_as_string(path)))
		if map != null and map.id == filename.get_basename():
			maps.append(map)
	return maps


static func parse(document: Variant) -> AcademyMapLayout:
	if not document is Dictionary or document.get("version") != 1:
		return null
	var id_value: Variant = document.get("id")
	var label: Variant = document.get("name_key")
	var width := _positive(document.get("width"))
	var height := _positive(document.get("height"))
	var areas: Variant = document.get("rooms")
	var points: Variant = document.get("markers")
	if not id_value is String or not id_value.is_valid_ascii_identifier() or not label is String or label.is_empty():
		return null
	if width <= 0.0 or height <= 0.0 or not areas is Array or areas.is_empty() or areas.size() > 500 or not points is Array or points.size() > 500:
		return null

	var map := AcademyMapLayout.new()
	map.id = id_value
	map.name_key = label
	map.extent = Vector2(width, height)
	var bounds := Rect2(Vector2.ZERO, map.extent)
	for area: Variant in areas:
		if not _coordinates(area, 4):
			return null
		var room := Rect2(float(area[0]), float(area[1]), float(area[2]), float(area[3]))
		if not room.has_area() or not bounds.encloses(room):
			return null
		map.rooms.append(room)
	for point: Variant in points:
		if not _coordinates(point, 2):
			return null
		var marker := Vector2(point[0], point[1])
		if not bounds.has_point(marker):
			return null
		map.markers.append(marker)
	var raw: Variant = document.get("annotations", [])
	if not raw is Array or raw.size() > 500:
		return null
	var ids := {}
	for value: Variant in raw:
		var annotation := Annotations.parse(value, bounds)
		if annotation.is_empty() or ids.has(annotation.id):
			return null
		ids[annotation.id] = true
		map.annotations.append(annotation)
	return map


static func _positive(value: Variant) -> float:
	return float(value) if _is_coordinate(value) and value > 0 else -1.0


static func _coordinates(values: Variant, count: int) -> bool:
	if not values is Array or values.size() != count:
		return false
	for value: Variant in values:
		if not _is_coordinate(value):
			return false
	return true


static func _is_coordinate(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0 and value <= 100_000
