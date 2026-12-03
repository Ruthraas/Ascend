extends RefCounted

const ARENA: PackedScene = preload("res://training/aim/arena/training_arena.tscn")
const PREVIEW: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")
const Board = preload("res://training/classic/gridshot_board.gd")
const Config = preload("res://training/classic/classic_session_config.gd")
const Pool = preload("res://training/aim/targets/target_pool.gd")
const Target = preload("res://training/aim/targets/training_target.gd")


static func verify_full_grid(tree: SceneTree) -> bool:
	var arena := ARENA.instantiate() as Node3D
	tree.root.add_child(arena)
	var pool := Pool.new()
	pool.capacity = Board.MAX_CELL_COUNT
	arena.add_child(pool)
	var board := Board.new(pool, 731, Board.MAX_CELL_COUNT)
	await tree.physics_frame
	await tree.physics_frame
	board.fill(3.0, 10)
	var cells := board.active_cells()
	var positions := _active_positions(pool)
	var passed := cells.size() == Board.MAX_CELL_COUNT and positions.size() == Board.MAX_CELL_COUNT
	for index: int in Board.MAX_CELL_COUNT:
		passed = passed and cells.has(index) and positions.has(Board.cell_position(index))
	board.fill(3.0, 20)
	passed = passed and _active_positions(pool) == positions

	var released := pool.get_child(0) as Target
	var original_position := released.position
	passed = pool.release(released) and passed
	passed = passed and board.active_cells().size() == Board.MAX_CELL_COUNT - 1
	board.fill(3.0, 30)
	passed = passed and released.is_active() and released.position == original_position
	passed = passed and board.active_cells().size() == Board.MAX_CELL_COUNT

	board.reset()
	passed = passed and board.active_cells().is_empty() and _active_positions(pool).is_empty()
	board.fill(3.0, 10)
	passed = passed and _active_positions(pool) == positions
	board.reset()
	var blocker := StaticBody3D.new()
	blocker.position = Board.cell_position(4)
	var mesh := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	mesh.shape = box
	blocker.add_child(mesh)
	arena.add_child(blocker)
	await tree.physics_frame
	await tree.physics_frame
	board.fill(3.0, 20)
	passed = passed and board.active_cells().size() == Board.MAX_CELL_COUNT - 1 and not board.active_cells().has(4)
	arena.queue_free()
	await tree.process_frame
	return passed


static func verify_session(tree: SceneTree, directory: String) -> bool:
	var preview := PREVIEW.instantiate()
	preview.settings_directory = directory
	preview.classic_config = Config.create(30, Config.Difficulty.NORMAL, Config.Exercise.GRIDSHOT, 194)
	tree.root.add_child(preview)
	await tree.physics_frame
	await tree.physics_frame
	await tree.physics_frame
	var pool: Pool = preview.target_pool
	var before := _active_positions(pool)
	var passed := before.size() == Board.DEFAULT_ACTIVE_COUNT and _distinct(before)
	var first := pool.get_child(0) as Target
	var previous_activation := first.activation_id
	var lens: Camera3D = preview.shooter.lens
	var aim := (first.global_position - lens.global_position).normalized()
	preview.camera.rotation.y = atan2(-aim.x, -aim.z)
	preview.camera.pitch.rotation.x = asin(aim.y)
	var fire := InputEventAction.new()
	fire.action = &"fire"
	fire.pressed = true
	passed = preview.shooter.process_trigger(fire) and passed
	await tree.physics_frame
	await tree.physics_frame
	await tree.physics_frame
	var records: Array[Dictionary] = preview.aim_metrics.events()
	passed = passed and records.size() == 1 and records[0].reaction_usec != null
	passed = passed and preview.aim_metrics.summary().hits == 1
	passed = passed and first.is_active() and first.activation_id == previous_activation + 1
	passed = passed and _active_positions(pool).size() == Board.DEFAULT_ACTIVE_COUNT and _distinct(_active_positions(pool))

	preview.restart_session()
	await tree.physics_frame
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and _active_positions(pool) == before and preview.aim_metrics.events().is_empty()
	preview.session.finish()
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and _active_positions(pool).is_empty() and not preview.shooter.process_trigger(fire)
	passed = passed and pool.get_child_count() == Board.DEFAULT_ACTIVE_COUNT
	if not passed:
		printerr("Gridshot failed to seed, replenish, score or stop the session.")
	preview.queue_free()
	return passed


static func _active_positions(pool: Pool) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for target: Target in pool.get_children():
		if target.is_active():
			positions.append(target.position)
	return positions


static func _distinct(positions: Array[Vector3]) -> bool:
	var seen: Dictionary[Vector3, bool] = {}
	for position: Vector3 in positions:
		if seen.has(position):
			return false
		seen[position] = true
	return true
