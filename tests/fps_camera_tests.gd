extends RefCounted

const Profile = preload("res://games/game_profile.gd")
const GameSettings = preload("res://storage/game_settings_store.gd")
const PREVIEW: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")
const CAMERA: PackedScene = preload("res://training/aim/camera/fps_camera.tscn")
const BATCH_SIZES: Dictionary[int, int] = {30: 3, 60: 2, 144: 1}
const DELTAS: Array[Vector2] = [
	Vector2(120, -40),
	Vector2(-25, 20),
	Vector2(15, -4000),
	Vector2(-25, 60),
	Vector2(10, 8000),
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
	var profile := Profile.load_profile()
	if profile == null:
		camera.queue_free()
		return false
	var preferences := profile.default_preferences.duplicate()
	preferences.dpi = 1600 if fps == 60 else 800
	if camera.apply_profile(profile, preferences) != OK:
		camera.queue_free()
		return false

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

	passed = passed and _angle_matches(camera.rotation_degrees.y, -2.826384)
	passed = passed and _angle_matches(pitch.rotation_degrees.x, -87.32096)

	var wrap_event := InputEventMouseMotion.new()
	wrap_event.screen_relative = Vector2(16000, 0)
	camera.apply_mouse_motion(wrap_event)
	passed = passed and _angle_matches(camera.rotation_degrees.y, -90.570384)
	passed = passed and _angle_matches(pitch.rotation_degrees.x, -87.32096)
	if not passed:
		printerr("Unexpected FPS camera replay at ", fps, " FPS.")
	camera.queue_free()
	return passed


static func _angle_matches(actual: float, expected: float) -> bool:
	return absf(actual - expected) <= ANGULAR_TOLERANCE_DEGREES

static func verify_profile_preview(tree: SceneTree, directory: String) -> bool:
	var profile := Profile.load_profile()
	if profile == null:
		return false
	var store := profile.settings_store(directory)
	if store.save_settings({"sensitivity": 0.55, "dpi": 1600, "horizontal_fov_degrees": 95.0}) != OK:
		return false

	var view := SubViewport.new()
	view.size = Vector2i(960, 540)
	tree.root.add_child(view)
	var preview := PREVIEW.instantiate()
	preview.settings_directory = directory
	view.add_child(preview)
	await tree.process_frame
	var rig := preview.get_node("SpawnPoints/Start/Player/FPSCamera")
	var lens := rig.get_node("Pitch/Camera") as Camera3D
	var passed := absf(rig.degrees_per_count - 0.038478) <= 0.000000001
	passed = passed and lens.keep_aspect == Camera3D.KEEP_WIDTH and lens.fov == 95.0
	for size: Vector2i in [Vector2i(960, 540), Vector2i(640, 480), Vector2i(1400, 600)]:
		view.size = size
		await tree.process_frame
		var left := lens.project_local_ray_normal(Vector2(0, size.y / 2.0))
		var right := lens.project_local_ray_normal(Vector2(size.x, size.y / 2.0))
		var actual := rad_to_deg(left.angle_to(right))
		if absf(actual - 95.0) > 0.001:
			printerr("Expected 95° horizontal FOV at ", size, ", got ", actual)
			passed = false

	var preferences := store.load_settings()
	for accepted: float in [1.0, 179.0]:
		preferences.horizontal_fov_degrees = accepted
		passed = (rig.apply_profile(profile, preferences) == OK and lens.fov == accepted) and passed
	for rejected: float in [0.0, 0.1, 179.9, 180.0, NAN, INF]:
		preferences.horizontal_fov_degrees = rejected
		passed = (rig.apply_profile(profile, preferences) == ERR_INVALID_PARAMETER and lens.fov == 179.0) and passed

	preferences.horizontal_fov_degrees = 95.0
	for coefficient: float in [0.0, -0.06996, NAN, INF]:
		profile.yaw_degrees_per_count = coefficient
		passed = (rig.apply_profile(profile, preferences) == ERR_INVALID_PARAMETER and lens.fov == 179.0) and passed

	view.queue_free()
	return passed


static func verify_legacy_fov(directory: String) -> bool:
	var profile := Profile.load_profile()
	if profile == null:
		return false
	var path := directory.path_join("legacy-aim.json")
	for previous_fov: float in [0.1, 179.9]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
		var preferences := {"sensitivity": 0.33, "dpi": 1200, "horizontal_fov_degrees": previous_fov}
		var written := file.store_string(JSON.stringify({"version": 1, "preferences": preferences}))
		file.close()
		if not written:
			return false
		var restored := GameSettings.new(path, profile.default_preferences).load_settings()
		if restored.sensitivity != 0.33 or restored.dpi != 1200:
			return false
		if restored.horizontal_fov_degrees != clampf(previous_fov, 1.0, 179.0):
			return false
	return true
