extends Tool
class_name AnalyzerTool
## Abnormal-contamination analyzer (fictional). Reads the field at the device position; never names
## an object. Hold LMB still for 2 s to take a precise sample, which is written to the notebook.

var value := 0.0
var shown := 0.0
var label: Label3D
var bars: Label3D
var _tick := 0.0
var _sample := 0.0
var _sample_pos := Vector3.ZERO
var led: MeshInstance3D
var led_mat: StandardMaterial3D

func _init() -> void:
	tool_id = "analyzer"; name_key = "TOOL_ANALYZER"; slot = 5
	model_path = "res://assets/models/props/analyzer.glb"
	rest_pos = Vector3(0.17, -0.16, -0.36)
	rest_rot = Vector3(12, 0, 0)

func _tool_ready() -> void:
	label = screen_label(64, Color(0.7, 0.85, 1.0))
	label.position.y -= 0.008
	bars = screen_label(40, Color(0.5, 0.8, 1.0))
	bars.position.y += 0.014
	led = model.find_child("LED", true, false)
	if led:
		led_mat = (led.get_active_material(0) as StandardMaterial3D).duplicate()
		led.set_surface_override_material(0, led_mat)
		led_mat.emission_enabled = true

func _on_equip() -> void:
	set_screen_glow(true, 1.0)

func field_at(p: Vector3) -> float:
	var v := 0.03
	for h in get_tree().get_nodes_in_group("holdable"):
		if h is Holdable and h.is_inside_tree():
			v += h.analyzer_value(p)
	if Game.level and Game.level.has_method("anomaly_field"):
		v += Game.level.anomaly_field(p)
	v *= 1.0 + Anomaly.instability / 200.0
	return v

func _tool_process(delta: float) -> void:
	var p := global_position
	value = field_at(p)
	var jitter := randf_range(-0.04, 0.04) * (1.0 + Anomaly.instability / 30.0)
	shown = lerp(shown, value + jitter, 1.0 - pow(0.05, delta))
	label.text = "%.2f" % max(0.0, shown)
	var n := int(clamp(shown * 2.0, 0, 10))
	bars.text = "▮".repeat(n) + "▯".repeat(10 - n)
	_tick += delta * (0.6 + shown * 2.2)
	if _tick > 1.0:
		_tick = 0.0
		Audio.play("analyzer_tick", self, lerp(-20.0, -8.0, clamp(shown / 4.0, 0, 1)), 0.0)
		if led_mat:
			led_mat.emission_energy_multiplier = 3.0
	if led_mat:
		led_mat.emission_energy_multiplier = max(0.0, led_mat.emission_energy_multiplier - delta * 8.0)
	if using:
		if _sample_pos.distance_to(p) > 0.15:
			_sample = 0.0
			_sample_pos = p
		_sample += delta
		work_offset = Vector3(0, 0.03, -0.04)
		if _sample >= 2.0:
			using = false
			_record()
	else:
		work_offset = Vector3.ZERO

func use_start() -> void:
	using = true
	_sample = 0.0
	_sample_pos = global_position
	Audio.play("device_beep1", null, -10.0)

func use_end() -> void:
	using = false

func _record() -> void:
	Audio.play("device_beep2", null, -6.0)
	var target := _nearest_target()
	var tname: String = target[0]
	var node: Node = target[1]
	var sup := []
	if node is Holdable:
		node.inspected["analyzer"] = true
		if Game.level and Game.level.has_method("evidence_supports"):
			sup = Game.level.evidence_supports("analyzer", node.item_id)
	Evidence.add("ana_" + tname.to_lower(), "analyzer", "EV_ANALYZER", [tname, "%.2f" % value], sup, value)
	if Game.level and Game.level.has_method("on_analyzer_recorded"):
		Game.level.on_analyzer_recorded(global_position, value, node, tname)

func _nearest_target() -> Array:
	# the object under the crosshair (close by) wins; otherwise the nearest one to the device
	var hit := player.aim(1.4, 4)
	if not hit.is_empty():
		var it := Player.find_interactable(hit.collider)
		if it is Holdable:
			return [it.name_key, it]
	var best: Node = null
	var bd := 0.9
	for h in get_tree().get_nodes_in_group("holdable"):
		if h is Holdable and h.visible and h.is_inside_tree():
			var d: float = h.global_position.distance_to(global_position)
			if d < bd:
				bd = d; best = h
	if best:
		return [best.name_key, best]
	if Game.level and Game.level.has_method("zone_name"):
		return [Game.level.zone_name(global_position), null]
	return ["TGT_AREA", null]

func context_prompt() -> String:
	if using:
		return tr("PROMPT_SAMPLING") % int(_sample / 2.0 * 100)
	return "[LMB] " + tr("PROMPT_SAMPLE")

func hud_status() -> String:
	return ""
