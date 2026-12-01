extends Tool
class_name SprayTool
## Trigger sprayer. RMB swaps the bottle (general cleaner / removers A-D, fictional).
## Hold LMB to spray where you aim: surfaces get wet (loosens soot); objects receive the liquid.

const LIQUIDS := ["general", "A", "B", "C", "D"]
const COLORS := {"general": Color(0.85, 0.9, 0.95), "A": Color(0.75, 0.15, 0.12), "B": Color(0.9, 0.7, 0.1),
	"C": Color(0.15, 0.35, 0.8), "D": Color(0.2, 0.55, 0.25)}
var liquid := "general"
var unlocked := ["general"]
var _clock := 0.0
var _item_clock := {}
var particles: GPUParticles3D
var trigger: Node3D
var label_mat: StandardMaterial3D

func _init() -> void:
	tool_id = "spray"; name_key = "TOOL_SPRAY"; slot = 2
	model_path = "res://assets/models/props/spray_bottle.glb"
	rest_pos = Vector3(0.2, -0.25, -0.42)
	rest_rot = Vector3(0, 0, 0)

func _tool_ready() -> void:
	trigger = model.find_child("Trigger", true, false)
	var band: MeshInstance3D = model.find_child("LabelBand", true, false)
	if band:
		label_mat = (band.get_active_material(0) as StandardMaterial3D).duplicate()
		band.set_surface_override_material(0, label_mat)
	particles = GPUParticles3D.new()
	particles.amount = 60
	particles.lifetime = 0.45
	particles.emitting = false
	particles.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 9.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(0, -2.0, 0)
	pm.damping_min = 3.0; pm.damping_max = 5.0
	pm.scale_min = 0.6; pm.scale_max = 1.4
	particles.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.025, 0.025)
	var mm := StandardMaterial3D.new()
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.albedo_color = Color(0.9, 0.95, 1.0, 0.18)
	qm.material = mm
	particles.draw_pass_1 = qm
	var tip: Node3D = model.find_child("NozzleTip", true, false)
	(tip if tip else model).add_child(particles)
	_apply_label()

func set_liquid(l: String) -> void:
	liquid = l
	_apply_label()

func _apply_label() -> void:
	if label_mat:
		label_mat.albedo_color = COLORS[liquid]

func alt_use() -> void:
	if unlocked.size() <= 1:
		return
	var i := unlocked.find(liquid)
	liquid = unlocked[(i + 1) % unlocked.size()]
	_apply_label()
	work_rot = Vector3(0, 40, 0)
	Audio.play("bottle_swap", null, -8.0)
	await get_tree().create_timer(0.25).timeout
	work_rot = Vector3.ZERO

func use_start() -> void:
	using = true
	particles.emitting = true
	_clock = 0.0
	Audio.loop("spray", "spray_loop", self, -6.0)
	if trigger:
		create_tween().tween_property(trigger, "rotation:x", deg_to_rad(18), 0.08)

func use_end() -> void:
	using = false
	particles.emitting = false
	Audio.stop_loop("spray", 0.05)
	if trigger:
		create_tween().tween_property(trigger, "rotation:x", 0.0, 0.12)

func context_prompt() -> String:
	var hit := player.aim(2.6, 1 | 4)
	if hit.is_empty():
		return ""
	var it := Player.find_interactable(hit.collider)
	if it is Holdable and liquid != "general":
		return "[LMB] " + tr("PROMPT_SPRAY_ON") % [tr("LIQ_" + liquid), tr(it.name_key)]
	return "[LMB] " + tr("PROMPT_SPRAY") + "   [RMB] " + tr("PROMPT_SWAP_BOTTLE") if unlocked.size() > 1 else "[LMB] " + tr("PROMPT_SPRAY")

func _tool_process(delta: float) -> void:
	work_offset = Vector3(0, 0, 0.015) if using else Vector3.ZERO
	if not using:
		return
	_clock += delta
	if _clock < 0.08:
		return
	_clock = 0.0
	# a few rays inside the spray cone
	for i in 3:
		var jitter := Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), 0)
		var from := player.cam.global_position
		var dir := (-player.cam.global_basis.z + player.cam.global_basis * jitter).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 2.6, 1 | 4)
		q.exclude = [player.get_rid()]
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			continue
		var dist: float = from.distance_to(hit.position)
		var s := StainSurface.find_at(hit.position, hit.normal, "", 0.06)
		if s:
			s.wet(hit.position, 0.07 + dist * 0.05, 0.35)
		var it := Player.find_interactable(hit.collider)
		if it is Holdable:
			var t: float = _item_clock.get(it.item_id, 0.0)
			var now := Time.get_ticks_msec() / 1000.0
			if now - t > 0.6:
				_item_clock[it.item_id] = now
				it.apply_liquid(liquid)
				if Game.level and Game.level.has_method("on_item_sprayed"):
					Game.level.on_item_sprayed(it, liquid)
		if Game.level and Game.level.has_method("on_surface_sprayed"):
			Game.level.on_surface_sprayed(hit.position, liquid)

func hud_status() -> String:
	return tr("LIQ_" + liquid)
