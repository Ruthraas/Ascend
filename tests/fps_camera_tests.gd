extends RefCounted

const CAMERA: PackedScene = preload("res://training/aim/camera/fps_camera.tscn")
const BATCH_SIZES: Dictionary[int, int] = {30: 3, 60: 2, 144: 1}
const DELTAS: Array[Vector2] = [
	Vector2(120, -40),
	Vector2(-25, 20),
	Vector2(15, -1200),
	Vector2(-25, 60),
	Vector2(10, 1800),
	Vector2(6, -60),
]
const ANGULAR_TOLERANCE_DEGREES: float = 0.0001


static func verify(tree: SceneTree) -> bool:
	var original_fps := Engine.max_fps
	var passed := true
	for fps: int in BATCH_SIZES:
		Engine.max_fps = fps
		if not await _replay(tree, fps, BATCH_SIZES[fps]):
			passed = false
	Engine.max_fps = original_fps
	return passed


static func _replay(tree: SceneTree, fps: int, batch_size: int) -> bool:
	var camera := CAMERA.instantiate()
	tree.root.add_child(camera)
	await tree.process_frame
	var pitch := camera.get_node("Pitch") as Node3D
	var passed := true
	for index: int in DELTAS.size():
		var event := InputEventMouseMotion.new()
		event.screen_relative = DELTAS[index]
		# A scaled viewport reports a different offset in relative.
		event.relative = DELTAS[index] * 0.5
		camera.apply_mouse_motion(event)
		if absf(pitch.rotation_degrees.x) > 89.0 + ANGULAR_TOLERANCE_DEGREES:
			passed = false
		if (index + 1) % batch_size == 0:
			await tree.process_frame

	passed = passed and _angle_matches(camera.rotation_degrees.y, -10.1)
	passed = passed and _angle_matches(pitch.rotation_degrees.x, -83.0)

	var wrap_event := InputEventMouseMotion.new()
	wrap_event.screen_relative = Vector2(4000, 0)
	camera.apply_mouse_motion(wrap_event)
	passed = passed and _angle_matches(camera.rotation_degrees.y, -50.1)
	passed = passed and _angle_matches(pitch.rotation_degrees.x, -83.0)
	if not passed:
		printerr("Unexpected FPS camera replay at ", fps, " FPS.")
	camera.queue_free()
	return passed


static func _angle_matches(actual: float, expected: float) -> bool:
	return absf(actual - expected) <= ANGULAR_TOLERANCE_DEGREES
