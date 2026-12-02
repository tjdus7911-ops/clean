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
var toast: Label
var viewfinder: Control
var photo_thumb: TextureRect
var root: Control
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
	subtitle_bg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_bg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	subtitle_bg.grow_vertical = Control.GROW_DIRECTION_BEGIN
	subtitle_bg.position = Vector2(-600, -150)
	subtitle_bg.custom_minimum_size = Vector2(1200, 0)
	subtitle_bg.visible = false
	root.add_child(subtitle_bg)
	subtitle = UIStyle.wlabel("", 24, Color(0.95, 0.94, 0.9))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_bg.add_child(subtitle)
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

func _on_line(speaker: String, text: String, _dur: float) -> void:
	subtitle_bg.visible = true
	subtitle.text = ("%s: %s" % [speaker, text]) if speaker != "" else text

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

func hide_for_event(on: bool) -> void:
	_hidden_for_event = on
