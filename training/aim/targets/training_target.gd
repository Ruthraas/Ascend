extends Area3D

const COLLISION_LAYER: int = 1 << 2

@onready var sphere: SphereShape3D = $Shape.shape

var activation_id: int = 0
var remaining_time: float = 0.0


func configure_radius(radius: float) -> void:
	if is_equal_approx(sphere.radius, radius):
		return
	sphere = sphere.duplicate() as SphereShape3D
	sphere.radius = radius
	$Shape.shape = sphere
	var mesh := $Mesh.mesh.duplicate() as SphereMesh
	mesh.height = radius * 2.0
	mesh.radius = radius
	$Mesh.mesh = mesh


func is_active() -> bool:
	return collision_layer == COLLISION_LAYER


func activate(local_position: Vector3, lifetime: float) -> void:
	position = local_position
	activation_id += 1
	remaining_time = lifetime
	collision_layer = COLLISION_LAYER
	show()


func deactivate() -> void:
	collision_layer = 0
	remaining_time = 0.0
	hide()
