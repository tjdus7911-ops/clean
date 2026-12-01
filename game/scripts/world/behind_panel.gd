extends StainSurface
class_name BehindPanel
## Plaster exposed behind wallpaper, covered with long-fingered prints that press outward.
var press := 1.0

func _subdiv() -> Vector2i:
	return Vector2i(36, 90)

func _make_material() -> Material:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/behind_wall.gdshader")
	m.set_shader_parameter("plaster_tex", load("res://assets/textures/plaster_a.png"))
	m.set_shader_parameter("plaster_nrm", load("res://assets/textures/plaster_n.png"))
	m.set_shader_parameter("stain_tex", ImageTexture.create_from_image(stain_img))
	m.set_shader_parameter("mask_tex", mask_tex)
	m.set_shader_parameter("axis_u", axis_u)
	m.set_shader_parameter("t_offset", float(seed_value))
	return m

func _build_mesh() -> void:
	super._build_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_press(v: float) -> void:
	press = v
	(material_override as ShaderMaterial).set_shader_parameter("press", v)
