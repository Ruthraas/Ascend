extends RefCounted

const Metrics = preload("res://analytics/aim_session_metrics.gd")
const Emitter = preload("res://training/aim/player/shot_emitter.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const TARGET_SCENE: PackedScene = preload("res://training/aim/targets/training_target.tscn")
const PREVIEW: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")

class FakeClock:
	var time_usec: int = 5_000_000

	func read() -> int:
		return time_usec


static func verify_replay(tree: SceneTree) -> bool:
	var metrics := Metrics.new()
	var empty := metrics.summary()
	var passed: bool = empty.shots == 0 and empty.hits == 0 and empty.misses == 0 and empty.accuracy_percent == 0.0
	passed = passed and empty.average_reaction_usec == null and empty.average_angular_error_degrees == null
	var target := TARGET_SCENE.instantiate() as Target
	tree.root.add_child(target)
	var center := Vector3(0, 0, -10)
	target.activate(center, 3.0)
	var hit := _result(0.0, Emitter.Outcome.HIT, target)
	var blocked := _result(10.0, Emitter.Outcome.BLOCKED, null)
	var empty_miss := _result(0.0, Emitter.Outcome.MISS, null)
	metrics.capture(hit.request, 220_000, target, 100_000)
	metrics.capture(blocked.request, 300_000, target, 100_000)
	metrics.capture(empty_miss.request, 310_000, null, -1)
	target.position = Vector3(8, 0, -10)
	passed = metrics.record(hit) and passed
	passed = (not metrics.record(hit)) and passed
	passed = metrics.record(blocked) and passed
	passed = metrics.record(empty_miss) and passed

	target.position = center
	var recycled := _result(0.0, Emitter.Outcome.HIT, target)
	metrics.capture(recycled.request, 400_000, target, 100_000)
	target.deactivate()
	target.activate(center, 3.0)
	passed = metrics.record(recycled) and passed
	var records := metrics.events()
	var summary := metrics.summary()
	passed = passed and records.size() == 4
	passed = passed and records[0].timestamp_usec == 220_000 and records[0].reaction_usec == 120_000
	passed = passed and records[1].timestamp_usec == 300_000 and records[1].reaction_usec == null
	passed = passed and absf(records[1].angular_error_degrees - 10.0) < 0.0001
	passed = passed and records[2].angular_error_degrees == null and records[3].reaction_usec == null
	passed = passed and summary.shots == 4 and summary.hits == 2 and summary.misses == 2
	passed = passed and summary.accuracy_percent == 50.0 and summary.average_reaction_usec == 120_000
	passed = passed and absf(summary.average_angular_error_degrees - 10.0 / 3.0) < 0.0001
	metrics.reset()
	passed = passed and metrics.events().is_empty() and metrics.summary() == empty
	var first_hit := _result(0.0, Emitter.Outcome.HIT, target)
	var miss := _result(2.0, Emitter.Outcome.MISS, null)
	var follow_up := _result(0.0, Emitter.Outcome.HIT, target)
	metrics.capture(first_hit.request, 200_000, target, 100_000)
	metrics.record(first_hit)
	metrics.capture(miss.request, 250_000, target, 100_000)
	metrics.record(miss)
	metrics.capture(follow_up.request, 400_000, target, 100_000)
	metrics.record(follow_up)
	var updated := metrics.summary()
	passed = passed and updated.reaction_stddev_usec == 100_000.0
	passed = passed and absf(updated.average_microadjust_degrees - 2.0) < 0.0001
	target.queue_free()
	return passed


static func verify_preview(tree: SceneTree, directory: String) -> bool:
	var clock := FakeClock.new()
	var preview := PREVIEW.instantiate()
	preview.session_time_source = clock.read
	preview.settings_directory = directory
	tree.root.add_child(preview)
	await tree.physics_frame
	await tree.physics_frame

	var fire := InputEventAction.new()
	fire.action = &"fire"
	fire.pressed = true
	clock.time_usec += 100_000
	preview.pause_session()
	clock.time_usec += 3_000_000
	preview.resume_session()
	clock.time_usec += 100_000
	var passed: bool = preview.shooter.process_trigger(fire)
	clock.time_usec += 50_000
	await tree.physics_frame
	await tree.physics_frame

	var events: Array[Dictionary] = preview.aim_metrics.events()
	passed = passed and events.size() == 1 and events[0].timestamp_usec == 200_000 and events[0].reaction_usec == 200_000
	passed = passed and preview.shot_counts.text == preview.tr(&"AIM_SHOT_COUNTS") % [1, 0]
	passed = passed and "200.0 ms" in preview.reaction_readout.text

	fire.pressed = false
	preview.shooter.process_trigger(fire)
	fire.pressed = true
	preview.shooter.process_trigger(fire)
	preview.restart_session()
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and preview.aim_metrics.events().is_empty()
	passed = passed and preview.shot_counts.text == preview.tr(&"AIM_SHOT_COUNTS") % [0, 0]
	preview.queue_free()
	await tree.process_frame
	return passed


static func _result(yaw_degrees: float, outcome: Emitter.Outcome, collider: CollisionObject3D) -> Emitter.ShotResult:
	var request := Emitter.ShotRequest.new()
	request.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), Vector3.ZERO)
	var result := Emitter.ShotResult.new()
	result.request = request
	result.outcome = outcome
	result.collider = collider
	return result
