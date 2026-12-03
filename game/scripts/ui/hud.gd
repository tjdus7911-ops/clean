extends CanvasLayer
## In-game HUD: current task (top-left), small crosshair, interaction prompt (bottom centre),
## equipped tool (bottom right), subtitles (bottom), hints, toasts. Hidden during scares.

var task_title: Label
var task_progress: Label
var hint_label: Label
var crosshair: Control
var prompt: Label
var tool_label: Label
var tool_status: Label
var subtitle: Label
var subtitle_bg: PanelContainer
var sub_strip: CenterContainer
var guide_hint: Label
var _tools_seen := 0
var toast: Label
var viewfinder: Control
var photo_thumb: TextureRect
var root: Control
var marker: Control
var marker_label: Label
var _marker_t := 0.0
var _hidden_for_event := false
var _sub_clock := 0.0

func _ready() -> void:
	layer = 10
	add_to_group("hud")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# task (top-left)
	var tb := VBoxContainer.new()
	tb.position = Vector2(42, 34)
	tb.custom_minimum_size = Vector2(560, 0)
	root.add_child(tb)
	var head := UIStyle.shadowed(UIStyle.label(tr("HUD_CURRENT_TASK"), 15, UIStyle.HUD_DIM))
	tb.add_child(head)
	task_title = UIStyle.shadowed(UIStyle.wlabel("", 22, UIStyle.HUD_TEXT))
	tb.add_child(task_title)
	task_progress = UIStyle.shadowed(UIStyle.wlabel("", 16, UIStyle.HUD_DIM))
	tb.add_child(task_progress)
	hint_label = UIStyle.shadowed(UIStyle.wlabel("", 16, Color(0.95, 0.85, 0.55)))
	tb.add_child(hint_label)
	# crosshair
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.draw.connect(func():
		crosshair.draw_circle(Vector2.ZERO, 2.6, Color(0, 0, 0, 0.5))
		crosshair.draw_circle(Vector2.ZERO, 1.7, Color(1, 1, 1, 0.85)))
	root.add_child(crosshair)
	# prompt
	prompt = UIStyle.shadowed(UIStyle.wlabel("", 19, UIStyle.HUD_TEXT))
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.position = Vector2(-500, -250)
	prompt.size = Vector2(1000, 40)
	prompt.custom_minimum_size = Vector2(1000, 0)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(prompt)
	# tool (bottom-right)
	var tr_box := VBoxContainer.new()
	tr_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tr_box.position = Vector2(-380, -110)
	tr_box.custom_minimum_size = Vector2(340, 0)
	tr_box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(tr_box)
	tool_label = UIStyle.shadowed(UIStyle.label("", 19, UIStyle.HUD_TEXT))
	tool_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr_box.add_child(tool_label)
	tool_status = UIStyle.shadowed(UIStyle.label("", 15, UIStyle.HUD_DIM))
	tool_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr_box.add_child(tool_status)
	# subtitles
	subtitle_bg = PanelContainer.new()
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, 0.55)
	sb.content_margin_left = 16; sb.content_margin_right = 16; sb.content_margin_top = 8; sb.content_margin_bottom = 8
	subtitle_bg.add_theme_stylebox_override("panel", sb)
	# a full-width strip anchored to the bottom; the CenterContainer keeps the box centred
	# horizontally whatever the window aspect, and the box shrinks to the line's width
	sub_strip = CenterContainer.new()
	sub_strip.anchor_left = 0.0; sub_strip.anchor_right = 1.0
	sub_strip.anchor_top = 1.0; sub_strip.anchor_bottom = 1.0
	sub_strip.offset_top = -210; sub_strip.offset_bottom = -120
	sub_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sub_strip)
	subtitle_bg.visible = false
	subtitle_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_strip.add_child(subtitle_bg)
	subtitle = UIStyle.label("", 24, Color(0.95, 0.94, 0.9))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_bg.add_child(subtitle)
	# controls-guide hint (bottom-left)
	guide_hint = UIStyle.shadowed(UIStyle.label("", 15, UIStyle.HUD_DIM))
	guide_hint.anchor_top = 1.0; guide_hint.anchor_bottom = 1.0
	guide_hint.offset_left = 42; guide_hint.offset_top = -64
	root.add_child(guide_hint)
	# toast (top-right)
	toast = UIStyle.shadowed(UIStyle.wlabel("", 17, UIStyle.HUD_TEXT))
	toast.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast.position = Vector2(-520, 36)
	toast.custom_minimum_size = Vector2(480, 0)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toast.modulate.a = 0
	root.add_child(toast)
	photo_thumb = TextureRect.new()
	photo_thumb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	photo_thumb.position = Vector2(-300, 80)
	photo_thumb.custom_minimum_size = Vector2(260, 146)
	photo_thumb.size = Vector2(260, 146)
	photo_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo_thumb.modulate.a = 0
	root.add_child(photo_thumb)
	# objective marker (diamond over the target, arrow at the screen edge when off-screen)
	marker = Control.new()
	marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.draw.connect(_draw_marker)
	root.add_child(marker)
	marker_label = UIStyle.shadowed(UIStyle.label("", 18, Color(1.0, 0.9, 0.55), true))
	marker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker_label.custom_minimum_size = Vector2(120, 0)
	marker.add_child(marker_label)
	# viewfinder
	viewfinder = Control.new()
	viewfinder.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewfinder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder.visible = false
	viewfinder.draw.connect(_draw_viewfinder)
	root.add_child(viewfinder)
	# signals
	Quests.objective_changed.connect(_refresh_task)
	Quests.quest_updated.connect(func(_id): _refresh_task())
	Dialogue.line_shown.connect(_on_line)
	Dialogue.line_cleared.connect(func(): subtitle_bg.visible = false)
	Achievements.unlocked.connect(func(id): show_toast(tr("ACH_UNLOCKED") % tr(id + "_NAME")))
	SaveManager.saved.connect(func(_c): show_toast(tr("HUD_SAVED")))
	Settings.changed.connect(_apply_sub_size)
	_apply_sub_size()
	call_deferred("_connect_player")
	_refresh_task()

func _apply_sub_size() -> void:
	subtitle.add_theme_font_size_override("font_size", [20, 24, 30][int(Settings.get_v("subtitle_size"))])

func _connect_player() -> void:
	var p = Game.player
	if p:
		p.prompt_changed.connect(func(t): prompt.text = t)
		p.tool_changed.connect(func(_id): _refresh_tool())

func _process(delta: float) -> void:
	_refresh_tool()
	crosshair.position = root.size / 2.0
	crosshair.queue_redraw()
	_marker_t += delta
	var g = get_tree().get_first_node_in_group("controls_guide")
	guide_hint.text = tr("GUIDE_HINT") % Settings.key_name("help")
	guide_hint.visible = not (g and g.is_open())
	var p = Game.player
	if p and p.tool_order.size() > 0 and _tools_seen == 0 and not Game.autotest:
		show_toast(tr("GUIDE_TOAST_TOOLS") % Settings.key_name("help"), 5.0)
	if p:
		_tools_seen = p.tool_order.size()
	marker.queue_redraw()
	var vis := not _hidden_for_event and not Game.ui_blockers.has("notebook")
	root.visible = vis

func _refresh_task() -> void:
	var id := Quests.current()
	if id == "":
		task_title.text = ""
		task_progress.text = ""
		hint_label.text = ""
		return
	task_title.text = Quests.title(id)
	var tc := int(Quests.defs[id].get("target_count", 1))
	if tc == 100:
		task_progress.text = tr("HUD_PROGRESS") % int(Quests.ratio(id) * 100)
	elif tc > 1:
		task_progress.text = "%d / %d" % [Quests.state[id]["progress"], tc]
	else:
		task_progress.text = ""
	hint_label.text = Quests.hint_text()

func _refresh_tool() -> void:
	var p = Game.player
	if p == null:
		return
	if p.current_tool:
		tool_label.text = tr(p.current_tool.name_key)
		tool_status.text = p.current_tool.hud_status()
	elif p.held:
		tool_label.text = tr(p.held.name_key)
		tool_status.text = ""
	else:
		tool_label.text = ""
		tool_status.text = ""

const SUB_MAX_W := 1100.0

func _on_line(speaker: String, text: String, _dur: float) -> void:
	subtitle_bg.visible = true
	var line := ("%s: %s" % [speaker, text]) if speaker != "" else text
	# width = the text's own width, capped; long lines wrap inside the cap
	var f := subtitle.get_theme_font("font")
	var fs := subtitle.get_theme_font_size("font_size")
	var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6.0
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if w > SUB_MAX_W else TextServer.AUTOWRAP_OFF
	subtitle.custom_minimum_size = Vector2(min(w, SUB_MAX_W), 0)
	subtitle.text = line
	subtitle_bg.reset_size()

func show_toast(text: String, t := 3.0) -> void:
	toast.text = text
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.25)
	tw.tween_interval(t)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)

func photo_toast(idx: int) -> void:
	photo_thumb.texture = Evidence.photos[idx]["texture"]
	var tw := create_tween()
	photo_thumb.modulate.a = 1.0
	tw.tween_interval(1.6)
	tw.tween_property(photo_thumb, "modulate:a", 0.0, 0.5)
	var z: Array = Evidence.photos[idx]["zones"]
	show_toast(tr("HUD_PHOTO_SAVED") + ("" if z.is_empty() else "  ·  " + ", ".join(z.map(func(s): return tr("ZONE_" + s)))), 2.0)

func set_viewfinder(on: bool) -> void:
	viewfinder.visible = on
	viewfinder.queue_redraw()

func _draw_viewfinder() -> void:
	var s := viewfinder.size
	var m := Vector2(s.x * 0.2, s.y * 0.15)
	var c := Color(1, 1, 1, 0.55)
	var L := 40.0
	for corner in [Vector2(m.x, m.y), Vector2(s.x - m.x, m.y), Vector2(m.x, s.y - m.y), Vector2(s.x - m.x, s.y - m.y)]:
		var dx := L if corner.x < s.x / 2 else -L
		var dy := L if corner.y < s.y / 2 else -L
		viewfinder.draw_line(corner, corner + Vector2(dx, 0), c, 2)
		viewfinder.draw_line(corner, corner + Vector2(0, dy), c, 2)

func _marker_target():
	var mode := int(Settings.get_v("marker"))
	if mode == 0 or Game.level == null or not Game.level.has_method("objective_target"):
		return null
	if mode == 1 and Quests.hint_stage < 1:
		return null
	var id := Quests.current()
	if id == "":
		return null
	return Game.level.objective_target(id)

func _draw_marker() -> void:
	marker_label.text = ""
	var p = Game.player
	if p == null or not root.visible:
		return
	var guide = get_tree().get_first_node_in_group("controls_guide")
	if p.input_locked or (guide and guide.is_open()):
		return   # conversation / guide open: no marker
	var tgt = _marker_target()
	if tgt == null:
		return
	var cam: Camera3D = p.cam
	var size := marker.size
	var c := size / 2.0
	var dist := cam.global_position.distance_to(tgt)
	var col := Color(1.0, 0.86, 0.35, 0.9)
	var behind := cam.is_position_behind(tgt)
	var sp := cam.unproject_position(tgt)
	if behind:
		sp = c - (sp - c) * 10.0
	var margin := 60.0
	var on_screen := not behind and sp.x > margin and sp.x < size.x - margin and sp.y > margin and sp.y < size.y - margin
	var pulse := 1.0 + 0.12 * sin(_marker_t * 4.0)
	if on_screen:
		if dist < 0.9:
			return   # already there: the interaction prompt takes over
		var k := size.y / 720.0
		var r := 13.0 * k * pulse
		var pts := PackedVector2Array([sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0), sp + Vector2(0, -r)])
		marker.draw_colored_polygon(pts.slice(0, 4), Color(0, 0, 0, 0.35))
		marker.draw_polyline(pts, Color(0, 0, 0, 0.7), 5.0 * k)
		marker.draw_polyline(pts, col, 2.5 * k)
		marker.draw_circle(sp, 3.0 * k, col)
		# small downward tick so the diamond reads as "here"
		marker.draw_line(sp + Vector2(0, r + 3 * k), sp + Vector2(0, r + 12 * k), col, 2.0 * k)
		marker_label.text = "%dm" % int(round(dist)) if dist >= 1.5 else ""
		marker_label.position = sp + Vector2(-60, -r - 30 * k)
	else:
		# arrow on an ellipse around the screen centre pointing toward the target
		var d := (sp - c)
		if d.length() < 1.0: d = Vector2(0, -1)
		d = d.normalized()
		var rad := Vector2(size.x * 0.5 - margin, size.y * 0.5 - margin)
		var e := c + Vector2(d.x * rad.x, d.y * rad.y)
		var n := d.orthogonal()
		var a := 22.0 * (size.y / 720.0) * pulse
		var tri := PackedVector2Array([e + d * a, e - d * a * 0.6 + n * a * 0.75, e - d * a * 0.6 - n * a * 0.75])
		marker.draw_colored_polygon(tri, Color(col.r, col.g, col.b, 0.85))
		marker.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0, 0, 0, 0.8), 2.0)
		marker_label.text = "%dm" % int(round(dist))
		marker_label.position = e - d * (a + 28.0) + Vector2(-60, -12)

func hide_for_event(on: bool) -> void:
	_hidden_for_event = on
