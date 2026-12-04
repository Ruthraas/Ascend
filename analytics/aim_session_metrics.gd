extends RefCounted

const SensitivityAnalysis = preload("res://labs/sensitivity_analysis.gd")
const Emitter = preload("res://training/aim/player/shot_emitter.gd")
const Target = preload("res://training/aim/targets/training_target.gd")

class Observation:
	var timestamp_usec: int
	var target_id: int = 0
	var activation_id: int = 0
	var target_appeared_usec: int = -1
	var angular_error_degrees: Variant = null
	var signed_error_degrees: Variant = null

var _pending: Dictionary[int, Observation] = {}
var _events: Array[Dictionary] = []
var _hits: int = 0
var _reaction_total_usec: int = 0
var _reaction_count: int = 0
var _angular_total_degrees: float = 0.0
var _angular_count: int = 0
var _reaction_mean_usec: float = 0.0
var _reaction_squared_deviations: float = 0.0
var _microadjust_total_degrees: float = 0.0
var _microadjust_count: int = 0
var _previous_miss: Observation
var _previous_direction: Vector3


func capture(request: Emitter.ShotRequest, at_usec: int, target: Target, appeared_usec: int, starting_aim: Vector3 = Vector3.ZERO) -> void:
	var observation := Observation.new()
	observation.timestamp_usec = at_usec
	if is_instance_valid(target) and target.is_active():
		observation.target_id = target.get_instance_id()
		observation.activation_id = target.activation_id
		observation.target_appeared_usec = appeared_usec
		var direction := -request.pose.basis.z
		var to_center := target.global_position - request.pose.origin
		if not direction.is_zero_approx() and not to_center.is_zero_approx():
			observation.angular_error_degrees = rad_to_deg(direction.angle_to(to_center))
			if not starting_aim.is_zero_approx():
				observation.signed_error_degrees = SensitivityAnalysis.signed_error(starting_aim, direction, to_center)
	_pending[request.get_instance_id()] = observation


func record(result: Emitter.ShotResult) -> bool:
	if result.request == null:
		return false
	var id := result.request.get_instance_id()
	if not _pending.has(id):
		return false
	var observation: Observation = _pending[id]
	_pending.erase(id)

	var reaction_usec: Variant = null
	if result.outcome == Emitter.Outcome.HIT:
		_hits += 1
		var target := result.collider as Target
		if target != null and target.get_instance_id() == observation.target_id and target.activation_id == observation.activation_id:
			if observation.target_appeared_usec >= 0 and observation.target_appeared_usec <= observation.timestamp_usec:
				reaction_usec = observation.timestamp_usec - observation.target_appeared_usec
				_reaction_total_usec += int(reaction_usec)
				_reaction_count += 1
				var deviation := float(reaction_usec) - _reaction_mean_usec
				_reaction_mean_usec += deviation / _reaction_count
				_reaction_squared_deviations += deviation * (float(reaction_usec) - _reaction_mean_usec)

	if observation.angular_error_degrees != null:
		_angular_total_degrees += float(observation.angular_error_degrees)
		_angular_count += 1
	_record_microadjust(observation, -result.request.pose.basis.z, result.outcome)
	_events.append({
		"timestamp_usec": observation.timestamp_usec,
		"outcome": result.outcome,
		"reaction_usec": reaction_usec,
		"angular_error_degrees": observation.angular_error_degrees,
		"signed_error_degrees": observation.signed_error_degrees,
	})
	return true


func _record_microadjust(observation: Observation, direction: Vector3, outcome: Emitter.Outcome) -> void:
	if _previous_miss != null and observation.target_id != 0 and observation.target_id == _previous_miss.target_id and observation.activation_id == _previous_miss.activation_id:
		var angle := rad_to_deg(_previous_direction.angle_to(direction))
		if angle > 0.0 and angle <= 3.0:
			_microadjust_count += 1
			_microadjust_total_degrees += angle
	_previous_miss = observation if outcome != Emitter.Outcome.HIT else null
	_previous_direction = direction


func summary() -> Dictionary:
	var shots := _events.size()
	return {
		"shots": shots,
		"hits": _hits,
		"misses": shots - _hits,
		"accuracy_percent": 100.0 * _hits / shots if shots > 0 else 0.0,
		"average_reaction_usec": float(_reaction_total_usec) / _reaction_count if _reaction_count > 0 else null,
		"reaction_stddev_usec": sqrt(maxf(0.0, _reaction_squared_deviations / _reaction_count)) if _reaction_count > 1 else null,
		"average_microadjust_degrees": _microadjust_total_degrees / _microadjust_count if _microadjust_count > 0 else null,
		"average_angular_error_degrees": _angular_total_degrees / _angular_count if _angular_count > 0 else null,
	}


func events() -> Array[Dictionary]:
	return _events.duplicate(true)


func clear_pending() -> void:
	_pending.clear()
	_previous_miss = null


func reset() -> void:
	clear_pending()
	_events.clear()
	_hits = 0
	_reaction_total_usec = 0
	_reaction_count = 0
	_angular_total_degrees = 0.0
	_angular_count = 0
	_reaction_mean_usec = 0.0
	_reaction_squared_deviations = 0.0
	_microadjust_total_degrees = 0.0
	_microadjust_count = 0
