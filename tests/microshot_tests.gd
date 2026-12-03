extends RefCounted

const PREVIEW: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")
const Config = preload("res://training/classic/classic_session_config.gd")
const Pattern = preload("res://training/classic/microshot_pattern.gd")
const Target = preload("res://training/aim/targets/training_target.gd")


static func verify_pattern(tree: SceneTree, directory: String) -> bool:
	var preview := PREVIEW.instantiate()
	preview.settings_directory = directory
	preview.classic_config = Config.create(30, Config.Difficulty.NORMAL, Config.Exercise.MICROSHOT, 462)
	tree.root.add_child(preview)
	await tree.physics_frame
	await tree.physics_frame

	var active := preview.target_pool.get_child(0) as Target
	var pattern := Pattern.new(preview.target_pool, 462)
	var passed := active.is_active() and active.position.is_equal_approx(Pattern.EYE + Vector3.FORWARD * Pattern.DEPTH)
	preview.pause_session()
	preview.target_pool.clear()
	var first := _sequence(pattern, preview.target_pool)
	pattern.reset()
	var second := _sequence(pattern, preview.target_pool)
	passed = passed and first.size() == 128 and first == second
	var approached_edge := false
	for index: int in first.size():
		var position := first[index]
		passed = passed and Pattern.PLAY_AREA.has_point(Vector2(position.x, position.y))
		passed = passed and is_equal_approx(position.z, -Pattern.DEPTH)
		approached_edge = approached_edge or absf(position.x) > 0.75 or position.y < 1.05 or position.y > 2.25
		if index > 0:
			var angle := Pattern.EYE.direction_to(first[index - 1]).angle_to(Pattern.EYE.direction_to(position))
			passed = passed and angle >= Pattern.MIN_ANGLE - 0.00001 and angle <= Pattern.MAX_ANGLE + 0.00001
	preview.restart_session()
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and not first.is_empty() and active.is_active() and active.position == first[0]
	preview.session.finish()
	passed = passed and not active.is_active()
	preview.queue_free()
	await tree.process_frame
	return passed and approached_edge


static func _sequence(pattern: Pattern, pool: Node) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for index: int in 128:
		var target := pattern.spawn(3.0)
		if target == null:
			break
		positions.append(target.position)
		pool.release(target)
	return positions
