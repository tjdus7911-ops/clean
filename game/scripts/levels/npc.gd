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
			if n in ["Idle", "Talk", "Cling", "Crawl", "Stand"]:
				a.loop_mode = Animation.LOOP_LINEAR
		play("Idle")
	_fix_skin(model)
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

func talk(on: bool) -> void:
	_talking = on
	play("Talk" if on else "Idle")

func _process(delta: float) -> void:
	if face_player and Game.player and (_talking or global_position.distance_to(Game.player.global_position) < 3.0):
		var d = Game.player.global_position - global_position
		_yaw_target = atan2(d.x, d.z)
	rotation.y = lerp_angle(rotation.y, _yaw_target, delta * 2.0)
