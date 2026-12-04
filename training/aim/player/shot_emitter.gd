extends Node

enum Outcome { MISS, BLOCKED, HIT }

class ShotRequest:
	var pose: Transform3D

class ShotResult:
	var request: ShotRequest
	var outcome: Outcome
	var origin: Vector3
	var end_position: Vector3
	var collider: CollisionObject3D

signal shot_requested(request: ShotRequest)
signal shot_resolved(result: ShotResult)

const FPSCamera = preload("res://training/aim/camera/fps_camera.gd")
const ARENA_LAYER: int = 1 << 0
const TARGET_LAYER: int = 1 << 2

@export_range(0.1, 100.0, 0.1, "or_greater") var shot_range: float = 30.0

var repeat_seconds: float = 0.0
var _until_repeat: float = 0.0
var accepting_input: bool = true

@onready var camera: FPSCamera = $"../FPSCamera"
@onready var lens: Camera3D = $"../FPSCamera/Pitch/Camera"

var _query := PhysicsRayQueryParameters3D.new()
var _queued: Array[ShotRequest] = []
var _trigger_held: bool = false


func _ready() -> void:
	_query.collision_mask = ARENA_LAYER | TARGET_LAYER
	_query.collide_with_areas = true
	_query.hit_from_inside = true
	camera.mouse_released.connect(reset_trigger)


func _unhandled_input(event: InputEvent) -> void:
	if camera.is_mouse_captured() and process_trigger(event):
		get_viewport().set_input_as_handled()


func process_trigger(event: InputEvent) -> bool:
	if not accepting_input:
		return false
	if event.is_action_released(&"fire"):
		_trigger_held = false
		return false
	if _trigger_held or not event.is_action_pressed(&"fire"):
		return false
	_trigger_held = true
	_until_repeat = repeat_seconds
	_enqueue_shot()
	return true


func _enqueue_shot() -> void:
	var request := ShotRequest.new()
	request.pose = lens.global_transform
	_queued.append(request)
	shot_requested.emit(request)


func _physics_process(delta: float) -> void:
	if accepting_input and _trigger_held and repeat_seconds > 0.0:
		_until_repeat -= delta
		if _until_repeat <= 0.000001:
			_until_repeat += repeat_seconds
			_enqueue_shot()
	if not accepting_input or _queued.is_empty():
		return
	var queued := _queued
	_queued = []
	var space := lens.get_world_3d().direct_space_state
	for request: ShotRequest in queued:
		shot_resolved.emit(_resolve(space, request))


func reset_trigger() -> void:
	_trigger_held = false
	_queued.clear()


func _resolve(space: PhysicsDirectSpaceState3D, request: ShotRequest) -> ShotResult:
	var pose := request.pose
	_query.from = pose.origin
	_query.to = pose.origin - pose.basis.z.normalized() * shot_range
	_query.exclude = []
	var intersection := space.intersect_ray(_query)
	var skipped: Array[RID] = []
	while not intersection.is_empty():
		var collider := intersection.collider as CollisionObject3D
		if collider == null or (collider.collision_layer & _query.collision_mask) != 0:
			break
		# A target retired by the previous shot may still be in the physics snapshot.
		skipped.append(intersection.rid)
		_query.exclude = skipped
		intersection = space.intersect_ray(_query)

	var result := ShotResult.new()
	result.request = request
	result.origin = _query.from
	result.end_position = _query.to
	result.outcome = Outcome.MISS
	if not intersection.is_empty():
		result.collider = intersection.collider as CollisionObject3D
		result.end_position = intersection.position
		if result.collider != null and (result.collider.collision_layer & TARGET_LAYER) != 0:
			result.outcome = Outcome.HIT
		else:
			result.outcome = Outcome.BLOCKED
	return result
