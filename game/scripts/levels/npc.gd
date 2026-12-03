extends Node3D
class_name NPC
## Rigged NPC (Blender/MakeHuman based). Looks toward the player while talking; loops Idle.

var model: Node3D
var anim: AnimationPlayer
var face_player := true
var talk_point: InteractPoint
var _yaw_target := 0.0
var _talking := false

func _init(glb: String) -> void:
	model = load(glb).instantiate()
	add_child(model)

func _ready() -> void:
	anim = model.find_child("AnimationPlayer", true, false)
	if anim:
		for n in anim.get_animation_list():
			var a := anim.get_animation(n)
			if n in ["Idle", "Talk", "SitIdle", "SitTalk", "Cling", "Crawl", "Stand"]:
				a.loop_mode = Animation.LOOP_LINEAR
		play(_idle_anim())
	_fix_skin(model)
	if seated:
		_apply_seat()
	_yaw_target = rotation.y

func _fix_skin(root: Node) -> void:
	## vertex colours carry lips/brows/eye-socket shading -> enable on the skin material
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat is StandardMaterial3D and String(mat.resource_name).begins_with("Skin"):
				var mm: StandardMaterial3D = mat.duplicate()
				mm.vertex_color_use_as_albedo = true
				mm.roughness = 0.55
				mm.subsurf_scatter_enabled = true
				mm.subsurf_scatter_strength = 0.25
				mi.set_surface_override_material(i, mm)
			elif mat is StandardMaterial3D and String(mat.resource_name).begins_with("Eye"):
				var em: StandardMaterial3D = mat.duplicate()
				em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				em.roughness = 0.05
				mi.set_surface_override_material(i, em)
			elif mat is StandardMaterial3D and String(mat.resource_name).begins_with("Hair"):
				var hm: StandardMaterial3D = mat.duplicate()
				hm.uv1_scale = Vector3(10, 10, 1)
				mi.set_surface_override_material(i, hm)

func play(n: String, blend := 0.4) -> void:
	if anim and anim.has_animation(n):
		anim.play(n, blend)

var seated := false

func _idle_anim() -> String:
	return "SitIdle" if seated else "Idle"

## Seat the character on a chair. The NPC origin goes where the pelvis should be
## (over the seat); the model is lowered so the feet rest on the floor.
func sit() -> void:
	seated = true
	face_player = false
	if is_inside_tree() and anim:
		play("SitIdle", 0.0)
		_apply_seat()

func _apply_seat() -> void:
	anim.play("SitIdle", 0.0)
	anim.seek(0.0, true)
	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	if sk == null:
		return
	var lowest := INF
	for b in ["foot.L", "foot.R"]:
		var i := sk.find_bone(b)
		if i >= 0:
			lowest = min(lowest, (sk.global_transform * sk.get_bone_global_pose(i)).origin.y)
	if lowest < INF:
		model.position.y -= (lowest - global_position.y) - 0.07   # ankle joint sits ~7 cm above the floor

func head_position() -> Vector3:
	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	if sk:
		var i := sk.find_bone("head")
		if i >= 0:
			return (sk.global_transform * sk.get_bone_global_pose(i)).origin + Vector3.UP * 0.12
	return global_position + Vector3.UP * (1.3 if seated else 1.6)

func talk(on: bool) -> void:
	_talking = on
	if seated:
		play("SitTalk" if on else "SitIdle")
	else:
		play("Talk" if on else "Idle")

func _process(delta: float) -> void:
	if face_player and Game.player and (_talking or global_position.distance_to(Game.player.global_position) < 3.0):
		var d = Game.player.global_position - global_position
		_yaw_target = atan2(d.x, d.z)
	rotation.y = lerp_angle(rotation.y, _yaw_target, delta * 2.0)
