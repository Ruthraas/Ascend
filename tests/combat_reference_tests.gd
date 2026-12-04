extends RefCounted

const Arena = preload("res://training/combat/combat_arena.gd")
const Tracking = preload("res://training/classic/tracking_run.gd")
const Config = preload("res://training/classic/classic_session_config.gd")


static func verify_reference() -> bool:
	var reference := Tracking.new(Config.Difficulty.NORMAL)
	reference.vertical_amplitude = 0.0
	var start := reference.position_at(0)
	var end := reference.position_at(1_000_000)
	var eye := Vector3(0, Arena.HEAD_HEIGHT, 9)
	var pose := Transform3D(Basis.looking_at(end - eye), eye)
	var moved := Transform3D(Basis.looking_at((end - eye).rotated(Vector3.UP, deg_to_rad(10.0))), eye)
	return start.x != end.x and is_equal_approx(end.y, Arena.HEAD_HEIGHT) and Arena.reference_angle(pose, end) < 0.001 and is_equal_approx(Arena.reference_angle(moved, end), 10.0)
