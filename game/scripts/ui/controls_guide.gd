extends CanvasLayer
## Controls guide (default key H, also from the pause menu).
## Shows the basic keys, the tools you own with their number keys, and — most useful —
## exactly how to use whatever is in your hand right now. Doesn't pause or block input.
## Every key label is read from the current bindings, so rebinding is reflected.

var panel: PanelContainer
var body: VBoxContainer
var _sig := ""
var _t := 0.0

func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("controls_guide")
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.04, 0.84)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 28; sb.content_margin_right = 28
	sb.content_margin_top = 22; sb.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 1.0; panel.anchor_right = 1.0
	panel.anchor_top = 0.0; panel.anchor_bottom = 0.0
	panel.offset_left = -760; panel.offset_right = -40
	panel.offset_top = 120
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	add_child(panel)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	panel.add_child(body)

func is_open() -> bool:
	return panel.visible

func open() -> void:
	_sig = ""
	panel.visible = true
	_rebuild()

func close() -> void:
	panel.visible = false

func toggle() -> void:
	if panel.visible: close()
	else: open()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("help") and not Game.ui_blockers.has("label"):
		toggle()
		get_viewport().set_input_as_handled()
	elif panel.visible and get_tree().paused and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not panel.visible:
		return
	if Game.ui_blockers.has("notebook"):
		close(); return
	_t += delta
	if _t > 0.25:
		_t = 0.0
		_rebuild()

# ------------------------------------------------------------------ content
func _signature() -> String:
	var p = Game.player
	var s := TranslationServer.get_locale()
	if p:
		s += "|" + (p.current_tool.tool_id if p.current_tool else "") + "|" + ("held" if p.held else "")
		s += "|" + ",".join(PackedStringArray(p.tool_order))
	s += "|" + str(get_tree().paused) + str(Game.flag("bag_deployed"))
	return s

func _rebuild() -> void:
	var sig := _signature()
	if sig == _sig:
		return
	_sig = sig
	for c in body.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	var title := UIStyle.label(tr("GUIDE_TITLE"), 28, UIStyle.HUD_TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UIStyle.label(tr("GUIDE_CLOSE") % Settings.key_name("help"), 16, UIStyle.HUD_DIM))
	body.add_child(head)
	var p = Game.player
	# --- what is in your hand right now (the part people actually need)
	_section("GUIDE_NOW")
	if p and p.current_tool:
		_row_text(tr(p.current_tool.name_key), true)
		_rows_from(tr("GUIDE_" + p.current_tool.tool_id))
	elif p and p.held:
		_row_text(tr(p.held.name_key), true)
		_rows_from(tr("GUIDE_held"))
	else:
		_row_text(tr("GUIDE_EMPTY_HANDS"))
	# --- tools you own
	_section("GUIDE_TOOLS")
	if p == null or p.tool_order.is_empty():
		_row_text(tr("GUIDE_NO_TOOLS"))
	else:
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 6)
		body.add_child(grid)
		for i in p.tool_order.size():
			if i >= 8: break
			var id: String = p.tool_order[i]
			var t = p.tools.get(id) if "tools" in p else null
			var tname := tr(t.name_key) if t else id
			var cell := HBoxContainer.new()
			cell.add_theme_constant_override("separation", 6)
			cell.add_child(_chip(Settings.key_name("tool_%d" % (i + 1))))
			var l := UIStyle.label(tname, 18, UIStyle.HUD_TEXT)
			l.custom_minimum_size = Vector2(112, 0)
			cell.add_child(l)
			grid.add_child(cell)
		if not Game.flag("bag_deployed"):
			_row_text(tr("GUIDE_BAG_PACKED"))
		_row([_chip(tr("GUIDE_MOUSE") + " " + tr("GUIDE_WHEEL"))], tr("GUIDE_NEXT_TOOL"))
		_row([_chip(Settings.key_name("holster"))], tr("KEY_HOLSTER"))
	# --- basics
	_section("GUIDE_BASIC")
	_row([_chip(Settings.key_name("move_forward") + Settings.key_name("move_left") + Settings.key_name("move_back") + Settings.key_name("move_right"))], tr("GUIDE_MOVE"))
	_row([_chip(tr("GUIDE_MOUSE"))], tr("GUIDE_LOOK"))
	_row([_chip(Settings.key_name("interact"))], tr("GUIDE_INTERACT"))
	_row([_chip(Settings.key_name("sprint"))], tr("KEY_SPRINT"))
	_row([_chip(Settings.key_name("crouch"))], tr("KEY_CROUCH"))
	_row([_chip(Settings.key_name("flashlight"))], tr("KEY_FLASHLIGHT"))
	_row([_chip(Settings.key_name("notebook"))], tr("KEY_NOTEBOOK"))
	_row([_chip(Settings.key_name("camera_tool"))], tr("KEY_CAMERA_TOOL"))
	_row([_chip(Settings.key_name("pause"))], tr("PAUSE_TITLE"))

func _section(key: String) -> void:
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 8)
	body.add_child(gap)
	body.add_child(UIStyle.label(tr(key), 17, Color(0.95, 0.82, 0.45), true))
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.12)
	line.custom_minimum_size = Vector2(0, 1)
	body.add_child(line)

func _row_text(text: String, bold := false) -> void:
	body.add_child(UIStyle.wlabel(text, 21 if bold else 19, UIStyle.HUD_TEXT, bold, 660))

func _row(chips: Array, text: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	left.custom_minimum_size = Vector2(250, 0)
	left.alignment = BoxContainer.ALIGNMENT_END
	for c in chips:
		left.add_child(c)
	h.add_child(left)
	var gap := Control.new(); gap.custom_minimum_size = Vector2(10, 0)
	h.add_child(gap)
	h.add_child(UIStyle.wlabel(text, 19, UIStyle.HUD_TEXT, false, 330))
	body.add_child(h)

## "LMBH+MOUSE|scrub;LMB@BUCKET|rinse" -> rows of key chips + description
func _rows_from(spec: String) -> void:
	for part in spec.split(";", false):
		var kv := part.split("|", true, 1)
		if kv.size() < 2:
			continue
		var chips := []
		var input: String = kv[0]
		var at := ""
		if "@" in input:
			at = input.get_slice("@", 1); input = input.get_slice("@", 0)
		var toks := input.split("+", false)
		for i in toks.size():
			if i > 0:
				chips.append(UIStyle.label("+", 16, UIStyle.HUD_DIM))
			chips.append(_chip(_token(toks[i])))
		if at == "BUCKET":
			chips.append(UIStyle.label("(" + tr("GUIDE_BUCKET") + ")", 14, UIStyle.HUD_DIM))
		_row(chips, kv[1])

func _token(t: String) -> String:
	match t:
		"LMB": return tr("MOUSE_LMB")
		"RMB": return tr("MOUSE_RMB")
		"LMBH": return tr("MOUSE_LMB_HOLD")
		"RMBH": return tr("MOUSE_RMB_HOLD")
		"MOUSE": return tr("GUIDE_MOUSE")
	if t.begins_with("KEY:"):
		return Settings.key_name(t.substr(4))
	return t

func _chip(text: String) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.08)
	sb.border_color = Color(1, 1, 1, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8; sb.content_margin_right = 8
	sb.content_margin_top = 2; sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	pc.add_child(UIStyle.label(text, 18, UIStyle.HUD_TEXT, true))
	return pc
