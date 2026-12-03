extends RefCounted

const ARENA: PackedScene = preload("res://training/aim/arena/training_arena.tscn")
const BOUNDARY_TESTS: Dictionary[StringName, Vector3] = {
	&"WestWall": Vector3.LEFT * 30.0,
	&"EastWall": Vector3.RIGHT * 30.0,
	&"NorthWall": Vector3.FORWARD * 35.0,
	&"SouthWall": Vector3.BACK * 35.0,
	&"Floor": Vector3.DOWN * 6.0,
	&"Ceiling": Vector3.UP * 6.0,
}


static func verify(tree: SceneTree) -> bool:
	var arena := ARENA.instantiate() as Node3D
	tree.root.add_child(arena)
	var starts := arena.get_node("SpawnPoints") as Node3D
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	var collision_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collision_shape.shape = capsule
	body.add_child(collision_shape)
	arena.add_child(body)
	await tree.physics_frame
	await tree.physics_frame

	var passed := starts.get_child_count() == 2
	for spawn: Node3D in starts.get_children():
		var position := spawn.global_position + Vector3.UP * 0.95
		var origin := Transform3D(Basis.IDENTITY, position)
		if body.test_move(origin, Vector3.FORWARD * 5.0):
			printerr("Arena entry lane blocked: ", spawn.name)
			passed = false
		for boundary: StringName in BOUNDARY_TESTS:
			var collision := KinematicCollision3D.new()
			if not body.test_move(origin, BOUNDARY_TESTS[boundary], collision):
				printerr("Arena boundary missed from ", spawn.name, ": ", boundary)
				passed = false
				continue
			var blocker := collision.get_collider() as Node3D
			if blocker == null or blocker.name != boundary:
				printerr("Unexpected arena blocker from ", spawn.name, ": ", boundary)
				passed = false

	arena.queue_free()
	return passed
