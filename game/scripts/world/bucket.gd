extends StaticBody3D
class_name Bucket
## Mop bucket: rinse the rag/mop by using it on the bucket. Water gets visibly darker.

var dirt := 0.0
var water: MeshInstance3D
var water_mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("bucket")
	collision_layer = 1
	var m: Node3D = load("res://assets/models/props/bucket.glb").instantiate()
	add_child(m)
	water = m.find_child("Water", true, false)
	if water:
		water_mat = (water.get_active_material(0) as StandardMaterial3D).duplicate()
		water.set_surface_override_material(0, water_mat)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(0.4, 0.3, 0.3)
	cs.shape = bs; cs.position.y = 0.15
	add_child(cs)
	_update()

func water_point() -> Vector3:
	return global_position + Vector3.UP * 0.2

func add_dirt(d: float) -> void:
	dirt = clamp(dirt + d * 0.25, 0.0, 1.0)
	_update()

func _update() -> void:
	if water_mat:
		water_mat.albedo_color = Color(0.45, 0.5, 0.48, 0.85).lerp(Color(0.18, 0.14, 0.1, 0.95), dirt)
