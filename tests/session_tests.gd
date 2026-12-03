extends RefCounted

const Session = preload("res://training/aim/session/session_clock.gd")
const PREVIEW: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")
const Emitter = preload("res://training/aim/player/shot_emitter.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const USEC_PER_SECOND: int = 1_000_000

class FakeClock:
	var now_usec: int = 10 * USEC_PER_SECOND

	func read() -> int:
		return now_usec


static func verify_clock() -> bool:
	var clock := FakeClock.new()
	var session := Session.new(clock.read)
	var endings: Array[int] = [0]
	session.finished.connect(func() -> void: endings[0] += 1)
	var passed := not session.restart() and not session.start(0)
	passed = session.start(2 * USEC_PER_SECOND) and passed
	clock.now_usec += 750_000
	passed = (session.remaining_usec() == 1_250_000 and session.pause()) and passed
	clock.now_usec += 8 * USEC_PER_SECOND
	session.update()
	passed = (session.remaining_usec() == 1_250_000 and session.state == Session.State.PAUSED) and passed
	passed = session.resume() and passed
	clock.now_usec += 1_249_999
	session.update()
	passed = (session.state == Session.State.RUNNING and session.remaining_usec() == 1) and passed
	clock.now_usec += 1
	session.update()
	session.update()
	passed = (session.state == Session.State.FINISHED and endings[0] == 1 and not session.finish()) and passed
	passed = session.restart() and passed
	clock.now_usec += 2 * USEC_PER_SECOND
	passed = (not session.pause() and session.state == Session.State.FINISHED and endings[0] == 2) and passed
	passed = session.restart() and passed
	clock.now_usec += 250_000
	passed = (session.finish() and session.elapsed_usec() == 250_000 and endings[0] == 3) and passed
	return passed


static func verify_preview(tree: SceneTree, directory: String) -> bool:
	var clock := FakeClock.new()
	var preview := PREVIEW.instantiate()
	preview.settings_directory = directory
	preview.session_time_source = clock.read
	preview.duration_seconds = 2
	tree.root.add_child(preview)
	var endings: Array[int] = [0]
	preview.session.finished.connect(func() -> void: endings[0] += 1)
	var results: Array[Emitter.ShotResult] = []
	preview.shooter.shot_resolved.connect(func(result: Emitter.ShotResult) -> void: results.append(result))
	await tree.physics_frame
	await tree.physics_frame

	var target := preview.target_pool.get_child(0) as Target
	var fired := InputEventAction.new()
	fired.action = &"fire"
	fired.pressed = true
	clock.now_usec += 600_000
	preview.pause_button.pressed.emit()
	var lifetime: float = target.remaining_time
	clock.now_usec += 8 * USEC_PER_SECOND
	await tree.physics_frame
	await tree.physics_frame
	var passed: bool = preview.session.state == Session.State.PAUSED and preview.session.remaining_usec() == 1_400_000
	passed = passed and target.is_active() and is_equal_approx(lifetime, target.remaining_time)
	passed = passed and not preview.shooter.process_trigger(fired)
	preview.pause_button.pressed.emit()

	clock.now_usec += 1_400_000
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and preview.session.state == Session.State.FINISHED and endings[0] == 1
	passed = passed and preview.clock_label.text == "00:00" and not target.is_active()

	var restart := preview.get_node("%SessionRestart") as Button
	for cycle: int in 6:
		restart.pressed.emit()
		await tree.physics_frame
		await tree.physics_frame
		passed = passed and target.is_active() and target.position.is_equal_approx(Vector3(0, 1.65, -6))
		passed = passed and preview.session.remaining_usec() == 2 * USEC_PER_SECOND
		passed = preview.shooter.process_trigger(fired) and passed
		preview.player.position.x = 1.0
		preview.camera.rotation_degrees.y = 25.0
		preview.shot_feedback.text = "ARENA_SHOT_HIT"
		restart.pressed.emit()
		passed = passed and not target.is_active()
		passed = passed and preview.player.position.is_zero_approx() and is_zero_approx(preview.camera.rotation.y)
		passed = passed and preview.shot_feedback.text.is_empty()
		await tree.physics_frame
		await tree.physics_frame
		passed = passed and results.is_empty() and target.is_active()

	preview.finish_button.pressed.emit()
	preview.finish_button.pressed.emit()
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and endings[0] == 2 and not target.is_active() and not preview.shooter.process_trigger(fired)
	preview.queue_free()
	return passed
