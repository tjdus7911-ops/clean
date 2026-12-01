extends Tool
class_name RagTool
## Rag: hold LMB on a surface and MOVE THE MOUSE to scrub. The rag sits on the surface at the
## contact point; only touched pixels get clean. Dry soot needs spray first. Rinse in the bucket.

const REACH := 1.35
const RADIUS := 0.085
var dirt := 0.0               # 0 clean .. 1 saturated
var _last_contact = null
var _scrub_speed := 0.0
var _rinsing := false
var _rag_mat: StandardMaterial3D

func _init() -> void:
	tool_id = "rag"; name_key = "TOOL_RAG"; slot = 0
	model_path = "res://assets/models/props/rag.glb"
	rest_pos = Vector3(0.2, -0.2, -0.4)
	rest_rot = Vector3(15, -20, 5)

func _tool_ready() -> void:
	var cloth: MeshInstance3D = model.find_child("Cloth", true, false)
	if cloth:
		_rag_mat = (cloth.get_active_material(0) as StandardMaterial3D).duplicate()
		cloth.set_surface_override_material(0, _rag_mat)

func _target() -> Dictionary:
	var hit := player.aim(REACH, 1 | 4)
	if hit.is_empty():
		return {}
	var s := StainSurface.find_at(hit.position, hit.normal, "rag")
	return {"hit": hit, "surface": s}

func context_prompt() -> String:
	var b := _bucket_in_reach()
	if b:
		return "[LMB] " + tr("PROMPT_RINSE_RAG")
	var t := _target()
	if t.is_empty() or t["surface"] == null:
		return ""
	if using:
		return tr("PROMPT_SCRUB_MOVE")
	return "[LMB] " + tr("PROMPT_SCRUB")

func _bucket_in_reach() -> Node:
	var hit := player.aim(1.9, 1 | 4)
	if hit.is_empty():
		return null
	var n: Node = hit.collider
	while n:
		if n.is_in_group("bucket"):
			return n
		n = n.get_parent()
	return null

func use_start() -> void:
	var b := _bucket_in_reach()
	if b and not _rinsing:
		_rinse(b)
		return
	using = true
	_last_contact = null

func use_end() -> void:
	using = false
	free_world = false
	player.look_scale = 1.0
	Audio.stop_loop("wipe")
	_last_contact = null

func _rinse(b: Node) -> void:
	_rinsing = true
	free_world = true
	var water: Vector3 = b.water_point()
	var start := global_position
	var tw := create_tween()
	tw.tween_property(self, "global_position", water + Vector3.UP * 0.15, 0.25)
	tw.tween_property(self, "global_position", water, 0.2)
	tw.tween_callback(func(): Audio.play("bucket_splash", water, -2.0))
	tw.tween_property(self, "global_position", water + Vector3.UP * 0.05, 0.25)
	tw.tween_property(self, "global_position", water, 0.25)
	tw.tween_callback(func(): Audio.play("wring", water, -4.0))
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		b.add_dirt(dirt)
		dirt = 0.0
		_update_look()
		free_world = false
		_rinsing = false)
	Quests.poke_hint_clock()

func _tool_process(delta: float) -> void:
	_update_look()
	if not using or _rinsing:
		return
	var t := _target()
	if t.is_empty():
		free_world = false
		player.look_scale = 1.0
		Audio.stop_loop("wipe")
		_last_contact = null
		return
	var hit: Dictionary = t["hit"]
	var s: StainSurface = t["surface"]
	# put the rag flat on the surface at the contact point
	free_world = true
	player.look_scale = 0.55
	var n: Vector3 = hit.normal
	var up := Vector3.UP if abs(n.y) < 0.9 else player.global_basis.z
	var x := up.cross(n).normalized()
	global_transform = Transform3D(Basis(x, n, x.cross(n)).orthonormalized(), hit.position + n * 0.012)
	var p: Vector3 = hit.position
	var moved := 0.0
	if _last_contact != null:
		moved = p.distance_to(_last_contact)
	_scrub_speed = lerp(_scrub_speed, moved / max(delta, 0.001), 0.3)
	if s and moved > 0.0005:
		# effectiveness drops as the rag saturates; a saturated rag only smears
		var eff: float = clamp(1.0 - dirt * 0.85, 0.12, 1.0)
		var steps := int(ceil(moved / (RADIUS * 0.5)))
		var removed := 0.0
		for i in steps:
			var q: Vector3 = _last_contact.lerp(p, float(i + 1) / steps)
			removed += s.brush(q, RADIUS, clamp(moved * 4.0, 0.04, 0.35) * eff)
		dirt = clamp(dirt + removed * 0.0012, 0.0, 1.0)
		if removed > 0:
			Quests.poke_hint_clock()
		if Game.level and Game.level.has_method("on_surface_scrubbed"):
			Game.level.on_surface_scrubbed(s, p)
	_last_contact = p
	if _scrub_speed > 0.05:
		Audio.loop("wipe", "wipe_loop", self, -8.0)
		Audio.set_loop_volume("wipe", lerp(-22.0, -4.0, clamp(_scrub_speed / 1.2, 0.0, 1.0)))
	else:
		Audio.set_loop_volume("wipe", -40.0)

func _update_look() -> void:
	if _rag_mat:
		_rag_mat.albedo_color = Color(1, 1, 1).lerp(Color(0.32, 0.27, 0.22), dirt)

func hud_status() -> String:
	return tr("HUD_RAG") % int(dirt * 100.0) + ("  " + tr("HUD_RAG_RINSE") if dirt > 0.7 else "")
