extends RefCounted

const Config = preload("res://training/classic/classic_session_config.gd")
const ANGULAR_SPEED: Dictionary[Config.Difficulty, float] = {
	Config.Difficulty.EASY: 1.0,
	Config.Difficulty.NORMAL: 1.6,
	Config.Difficulty.HARD: 2.3,
}

var vertical_amplitude: float = 0.65
var on_target_usec: int = 0
var _speed: float
var _last_sample_usec: int = 0
var _was_on_target: bool = false


func _init(difficulty: Config.Difficulty) -> void:
	_speed = ANGULAR_SPEED[difficulty]


func reset() -> void:
	on_target_usec = 0
	_last_sample_usec = 0
	_was_on_target = false


func position_at(elapsed_usec: int) -> Vector3:
	var phase := float(elapsed_usec) / 1_000_000.0 * _speed
	return Vector3(3.0 * sin(phase), 1.65 + vertical_amplitude * sin(2.0 * phase), -6.0)


func sample(elapsed_usec: int, on_target: bool) -> void:
	if elapsed_usec < _last_sample_usec:
		return
	if _was_on_target:
		on_target_usec += elapsed_usec - _last_sample_usec
	_last_sample_usec = elapsed_usec
	_was_on_target = on_target


static func aims_at(pose: Transform3D, center: Vector3, radius: float) -> bool:
	var offset := center - pose.origin
	var forward := -pose.basis.z.normalized()
	var distance := maxf(0.0, offset.dot(forward))
	return (offset - forward * distance).length_squared() <= radius * radius
