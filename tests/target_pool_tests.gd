extends RefCounted

const ARENA: PackedScene = preload("res://training/aim/arena/training_arena.tscn")
const PREVIEW: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")
const Pool = preload("res://training/aim/targets/target_pool.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const ShotEmitter = preload("res://training/aim/player/shot_emitter.gd")
const CENTER: Vector3 = Vector3(0, 1.65, -6)


static func verify_pool(tree: SceneTree) -> bool:
	var arena := ARENA.instantiate() as Node3D
	tree.root.add_child(arena)
	var pool := Pool.new()
	pool.capacity = 2
	arena.add_child(pool)

	var obstacle := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2, 2, 1)
	shape.shape = box
	obstacle.add_child(shape)
	obstacle.position = Vector3(4, 1.65, -3)
	arena.add_child(obstacle)
	await tree.physics_frame
	await tree.physics_frame

	var passed := pool.spawn(Vector3(9.8, 1.65, -6), 1.0) == null
	passed = (pool.spawn(Vector3(0, 0.2, -6), 1.0) == null) and passed
	passed = (pool.spawn(Vector3(NAN, 0, 0), 1.0) == null) and passed
	passed = (pool.spawn(CENTER, 0.0) == null) and passed
	passed = (pool.spawn(obstacle.position, 1.0) == null) and passed

	var first := pool.spawn(CENTER, 0.15)
	if first == null:
		printerr("Could not activate the first target.")
		arena.queue_free()
		return false
	passed = (pool.spawn(CENTER + Vector3(0.5, 0, 0), 1.0) == null) and passed
	var second := pool.spawn(CENTER + Vector3(-3, 0, 0), 1.0)
	passed = (second != null and pool.spawn(CENTER + Vector3(3, 0, 0), 1.0) == null) and passed
	await tree.physics_frame
	await tree.physics_frame
	passed = (_hit_target(arena) == first and first.visible and first.is_active()) and passed

	for frame: int in int(ceil(0.18 * Engine.physics_ticks_per_second)):
		await tree.physics_frame
	passed = (not first.is_active() and not first.visible and _hit_target(arena) == null) and passed
	if second != null:
		passed = pool.release(second) and passed

	for cycle: int in 12:
		var reused := pool.spawn(CENTER, 1.0)
		if reused != first:
			printerr("Target instance was not reused at cycle ", cycle)
			passed = false
			break
		await tree.physics_frame
		await tree.physics_frame
		passed = (_hit_target(arena) == first) and passed
		passed = pool.release(first) and passed
		passed = (not pool.release(first)) and passed
		await tree.physics_frame
		await tree.physics_frame
		passed = (_hit_target(arena) == null) and passed

	passed = (pool.get_child_count() == 2) and passed
	if not passed:
		printerr("Unexpected target position, expiration, collision or pool capacity.")
	arena.queue_free()
	return passed


static func verify_preview(tree: SceneTree, directory: String) -> bool:
	var preview := PREVIEW.instantiate()
	preview.settings_directory = directory
	tree.root.add_child(preview)
	var emitter := preview.get_node("SpawnPoints/Start/Player/ShotEmitter") as ShotEmitter
	var target := preview.get_node("TargetPool/TrainingTarget1") as Target
	var results: Array[ShotEmitter.ShotResult] = []
	emitter.shot_resolved.connect(func(result: ShotEmitter.ShotResult) -> void: results.append(result))
	await tree.physics_frame
	await tree.physics_frame
	await tree.physics_frame

	var press := InputEventAction.new()
	press.action = &"fire"
	press.pressed = true
	var release := press.duplicate() as InputEventAction
	release.pressed = false
	emitter.process_trigger(press)
	emitter.process_trigger(release)
	emitter.process_trigger(press)
	emitter.process_trigger(release)
	await tree.physics_frame
	await tree.physics_frame

	var passed := results.size() == 2 and not target.is_active()
	passed = passed and results[0].outcome == ShotEmitter.Outcome.HIT
	passed = passed and results[1].outcome != ShotEmitter.Outcome.HIT
	for frame: int in int(ceil(0.45 * Engine.physics_ticks_per_second)):
		await tree.physics_frame
	passed = passed and target.is_active() and target.position.is_equal_approx(Vector3(-4.5, 1.9, -8))
	if not passed:
		printerr("Preview must retire a hit target and reuse it. Results: ", results.map(func(shot: ShotEmitter.ShotResult) -> int: return shot.outcome), " active: ", target.is_active(), " position: ", target.position)
	preview.queue_free()
	return passed


static func _hit_target(arena: Node3D) -> Variant:
	var ray := PhysicsRayQueryParameters3D.create(CENTER + Vector3.BACK * 3.0, CENTER, Target.COLLISION_LAYER)
	ray.collide_with_areas = true
	return arena.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")
