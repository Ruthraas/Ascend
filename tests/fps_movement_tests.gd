extends RefCounted

const ARENA: PackedScene = preload("res://training/aim/arena/training_arena.tscn")
const PLAYER: PackedScene = preload("res://training/aim/player/fps_player.tscn")
const TOLERANCE_METERS: float = 0.002


static func verify_replay(tree: SceneTree) -> bool:
	var previous_fps := Engine.max_fps
	var reference: Dictionary = {}
	var passed := true
	for fps: int in [30, 60, 144]:
		Engine.max_fps = fps
		var result := await _replay(tree)
		if not result.get("passed", false):
			printerr("Unexpected movement or collision at ", fps, " FPS: ", result)
			passed = false
		if reference.is_empty():
			reference = result
		elif not _same_positions(reference, result):
			printerr("Physics replay diverged at ", fps, " FPS: ", result)
			passed = false
	Engine.max_fps = previous_fps
	return passed


static func _replay(tree: SceneTree) -> Dictionary:
	var arena := ARENA.instantiate() as Node3D
	tree.root.add_child(arena)
	var obstacle := StaticBody3D.new()
	obstacle.name = "ReplayObstacle"
	var box := BoxShape3D.new()
	box.size = Vector3(2, 2, 1)
	var collision := CollisionShape3D.new()
	collision.shape = box
	obstacle.add_child(collision)
	obstacle.position = Vector3(0, 1, 6)
	arena.add_child(obstacle)

	var straight := _spawn(arena, Vector3(0, 0, 9))
	var diagonal := _spawn(arena, Vector3(-4, 0, 9))
	var delta := 1.0 / Engine.physics_ticks_per_second
	for tick: int in 3:
		await tree.physics_frame
		straight.step_movement(Vector2.ZERO, false, delta)
		diagonal.step_movement(Vector2.ZERO, false, delta)
	var straight_origin: Vector3 = straight.position
	var diagonal_origin: Vector3 = diagonal.position
	var walk_ticks := int(round(0.4 / delta))
	for tick: int in walk_ticks:
		await tree.physics_frame
		straight.step_movement(Vector2.UP, false, delta)
		diagonal.step_movement(Vector2(1, -1), false, delta)

	var straight_offset: Vector3 = straight.position - straight_origin
	var diagonal_offset: Vector3 = diagonal.position - diagonal_origin
	var expected: float = straight.move_speed * walk_ticks * delta
	var passed := absf(straight_offset.length() - expected) < TOLERANCE_METERS
	passed = passed and absf(diagonal_offset.length() - expected) < TOLERANCE_METERS
	passed = passed and diagonal_offset.x > 0.0 and diagonal_offset.z < 0.0

	for tick: int in 18:
		await tree.physics_frame
		straight.step_movement(Vector2.UP, false, delta)
	var blocked_position: Vector3 = straight.position
	passed = passed and absf(blocked_position.z - 6.85) < TOLERANCE_METERS and straight.is_on_wall()
	for tick: int in 12:
		await tree.physics_frame
		straight.step_movement(Vector2(1, -1), false, delta)
	var slide_position: Vector3 = straight.position
	passed = passed and slide_position.x > 0.5 and absf(slide_position.z - blocked_position.z) < TOLERANCE_METERS

	diagonal.camera.rotation_degrees.y = -90.0
	var yaw_origin: Vector3 = diagonal.position
	for tick: int in 5:
		await tree.physics_frame
		diagonal.step_movement(Vector2.UP, false, delta)
	var yaw_offset: Vector3 = diagonal.position - yaw_origin
	passed = passed and yaw_offset.x > 0.3 and absf(yaw_offset.z) < TOLERANCE_METERS

	arena.queue_free()
	return {
		"passed": passed,
		"straight": straight_offset,
		"diagonal": diagonal_offset,
		"blocked": blocked_position,
		"slide": slide_position,
	}


static func verify_jump(tree: SceneTree) -> bool:
	var arena := ARENA.instantiate() as Node3D
	tree.root.add_child(arena)
	var player := _spawn(arena, Vector3(0, 0, 9))
	var delta := 1.0 / Engine.physics_ticks_per_second
	for tick: int in 3:
		await tree.physics_frame
		player.step_movement(Vector2.ZERO, false, delta)
	if not player.is_on_floor():
		arena.queue_free()
		return false

	await tree.physics_frame
	player.step_movement(Vector2.ZERO, true, delta)
	var passed: bool = not player.is_on_floor()
	var top: float = player.position.y
	for tick: int in int(1.2 / delta):
		await tree.physics_frame
		player.step_movement(Vector2.ZERO, false, delta)
		top = maxf(top, player.position.y)
	passed = passed and top > 0.75 and player.is_on_floor() and absf(player.position.y) < TOLERANCE_METERS
	arena.queue_free()
	return passed


static func _spawn(arena: Node3D, position: Vector3) -> CharacterBody3D:
	var player := PLAYER.instantiate() as CharacterBody3D
	player.position = position
	arena.add_child(player)
	player.set_physics_process(false)
	return player


static func _same_positions(reference: Dictionary, result: Dictionary) -> bool:
	for key: String in ["straight", "diagonal", "blocked", "slide"]:
		var reference_position: Vector3 = reference[key]
		if reference_position.distance_to(result[key]) >= TOLERANCE_METERS:
			return false
	return true
