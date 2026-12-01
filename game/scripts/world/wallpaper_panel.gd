extends StainSurface
class_name WallpaperPanel
## A sheet of old wallpaper that can be peeled from its top edge with the scraper.
## Carries handprints (so wiping still works before peeling). peel 0..1, falls off at 1.

signal peeled(panel: WallpaperPanel)

var peel := 0.0
var removed := false
var grabbed := false

func _subdiv() -> Vector2i:
	return Vector2i(8, 60)

func _make_material() -> Material:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wallpaper_panel.gdshader")
	m.set_shader_parameter("paper_tex", load("res://assets/textures/wallpaper_a.png"))
	m.set_shader_parameter("paper_nrm", load("res://assets/textures/wallpaper_n.png"))
	m.set_shader_parameter("stain_tex", ImageTexture.create_from_image(stain_img))
	m.set_shader_parameter("mask_tex", mask_tex)
	m.set_shader_parameter("axis_u", axis_u)
	m.set_shader_parameter("height", size.y)
	m.set_shader_parameter("uv_glow", 0.0)
	return m

func _build_mesh() -> void:
	super._build_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func edge_hit(p: Vector3) -> bool:
	## the scraper must be placed on the top edge band (or the already-peeled hinge line)
	var uv = world_to_uv(p)
	if uv == null or removed:
		return false
	return uv.y < peel + 0.09

func set_peel(v: float) -> void:
	peel = clamp(v, 0.0, 1.0)
	(material_override as ShaderMaterial).set_shader_parameter("peel", peel)
	if peel >= 0.995 and not removed:
		removed = true
		peeled.emit(self)

func brush(p: Vector3, radius: float, amount: float, wet_factor_dry := 0.15) -> float:
	var uv = world_to_uv(p)
	if removed or (uv != null and uv.y < peel):
		return 0.0
	return super.brush(p, radius, amount, wet_factor_dry)

func serialize() -> Dictionary:
	var d := super.serialize()
	d["peel"] = peel
	return d

func deserialize(d: Dictionary) -> void:
	super.deserialize(d)
	set_peel(d.get("peel", 0.0))
	if removed:
		visible = false
