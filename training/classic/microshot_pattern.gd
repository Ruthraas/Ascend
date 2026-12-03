extends RefCounted

const Pool = preload("res://training/aim/targets/target_pool.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const EYE := Vector3(0.0, 1.65, 0.0)
const DEPTH: float = 6.0
const MIN_ANGLE: float = PI / 120.0
const MAX_ANGLE: float = PI / 60.0
const PLAY_AREA := Rect2(-0.9, 0.9, 1.8, 1.5)
const DIRECTIONS: int = 8

var _pool: Pool
var _seed: int
var _random := RandomNumberGenerator.new()
var _has_previous: bool
var _last_position: Vector3


func _init(pool: Pool, seed_value: int) -> void:
	_pool = pool
	_seed = seed_value
	reset()


func reset() -> void:
	_has_previous = false
	_random.seed = _seed


func spawn(lifetime: float) -> Target:
	if not _has_previous:
		return _try_spawn(EYE + Vector3.FORWARD * DEPTH, lifetime)

	var ray := EYE.direction_to(_last_position)
	var tangent := ray.cross(Vector3.UP).normalized()
	var angle := _random.randf_range(MIN_ANGLE, MAX_ANGLE)
	var phase := _random.randf_range(0.0, TAU)
	for index: int in DIRECTIONS:
		var bearing := phase + TAU * index / DIRECTIONS
		var direction := ray.rotated(tangent.rotated(ray, bearing), angle)
		var position := EYE + direction * (-DEPTH / direction.z)
		if PLAY_AREA.has_point(Vector2(position.x, position.y)):
			var target := _try_spawn(position, lifetime)
			if target != null:
				return target
	return null


func _try_spawn(position: Vector3, lifetime: float) -> Target:
	var target := _pool.spawn(position, lifetime)
	if target != null:
		_has_previous = true
		_last_position = position
	return target
