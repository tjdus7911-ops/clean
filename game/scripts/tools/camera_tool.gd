extends Tool
class_name CameraTool
## Compact camera (C). LMB takes a photo of exactly what the player frames. The level tags the photo
## with the work zones that are actually in frame (centre area, in range, not occluded).

var flash: OmniLight3D
var _cool := 0.0

func _init() -> void:
	tool_id = "camera"; name_key = "TOOL_CAMERA"; slot = 8
	model_path = "res://assets/models/props/camera.glb"
	rest_pos = Vector3(0.2, -0.22, -0.4)
	rest_rot = Vector3(5, 0, 0)
	requires_flag = ""

func _tool_ready() -> void:
	flash = OmniLight3D.new()
	flash.light_energy = 0.0
	flash.omni_range = 9.0
	flash.light_color = Color(1, 0.98, 0.95)
	flash.position = Vector3(-0.04, 0.02, -0.05)
	model.add_child(flash)

func _on_equip() -> void:
	set_screen_glow(true, 0.6)
	var hud = get_tree().get_first_node_in_group("hud")
	if hud: hud.set_viewfinder(true)

func _on_unequip() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud: hud.set_viewfinder(false)

func use_start() -> void:
	if _cool > 0.0:
		return
	_cool = 1.0
	_shoot()

func _shoot() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	Audio.play("shutter", null, -2.0, 0.0)
	visible = false
	if hud: hud.visible = false
	flash.light_energy = 2.5
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		img = Image.create(160, 90, false, Image.FORMAT_RGB8)   # headless test run: no framebuffer
	flash.light_energy = 0.0
	visible = true
	if hud: hud.visible = true
	img.resize(480, int(480.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	var tags := {"zones": [], "tags": []}
	if Game.level and Game.level.has_method("photo_tags"):
		tags = Game.level.photo_tags(player.cam)
	var idx := Evidence.add_photo(img, tags["zones"], tags["tags"])
	if hud: hud.photo_toast(idx)
	if Game.level and Game.level.has_method("on_photo_taken"):
		Game.level.on_photo_taken(idx, tags)
	Quests.poke_hint_clock()

func _tool_process(delta: float) -> void:
	_cool = max(0.0, _cool - delta)

func context_prompt() -> String:
	return "[LMB] " + tr("PROMPT_PHOTO")
