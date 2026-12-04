extends Node3D

const Target = preload("res://training/aim/targets/training_target.gd")
const TARGET_SCENE: PackedScene = preload("res://training/aim/targets/training_target.tscn")
const SPAWN_MASK: int = (1 << 0) | (1 << 1) | Target.COLLISION_LAYER

@export_range(1, 64, 1) var capacity: int = 4
@export var spawn_bounds: AABB = AABB(Vector3(-10, 0, -14), Vector3(20, 4.5, 28))

@export_range(0.12, 0.75, 0.01) var target_radius: float = 0.6

var _targets: Array[Target] = []
var _query := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	_query.collision_mask = SPAWN_MASK
	_query.collide_with_areas = true
	var target_ids: Array[RID] = []
	for index: int in clampi(capacity, 1, 64):
		var target := TARGET_SCENE.instantiate() as Target
		target.name = "TrainingTarget%d" % (index + 1)
		add_child(target)
		target.configure_radius(target_radius)
		_targets.append(target)
		target_ids.append(target.get_rid())
	_query.exclude = target_ids
	_query.shape = _targets[0].sphere


func _physics_process(delta: float) -> void:
	for target: Target in _targets:
		if target.is_active():
			target.remaining_time -= delta
			if target.remaining_time <= 0.0:
				target.deactivate()


func spawn(local_position: Vector3, lifetime: float) -> Target:
	if _targets.is_empty() or not local_position.is_finite() or not is_finite(lifetime) or lifetime <= 0.0:
		return null
	var radius := _targets[0].sphere.radius
	if not spawn_bounds.grow(-radius).has_point(local_position):
		return null

	var diameter_squared := 4.0 * radius * radius
	var available: Target
	for target: Target in _targets:
		if target.is_active():
			if target.position.distance_squared_to(local_position) < diameter_squared:
				return null
		elif available == null:
			available = target
	if available == null:
		return null

	_query.transform = global_transform * Transform3D(Basis.IDENTITY, local_position)
	if not get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty():
		return null
	available.activate(local_position, lifetime)
	return available


func release(target: Target) -> bool:
	if not _targets.has(target) or not target.is_active():
		return false
	target.deactivate()
	return true


func clear() -> void:
	for target: Target in _targets:
		if target.is_active():
			target.deactivate()
