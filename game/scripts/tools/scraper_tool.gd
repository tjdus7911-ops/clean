extends Tool
class_name ScraperTool
## Wallpaper scraper: put the blade on the top edge of a sheet, hold LMB and drag the mouse DOWN to
## pull the paper off. While pulling, the view is locked so the mouse only drives the sheet.

var panel: WallpaperPanel = null
var _rip_speed := 0.0

func _init() -> void:
	tool_id = "scraper"; name_key = "TOOL_SCRAPER"; slot = 6
	model_path = "res://assets/models/props/scraper.glb"
	rest_pos = Vector3(0.18, -0.2, -0.38)
	rest_rot = Vector3(10, 10, 0)

func _aim_panel() -> Array:
	var hit := player.aim(1.3, 1)
	if hit.is_empty():
		return []
	for s in StainSurface.registry:
		if s is WallpaperPanel and not s.removed and s.is_visible_in_tree():
			if s.normal.dot(hit.normal) > 0.8 and abs((hit.position - s.center).dot(s.normal)) < 0.05 and s.world_to_uv(hit.position) != null:
				return [s, hit]
	return []

func context_prompt() -> String:
	if using and panel:
		return tr("PROMPT_PEEL_DRAG")
	var a := _aim_panel()
	if a.is_empty():
		return ""
	var pnl: WallpaperPanel = a[0]
	if pnl.edge_hit(a[1].position):
		return "[LMB] " + tr("PROMPT_PEEL_GRAB")
	return tr("PROMPT_PEEL_AIM_EDGE")

func use_start() -> void:
	var a := _aim_panel()
	if a.is_empty() or not a[0].edge_hit(a[1].position):
		using = false
		return
	using = true
	panel = a[0]
	panel.grabbed = true
	player.look_locked = true
	free_world = true
	Audio.play("scraper_insert", panel.center, -6.0)

func use_end() -> void:
	using = false
	if panel:
		panel.grabbed = false
	panel = null
	player.look_locked = false
	free_world = false
	Audio.stop_loop("tear")

func _tool_process(delta: float) -> void:
	if not using or panel == null:
		return
	var dy: float = player.mouse_delta.y
	var dp := 0.0
	if dy > 0:
		dp = dy * 0.0011 / max(0.5, panel.size.y)
	panel.set_peel(panel.peel + dp)
	_rip_speed = lerp(_rip_speed, dp / max(delta, 0.001), 0.25)
	# the scraper rides on the tear line
	var hinge := panel.uv_to_world(Vector2(0.5, clamp(panel.peel, 0.0, 1.0)))
	global_transform = Transform3D(Basis.looking_at(-panel.normal, Vector3.UP).rotated(Vector3.UP, 0.0), hinge + panel.normal * 0.03)
	if _rip_speed > 0.01:
		Audio.loop("tear", "tear_loop", panel, -4.0)
		Audio.set_loop_volume("tear", lerp(-18.0, 0.0, clamp(_rip_speed * 2.0, 0.0, 1.0)))
	else:
		Audio.set_loop_volume("tear", -40.0)
	if dp > 0:
		Quests.poke_hint_clock()
	if panel.removed:
		Audio.play("paper_fall", panel.center, -4.0)
		use_end()
