class_name CustomExercise
extends RefCounted

const Classic = preload("res://training/classic/classic_session_config.gd")
const MOVEMENT: Array[String] = ["CUSTOM_STATIONARY", "CUSTOM_HORIZONTAL"]
const LIMITS := {
	"count": [1, 6, 3],
	"distance": [5.0, 20.0, 12.0],
	"radius": [0.12, 0.75, 0.4],
	"speed": [0.0, 5.0, 1.5],
	"respawn": [0.0, 3.0, 0.3],
	"duration": [5, 180, 30],
	"hit_points": [1, 1000, 100],
	"miss_penalty": [0, 1000, 25],
}

var count: int
var distance: float
var radius: float
var speed: float
var respawn: float
var duration: int
var hit_points: int
var miss_penalty: int
var difficulty: int
var movement: int


static func invalid_field(values: Dictionary) -> String:
	for field: String in LIMITS:
		var limits: Array = LIMITS[field]
		var value: Variant = values.get(field)
		if not (value is int or value is float) or not is_finite(value) or value < limits[0] or value > limits[1]:
			return field
		if limits[0] is int and value != floorf(value):
			return field
	if not _choice(values.get("movement"), 1):
		return "movement"
	if not _choice(values.get("difficulty"), Classic.Difficulty.HARD):
		return "difficulty"
	if values.movement == 1 and values.speed <= 0.0:
		return "speed"
	return ""


static func create(values: Dictionary) -> CustomExercise:
	if not invalid_field(values).is_empty():
		return null
	var form := CustomExercise.new()
	for field: String in LIMITS:
		form.set(field, values[field])
	form.movement = int(values.movement)
	form.difficulty = int(values.difficulty)
	return form


static func _choice(value: Variant, upper: int) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0 and value <= upper and value == floorf(value)


func target_lifetime() -> float:
	return Classic.TARGET_LIFETIMES[difficulty]


func score(hits: int, misses: int) -> int:
	return maxi(0, hits * hit_points - misses * miss_penalty)


func to_dictionary() -> Dictionary:
	var values := {"movement": movement, "difficulty": difficulty}
	for field: String in LIMITS:
		values[field] = get(field)
	return values
