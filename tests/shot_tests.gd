extends RefCounted

const PREVIEW: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")
const ShotEmitter = preload("res://training/aim/player/shot_emitter.gd")


static func verify(tree: SceneTree, directory: String) -> bool:
	var preview := PREVIEW.instantiate()
	preview.settings_directory = directory
	tree.root.add_child(preview)
	var emitter := preview.get_node("SpawnPoints/Start/Player/ShotEmitter") as ShotEmitter
	var ignored := _add_block(preview, &"IgnoredPlayerLayer", 2, 4.0)
	var camera := emitter.camera
	var feedback := preview.get_node("Controls/ShotFeedback") as Label
	var results: Array[ShotEmitter.ShotResult] = []
	emitter.shot_resolved.connect(func(result: ShotEmitter.ShotResult) -> void: results.append(result))
	await tree.physics_frame
	await tree.physics_frame

	var pressed := _fire_event(true)
	var released := _fire_event(false)
	var accepted := emitter.process_trigger(pressed)
	var duplicate := emitter.process_trigger(pressed)
	camera.rotation_degrees.y = 90.0
	await tree.physics_frame
	await tree.physics_frame
	if not accepted or duplicate or results.size() != 1:
		printerr("One held trigger should resolve exactly once.")
		preview.queue_free()
		return false
	var hit := results[0]
	var passed := hit.outcome == ShotEmitter.Outcome.HIT and hit.collider == preview.get_node("TargetPool/TrainingTarget1")
	passed = passed and feedback.text == "ARENA_SHOT_HIT"
	passed = passed and absf(hit.origin.distance_to(hit.end_position) - 14.4) < 0.002
	camera.rotation_degrees.y = 0.0
	emitter.process_trigger(released)

	var wall := _add_block(preview, &"RayOccluder", 1, 2.0)
	await tree.physics_frame
	await tree.physics_frame
	passed = emitter.process_trigger(pressed) and passed
	emitter.process_trigger(released)
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and results.size() == 2
	if results.size() == 2:
		passed = passed and results.back().outcome == ShotEmitter.Outcome.BLOCKED
		passed = passed and results.back().collider == wall and feedback.text == "ARENA_SHOT_BLOCKED"

	emitter.shot_range = 5.0
	passed = emitter.process_trigger(pressed) and passed
	emitter.process_trigger(released)
	passed = emitter.process_trigger(pressed) and passed
	emitter.process_trigger(released)
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and results.size() == 4
	if results.size() == 4:
		for result: ShotEmitter.ShotResult in results.slice(2):
			passed = passed and result.outcome == ShotEmitter.Outcome.MISS and result.collider == null
			passed = passed and absf(result.origin.distance_to(result.end_position) - 5.0) < 0.002
		passed = passed and feedback.text == "ARENA_SHOT_MISS"

	passed = emitter.process_trigger(pressed) and passed
	camera.mouse_released.emit()
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and results.size() == 4
	preview.resume_session()
	passed = emitter.process_trigger(pressed) and passed
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and results.size() == 5 and is_instance_valid(ignored)

	if not passed:
		printerr("Unexpected simulated shot result, range, occlusion, feedback or capture reset.")
	preview.queue_free()
	return passed


static func _fire_event(pressed: bool) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = &"fire"
	event.pressed = pressed
	return event


static func _add_block(arena: Node3D, name: StringName, layer: int, z: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = Vector3(0, 1.65, z)
	var box := BoxShape3D.new()
	box.size = Vector3(2, 2, 1)
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	arena.add_child(body)
	return body
