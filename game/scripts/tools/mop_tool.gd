extends Tool
class_name MopTool
## Flat mop: hold LMB while looking at the floor; the mop head is placed on the floor and follows
## both mouse movement and walking. Head is 46 cm wide; cannot reach under furniture.

const REACH := 2.4
const RADIUS := 0.23
var dirt := 0.0
var _last = null
var _speed := 0.0
var _rinsing := false

func _init() -> void:
	tool_id = "mop"; name_key = "TOOL_MOP"; slot = 1
	model_path = "res://assets/models/props/mop.glb"
	rest_pos = Vector3(0.32, -1.05, -0.55)
	rest_rot = Vector3(-38, 0, -12)
	slow_while_using = true

func _bucket() -> Node:
	var hit := player.aim(1.8, 1 | 4)
	if hit.is_empty(): return null
	var n: Node = hit.collider
	while n:
		if n.is_in_group("bucket"): return n
		n = n.get_parent()
	return null

func context_prompt() -> String:
	if _bucket():
		return "[LMB] " + tr("PROMPT_RINSE_MOP")
	var hit := player.aim(REACH, 1)
	if hit.is_empty() or hit.normal.y < 0.8:
		return tr("PROMPT_MOP_LOOK_FLOOR") if using else ""
	if StainSurface.find_at(hit.position, hit.normal, "mop") == null:
		return ""
	return tr("PROMPT_MOP_MOVE") if using else "[LMB] " + tr("PROMPT_MOP")

func use_start() -> void:
	var b := _bucket()
	if b and not _rinsing:
		_rinse(b); return
	using = true
	_last = null

func use_end() -> void:
	using = false
	free_world = false
	player.look_scale = 1.0
	Audio.stop_loop("mop")

func _rinse(b: Node) -> void:
	_rinsing = true
	free_world = true
	var w: Vector3 = b.water_point()
	var tw := create_tween()
	tw.tween_property(self, "global_position", w + Vector3.UP * 0.02, 0.35)
	tw.tween_callback(func(): Audio.play("bucket_splash", w, -2.0))
	tw.tween_property(self, "global_position", w + Vector3.UP * 0.12, 0.3)
	tw.tween_property(self, "global_position", w, 0.3)
	tw.tween_callback(func(): Audio.play("wring", w, -4.0))
	tw.tween_interval(0.4)
	tw.tween_callback(func():
		b.add_dirt(dirt * 1.5); dirt = 0.0; free_world = false; _rinsing = false)

func _tool_process(delta: float) -> void:
	if not using or _rinsing:
		return
	var hit := player.aim(REACH, 1)
	if hit.is_empty() or hit.normal.y < 0.8:
		free_world = false
		Audio.stop_loop("mop")
		_last = null
		return
	free_world = true
	player.look_scale = 0.7
	var p: Vector3 = hit.position
	# head on the floor, handle leaning toward the player's right hand position
	var handle_top := player.cam.global_position + player.cam.global_basis.x * 0.25 - player.cam.global_basis.y * 0.35
	var up := (handle_top - p).normalized()
	var fwd := -player.global_basis.z
	var x := up.cross(fwd).normalized()
	if x.length() < 0.1: x = player.global_basis.x
	var z := x.cross(up).normalized()
	global_transform = Transform3D(Basis(x, up, z), p + Vector3.UP * 0.002)
	var s := StainSurface.find_at(p, Vector3.UP, "mop", 0.06)
	var moved := 0.0
	if _last != null:
		moved = p.distance_to(_last)
	_speed = lerp(_speed, moved / max(delta, 0.001), 0.3)
	if s and moved > 0.002:
		var eff: float = clamp(1.0 - dirt * 0.8, 0.15, 1.0)
		var steps := int(ceil(moved / (RADIUS * 0.5)))
		var removed := 0.0
		for i in steps:
			removed += s.brush(_last.lerp(p, float(i + 1) / steps), RADIUS, clamp(moved * 3.0, 0.06, 0.45) * eff)
		dirt = clamp(dirt + removed * 0.0004, 0.0, 1.0)
		if removed > 0: Quests.poke_hint_clock()
	_last = p
	if _speed > 0.05:
		Audio.loop("mop", "mop_loop", self, -8.0)
		Audio.set_loop_volume("mop", lerp(-20.0, -5.0, clamp(_speed / 1.5, 0.0, 1.0)))
	else:
		Audio.set_loop_volume("mop", -40.0)

func hud_status() -> String:
	return tr("HUD_MOP") % int(dirt * 100.0) + ("  " + tr("HUD_RAG_RINSE") if dirt > 0.7 else "")
