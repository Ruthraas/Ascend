extends Area3D

const COLLISION_LAYER: int = 1 << 2

@onready var sphere: SphereShape3D = $Shape.shape

var remaining_time: float = 0.0


func is_active() -> bool:
	return collision_layer == COLLISION_LAYER


func activate(local_position: Vector3, lifetime: float) -> void:
	position = local_position
	remaining_time = lifetime
	collision_layer = COLLISION_LAYER
	show()


func deactivate() -> void:
	collision_layer = 0
	remaining_time = 0.0
	hide()
