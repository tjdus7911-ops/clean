extends Tool
class_name ThermometerTool
## IR thermometer: hold LMB to measure the aimed surface (laser dot). The value settles on the
## device's own screen. RMB writes the current reading into the notebook.

var reading := 0.0
var shown := 0.0
var target_name := ""
var target_node: Node = null
var stable := 0.0
var label: Label3D
var dot: MeshInstance3D
var trig: Node3D

func _init() -> void:
	tool_id = "thermo"; name_key = "TOOL_THERMO"; slot = 4
	model_path = "res://assets/models/props/thermometer.glb"
	rest_pos = Vector3(0.18, -0.17, -0.38)
	rest_rot = Vector3(0, 0, 0)

func _tool_ready() -> void:
	label = screen_label(70, Color(0.75, 1.0, 0.85))
	label.text = "--.-"
	trig = model.find_child("Trigger", true, false)
	dot = MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.006; sm.height = 0.012
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.05, 0.05); m.emission_enabled = true; m.emission = Color(1, 0, 0)
	sm.material = m
	dot.mesh = sm
	dot.visible = false
	dot.top_level = true
	add_child(dot)

func use_start() -> void:
	using = true
	stable = 0.0
	set_screen_glow(true, 1.0)
	if trig: create_tween().tween_property(trig, "rotation:x", deg_to_rad(12), 0.06)
	Audio.play("thermo_click", null, -10.0)

func use_end() -> void:
	using = false
	dot.visible = false
	if trig: create_tween().tween_property(trig, "rotation:x", 0.0, 0.1)

func _tool_process(delta: float) -> void:
	if not using:
		return
	var hit := player.aim(8.0, 1 | 4)
	if hit.is_empty():
		dot.visible = false
		label.text = "--.-"
		return
	dot.visible = true
	dot.global_position = hit.position + hit.normal * 0.004
	var tgt := _temp_at(hit)
	if tgt[1] != target_name:
		stable = 0.0
		target_name = tgt[1]
	target_node = tgt[2]
	reading = tgt[0]
	shown = lerp(shown, reading, 1.0 - pow(0.02, delta))
	stable += delta
	var noise := randf_range(-0.05, 0.05)
	label.text = "%.1f°C" % (shown + noise)
	if stable > 0.8 and stable - delta <= 0.8:
		Audio.play("thermo_beep", null, -10.0)

func _temp_at(hit: Dictionary) -> Array:
	var it := Player.find_interactable(hit.collider)
	if it is Holdable and it.temperature > -500:
		return [it.temperature, it.name_key, it]
	if Game.level and Game.level.has_method("temperature_at"):
		var r: Array = Game.level.temperature_at(hit.position, hit.normal)
		return [r[0], r[1], null]
	return [19.0, "TGT_SURFACE", null]

func alt_use() -> void:
	if not using or stable < 0.6:
		Dialogue.say("", "MSG_THERMO_HOLD", 2.0)
		return
	var id := "temp_" + target_name.to_lower()
	var sup := []
	if target_node is Holdable:
		target_node.inspected["temp"] = true
		sup = Game.level.evidence_supports("temp", target_node.item_id) if Game.level and Game.level.has_method("evidence_supports") else []
	var amb: float = Game.level.ambient_temperature() if Game.level and Game.level.has_method("ambient_temperature") else 19.0
	Evidence.add(id, "temperature", "EV_TEMP", [target_name, "%.1f" % reading, "%.1f" % amb], sup, reading)
	Audio.play("device_beep2", null, -8.0)
	if Game.level and Game.level.has_method("on_temperature_recorded"):
		Game.level.on_temperature_recorded(target_node, target_name, reading)

func context_prompt() -> String:
	if using:
		return "[RMB] " + tr("PROMPT_RECORD_READING") if stable > 0.6 else tr("PROMPT_HOLD_STEADY")
	return "[LMB] " + tr("PROMPT_MEASURE")

func hud_status() -> String:
	return label.text if using else ""
