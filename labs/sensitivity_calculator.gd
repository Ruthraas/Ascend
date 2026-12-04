extends RefCounted

const Profile = preload("res://games/game_profile.gd")
const CM_PER_INCH: float = 2.54
const MAX_EXACT_DPI: int = 9_007_199_254_740_991


static func edpi(sensitivity: float, dpi: float) -> float:
	if not _positive(sensitivity) or not _positive(dpi) or dpi > MAX_EXACT_DPI or dpi != floorf(dpi):
		return NAN
	return _finite_positive(sensitivity * dpi)


static func centimeters_per_turn(sensitivity: float, dpi: float, profile: Profile) -> float:
	var yaw := _yaw(profile)
	return _finite_positive(360.0 * CM_PER_INCH / (edpi(sensitivity, dpi) * yaw))


static func convert(sensitivity: float, dpi: float, source: Profile, target_dpi: float, target: Profile) -> float:
	var distance := centimeters_per_turn(sensitivity, dpi, source)
	var target_yaw := _yaw(target)
	var counts := edpi(1.0, target_dpi)
	return _finite_positive(360.0 * CM_PER_INCH / (distance * counts * target_yaw))


static func _yaw(profile: Profile) -> float:
	if profile == null:
		return NAN
	return _finite_positive(profile.yaw_degrees_per_count)


static func _positive(value: float) -> bool:
	return is_finite(value) and value > 0.0


static func _finite_positive(value: float) -> float:
	return value if _positive(value) else NAN
