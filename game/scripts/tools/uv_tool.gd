extends Tool
class_name UVTool
## UV flashlight. LMB toggles. Traces are only visible inside the beam; keep a trace in the beam
## for a moment to document its position and direction.

var on := false
var light: SpotLight3D
var tip: Node3D
var lens_mat: StandardMaterial3D

func _init() -> void:
	tool_id = "uv"; name_key = "TOOL_UV"; slot = 3
	model_path = "res://assets/models/props/uv_flashlight.glb"
	rest_pos = Vector3(0.19, -0.19, -0.36)
	rest_rot = Vector3(0, 0, 0)

func _tool_ready() -> void:
	tip = model.find_child("Tip", true, false)
	light = SpotLight3D.new()
	light.light_color = Color(0.45, 0.2, 1.0)
	light.light_energy = 1.4
	light.spot_range = 6.5
	light.spot_angle = 17.0
	light.spot_attenuation = 1.0
	light.shadow_enabled = true
	light.visible = false
	(tip if tip else model).add_child(light)
	var lens: MeshInstance3D = model.find_child("Lens", true, false)
	if lens:
		lens_mat = (lens.get_active_material(0) as StandardMaterial3D).duplicate()
		lens.set_surface_override_material(0, lens_mat)

func use_start() -> void:
	set_on(not on)

func set_on(v: bool) -> void:
	on = v
	light.visible = on
	if lens_mat:
		lens_mat.emission_enabled = true
		lens_mat.emission_energy_multiplier = 3.0 if on else 0.0
	Audio.play("flashlight_click", null, -6.0)
	if not on:
		RenderingServer.global_shader_parameter_set("uv_light_on", 0.0)

func _on_unequip() -> void:
	if on:
		set_on(false)

func _tool_process(delta: float) -> void:
	if not on:
		return
	# the beam follows the camera (aim) from the device lens
	var pos := (tip if tip else self).global_position
	var dir := -player.cam.global_basis.z
	light.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if abs(dir.y) < 0.95 else Vector3.FORWARD), pos)
	RenderingServer.global_shader_parameter_set("uv_light_pos", pos)
	RenderingServer.global_shader_parameter_set("uv_light_dir", dir)
	RenderingServer.global_shader_parameter_set("uv_light_on", 1.0)
	for t in UVTrace.registry:
		if is_instance_valid(t) and t.is_visible_in_tree():
			if t.illuminate(delta, pos, dir):
				Quests.poke_hint_clock()
	if Game.level and Game.level.has_method("on_uv_light"):
		Game.level.on_uv_light(pos, dir, delta)

func context_prompt() -> String:
	return "[LMB] " + (tr("PROMPT_UV_OFF") if on else tr("PROMPT_UV_ON"))

func hud_status() -> String:
	return tr("HUD_ON") if on else tr("HUD_OFF")
