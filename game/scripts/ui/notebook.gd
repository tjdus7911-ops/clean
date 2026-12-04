extends CanvasLayer
## Field notebook (Tab). Pages: request, checklist, evidence, manual, judgement, personal notes, report.
## Opens like a physical notebook sliding up into view; the world keeps running.

var is_open := false
var book: PanelContainer
var tabs: VBoxContainer
var page_root: VBoxContainer
var scroll: ScrollContainer
var page := "request"
var dim: ColorRect
var zoom: TextureRect
var _sel := {"type": "", "cause": "", "treatment": "", "evidence": []}
var _msg: Label
const PAGES := ["request", "checklist", "evidence", "manual", "judgement", "personal", "report"]

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("notebook")
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	# clicking outside the notebook closes it
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not zoom.visible: close())
	add_child(dim)
	book = PanelContainer.new()
	book.add_theme_stylebox_override("panel", UIStyle.paper_box())
	book.custom_minimum_size = Vector2(1180, 820)
	book.size = Vector2(1180, 820)
	book.visible = false
	add_child(book)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	book.add_child(hb)
	tabs = VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(190, 0)
	tabs.add_theme_constant_override("separation", 4)
	hb.add_child(tabs)
	var brand := UIStyle.wlabel(tr("NB_BRAND"), 13, Color(0.4, 0.38, 0.34))
	tabs.add_child(brand)
	var title := UIStyle.wlabel(tr("NB_TITLE"), 26, UIStyle.INK, true)
	tabs.add_child(title)
	tabs.add_child(HSeparator.new())
	for p in PAGES:
		var b := UIStyle.flat_button(tr("NB_TAB_" + p.to_upper()), 19)
		b.pressed.connect(func(): show_page(p))
		b.name = "tab_" + p
		tabs.add_child(b)
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(sp)
	# a real, visible close button (Tab / Esc still work)
	var close_btn := Button.new()
	close_btn.name = "close_btn"
	close_btn.text = "✕  " + tr("NB_CLOSE") + "  (" + Settings.key_name("notebook") + " / Esc)"
	close_btn.add_theme_font_override("font", UIStyle.font(true))
	close_btn.add_theme_font_size_override("font_size", 18)
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.2, 0.18, 0.15, 0.12)
	cb.border_color = Color(0.25, 0.22, 0.18, 0.7)
	cb.set_border_width_all(2)
	cb.set_corner_radius_all(4)
	cb.content_margin_left = 10; cb.content_margin_right = 10
	cb.content_margin_top = 8; cb.content_margin_bottom = 8
	var cbh := cb.duplicate()
	cbh.bg_color = Color(0.55, 0.12, 0.1, 0.18)
	cbh.border_color = UIStyle.RED
	close_btn.add_theme_stylebox_override("normal", cb)
	close_btn.add_theme_stylebox_override("hover", cbh)
	close_btn.add_theme_stylebox_override("pressed", cbh)
	close_btn.add_theme_stylebox_override("focus", cbh)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		close_btn.add_theme_color_override(c, UIStyle.INK if c == "font_color" else UIStyle.RED)
	close_btn.pressed.connect(close)
	tabs.add_child(close_btn)
	var vs := VSeparator.new()
	hb.add_child(vs)
	scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(scroll)
	page_root = VBoxContainer.new()
	page_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_root.add_theme_constant_override("separation", 10)
	scroll.add_child(page_root)
	zoom = TextureRect.new()
	zoom.set_anchors_preset(Control.PRESET_FULL_RECT)
	zoom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	zoom.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	zoom.visible = false
	zoom.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: zoom.visible = false)
	add_child(zoom)

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused and not is_open:
		return
	if event.is_action_pressed("notebook"):
		if is_open: close()
		elif not Game.is_input_blocked(): open()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("pause"):
		if zoom.visible: zoom.visible = false
		else: close()
		get_viewport().set_input_as_handled()

var _book_size := Vector2(1180, 820)

## Wrapping labels can briefly report a huge height while a page is being built, and a
## Container never shrinks back on its own - which pushed the bottom of the notebook
## (and its close button) off the screen. Keep it at the size chosen in open().
func _process(_d: float) -> void:
	if book.visible and book.size != _book_size:
		book.size = _book_size

func open(p := "") -> void:
	if is_open:
		return
	is_open = true
	if p != "": page = p
	Game.block_input("notebook", true)
	if Game.player and Game.player.current_tool and Game.player.current_tool.using:
		Game.player.current_tool.use_end()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	dim.visible = true
	book.visible = true
	var vp := get_viewport().get_visible_rect().size
	var s := Vector2(min(1180, vp.x - 80), min(820, vp.y - 80))
	_book_size = s
	book.size = s
	book.pivot_offset = s / 2
	book.position = Vector2((vp.x - s.x) / 2, vp.y + 40)
	book.rotation = deg_to_rad(4)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(book, "position:y", (vp.y - s.y) / 2, 0.35)
	tw.parallel().tween_property(book, "rotation", deg_to_rad(-0.6), 0.35)
	Audio.play("notebook_open", null, -6.0)
	show_page(page)
	Quests.complete("C1_NOTEBOOK_HINT")

func close() -> void:
	if not is_open:
		return
	is_open = false
	zoom.visible = false
	var vp := get_viewport().get_visible_rect().size
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(book, "position:y", vp.y + 40, 0.25)
	tw.tween_callback(func():
		book.visible = false
		dim.visible = false)
	Audio.play("notebook_close", null, -8.0)
	Game.block_input("notebook", false)
	if not Game.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_page(p: String) -> void:
	page = p
	for c in page_root.get_children():
		c.queue_free()
	for b in tabs.get_children():
		if b is Button:
			b.add_theme_color_override("font_color", UIStyle.RED if b.name == "tab_" + p else UIStyle.INK)
	Audio.play("page_flip", null, -10.0)
	call("_page_" + p)
	scroll.scroll_vertical = 0

func _h(text: String, size := 26) -> void:
	page_root.add_child(UIStyle.wlabel(text, size, UIStyle.INK, true))

func _t(text: String, size := 18, color := UIStyle.INK) -> Label:
	var l := UIStyle.wlabel(text, size, color)
	page_root.add_child(l)
	return l

func _hand(text: String, size := 28, color := Color(0.1, 0.15, 0.35)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UIStyle.hand())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_root.add_child(l)
	return l

# ------------------------------------------------------------------ pages
func _page_request() -> void:
	var lv = Game.level
	var info: Dictionary = lv.request_info() if lv and lv.has_method("request_info") else {}
	_h(tr("NB_TAB_REQUEST"))
	if info.is_empty():
		_t(tr("NB_NO_REQUEST"))
		return
	for k in ["no", "address", "client", "report", "request", "pay"]:
		if info.has(k):
			var hb := HBoxContainer.new()
			var a := UIStyle.wlabel(tr("REQ_" + k.to_upper()), 17, Color(0.4, 0.37, 0.32))
			a.custom_minimum_size = Vector2(130, 0)
			hb.add_child(a)
			var b := UIStyle.wlabel(tr(info[k]), 18)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(b)
			page_root.add_child(hb)
	if info.has("caution"):
		page_root.add_child(HSeparator.new())
		_t(tr("REQ_CAUTION"), 17, UIStyle.RED)
		_t(tr(info["caution"]), 18, UIStyle.RED)

func _page_checklist() -> void:
	_h(tr("NB_TAB_CHECKLIST"))
	var done := 0; var total := 0
	for id in Quests.order:
		if Quests.defs[id].get("optional", false) or Quests.defs[id].get("hidden", false):
			continue
		total += 1
		if Quests.is_done(id): done += 1
	_t(tr("NB_DONE_COUNT") % [done, total], 16, Color(0.35, 0.33, 0.3))
	for id in Quests.order:
		var d: Dictionary = Quests.defs[id]
		if d.get("hidden", false):
			continue
		var is_d := Quests.is_done(id)
		var act := Quests.is_active(id)
		var mark := "☑" if is_d else ("☐" if act else "·")
		var line := "%s  %s" % [mark, Quests.title(id)]
		var tc := int(d.get("target_count", 1))
		if tc == 100 and act: line += "   %d%%" % int(Quests.ratio(id) * 100)
		elif tc > 1: line += "   %d/%d" % [Quests.state[id]["progress"], tc]
		var col := Color(0.45, 0.43, 0.4) if is_d else (UIStyle.INK if act else Color(0.6, 0.58, 0.54))
		var l := _t(line, 18, col)
		if is_d:
			l.add_theme_color_override("font_color", Color(0.45, 0.43, 0.4))
	var lv = Game.level
	if lv and lv.has_method("work_memo") and lv.work_memo() != "":
		page_root.add_child(HSeparator.new())
		_hand(tr("NB_MEMO") + " " + tr(lv.work_memo()), 26, UIStyle.RED)

func _page_evidence() -> void:
	_h(tr("NB_TAB_EVIDENCE"))
	var site := Quests.chapter
	# photos
	_t(tr("NB_PHOTOS"), 19, Color(0.35, 0.32, 0.28))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	page_root.add_child(grid)
	var n := 0
	for i in Evidence.photos.size():
		var ph: Dictionary = Evidence.photos[i]
		if ph["site"] != site: continue
		n += 1
		var v := VBoxContainer.new()
		var tr_ := TextureRect.new()
		tr_.texture = ph["texture"]
		tr_.custom_minimum_size = Vector2(200, 112)
		tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr_.mouse_filter = Control.MOUSE_FILTER_STOP
		tr_.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				zoom.texture = ph["texture"]; zoom.visible = true)
		v.add_child(tr_)
		var cap := "#%d %s" % [n, ph["time"]]
		var zones: Array = ph["zones"]
		if not zones.is_empty():
			cap += " · " + ", ".join(zones.map(func(z): return tr("ZONE_" + z)))
		v.add_child(UIStyle.wlabel(cap, 13, Color(0.3, 0.28, 0.25)))
		grid.add_child(v)
	if n == 0:
		_t(tr("NB_NONE"), 16, Color(0.5, 0.48, 0.44))
	page_root.add_child(HSeparator.new())
	# records grouped by category
	for cat in Evidence.CATEGORIES:
		var list := Evidence.for_site(site).filter(func(e): return e["cat"] == cat)
		if list.is_empty(): continue
		_t(tr("EVCAT_" + cat.to_upper()), 19, Color(0.35, 0.32, 0.28))
		for e in list:
			_hand("%s  %s" % [e["time"], Evidence.text(e)], 31)
	# recordings
	var recs := Evidence.recordings.filter(func(r): return r["site"] == site)
	if not recs.is_empty():
		_t(tr("NB_RECORDINGS"), 19, Color(0.35, 0.32, 0.28))
		for r in recs:
			var hb := HBoxContainer.new()
			var b := UIStyle.flat_button("▶ " + tr(r["location_key"]) + "  " + r["time"], 18)
			b.pressed.connect(func(): Audio.play(r["sound"], null, -2.0, 0.0, "Voice"))
			hb.add_child(b)
			page_root.add_child(hb)

func _page_manual() -> void:
	_h(tr("NB_TAB_MANUAL"))
	_t(tr("MAN_INTRO"), 17)
	for t in ["A", "B", "C", "D", "E"]:
		page_root.add_child(HSeparator.new())
		var locked = t == "E" and not Game.flag("manual_E")
		_t(tr("MAN_TYPE_" + t + "_TITLE"), 21, UIStyle.RED if not locked else Color(0.5, 0.48, 0.44))
		if locked:
			_t(tr("MAN_LOCKED"), 17, Color(0.5, 0.48, 0.44))
			continue
		_t(tr("MAN_TYPE_" + t + "_SIGNS"), 17)
		_t(tr("MAN_TYPE_" + t + "_EVIDENCE"), 17, Color(0.3, 0.28, 0.25))
		_t(tr("MAN_TYPE_" + t + "_PROC"), 17)
	page_root.add_child(HSeparator.new())
	_t(tr("MAN_REMOVERS"), 17)
	_t(tr("MAN_SEAL"), 17)
	_hand(tr("MAN_HANDNOTE"), 24, Color(0.35, 0.15, 0.12))

func _page_judgement() -> void:
	_h(tr("NB_TAB_JUDGEMENT"))
	var lv = Game.level
	if lv == null or not lv.has_method("candidate_items"):
		_t(tr("NB_NO_JUDGEMENT"))
		return
	var rec := Diagnosis.get_record(Quests.chapter)
	if not rec.is_empty() and _sel["type"] == "":
		_sel = rec.duplicate(true)
	_t(tr("DX_INTRO"), 16, Color(0.35, 0.32, 0.28))
	# type
	_t(tr("DX_TYPE"), 19, UIStyle.INK)
	var types := ["A", "B", "C", "D"] + (["E"] if Game.flag("manual_E") else [])
	page_root.add_child(_choice_row(types.map(func(t): return ["TYPE_" + t, t]), "type"))
	_t(tr("DX_CAUSE"), 19, UIStyle.INK)
	var cands: Array = lv.candidate_items()
	if cands.is_empty():
		_t(tr("DX_NO_CANDIDATES"), 16, Color(0.5, 0.48, 0.44))
	else:
		page_root.add_child(_choice_row(cands.map(func(c): return [c[1], c[0]]), "cause"))
	_t(tr("DX_TREATMENT"), 19, UIStyle.INK)
	page_root.add_child(_choice_row([["TREAT_A", "A"], ["TREAT_B", "B"], ["TREAT_C", "C"], ["TREAT_D", "D"], ["TREAT_CLEAN", "clean"]], "treatment"))
	_t(tr("DX_EVIDENCE"), 19, UIStyle.INK)
	var ev := Evidence.for_site(Quests.chapter)
	if ev.is_empty():
		_t(tr("NB_NONE"), 16, Color(0.5, 0.48, 0.44))
	for e in ev:
		var cb := CheckBox.new()
		cb.text = "[%s] %s" % [tr("EVCAT_" + e["cat"].to_upper()), Evidence.text(e)]
		cb.add_theme_font_override("font", UIStyle.font())
		cb.add_theme_font_size_override("font_size", 16)
		cb.add_theme_color_override("font_color", UIStyle.INK)
		cb.add_theme_color_override("font_pressed_color", UIStyle.RED)
		cb.add_theme_color_override("font_hover_color", UIStyle.RED)
		cb.button_pressed = e["id"] in _sel["evidence"]
		var eid: String = e["id"]
		cb.toggled.connect(func(on):
			if on and not eid in _sel["evidence"]: _sel["evidence"].append(eid)
			elif not on: _sel["evidence"].erase(eid))
		page_root.add_child(cb)
	page_root.add_child(HSeparator.new())
	var sub := UIStyle.flat_button("▣ " + tr("DX_SUBMIT"), 22, UIStyle.RED)
	sub.name = "dx_submit"
	sub.pressed.connect(_submit_judgement)
	page_root.add_child(sub)
	_msg = _t("", 17, UIStyle.RED)
	if not rec.is_empty():
		_hand(tr("DX_FILED") % [tr("TYPE_" + rec["type"]), _cand_name(rec["cause"]), tr("TREAT_" + rec["treatment"].to_upper() if rec["treatment"] != "clean" else "TREAT_CLEAN")], 24)

func _cand_name(id: String) -> String:
	for c in Game.level.candidate_items():
		if c[0] == id: return tr(c[1])
	return id

func _choice_row(options: Array, field: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	var group := ButtonGroup.new()
	for o in options:
		var b := CheckBox.new()
		b.button_group = group
		b.text = tr(o[0])
		b.add_theme_font_override("font", UIStyle.font())
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", UIStyle.INK)
		b.add_theme_color_override("font_pressed_color", UIStyle.RED)
		b.add_theme_color_override("font_hover_color", UIStyle.RED)
		b.button_pressed = _sel[field] == o[1]
		var val = o[1]
		b.name = "%s_%s" % [field, val]
		b.pressed.connect(func(): _sel[field] = val)
		row.add_child(b)
	return row

func _submit_judgement() -> void:
	var err := Diagnosis.submit(Quests.chapter, _sel)
	if err != "":
		_msg.text = tr(err)
		Audio.play("ui_error", null, -8.0)
		return
	_msg.text = ""
	if Game.level.has_method("on_judgement_filed"):
		Game.level.on_judgement_filed(Diagnosis.get_record(Quests.chapter))
	show_page("judgement")

func select_for_test(sel: Dictionary) -> String:
	## used by automated tests: same path as the UI buttons
	_sel = sel.duplicate(true)
	var err := Diagnosis.submit(Quests.chapter, _sel)
	if err == "" and Game.level.has_method("on_judgement_filed"):
		Game.level.on_judgement_filed(Diagnosis.get_record(Quests.chapter))
	return err

func _page_personal() -> void:
	_h(tr("NB_TAB_PERSONAL"))
	var lv = Game.level
	var notes: Array = lv.personal_notes() if lv and lv.has_method("personal_notes") else []
	for k in Game.hidden_records:
		notes.append(Game.hidden_records[k])
	if notes.is_empty():
		_t(tr("NB_NONE"), 16, Color(0.5, 0.48, 0.44))
	for n in notes:
		_t(tr(n[0]), 19, Color(0.35, 0.32, 0.28))
		_hand(tr(n[1]), 32)
		page_root.add_child(HSeparator.new())

func _page_report() -> void:
	_h(tr("NB_TAB_REPORT"))
	var lv = Game.level
	if lv == null or not lv.has_method("report_data"):
		_t(tr("NB_NO_REPORT"))
		return
	var r: Dictionary = lv.report_data()
	for row in r["rows"]:
		var hb := HBoxContainer.new()
		var a := UIStyle.wlabel(tr(row[0]), 17, Color(0.4, 0.37, 0.32))
		a.custom_minimum_size = Vector2(220, 0)
		hb.add_child(a)
		var b := UIStyle.wlabel(str(row[1]), 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
		page_root.add_child(hb)
	# before / after photos
	var g := HBoxContainer.new()
	for ph in r.get("photos", []):
		var tr_ := TextureRect.new()
		tr_.texture = ph
		tr_.custom_minimum_size = Vector2(190, 107)
		tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		g.add_child(tr_)
	page_root.add_child(g)
	page_root.add_child(HSeparator.new())
	if r["submitted"]:
		_hand(tr("RPT_SUBMITTED"), 28, UIStyle.RED)
		return
	for m in r["missing"]:
		_t("— " + tr(m), 17, UIStyle.RED)
	var b2 := UIStyle.flat_button("▣ " + tr("RPT_SUBMIT"), 22, UIStyle.RED if r["can_submit"] else Color(0.55, 0.52, 0.48))
	b2.name = "rpt_submit"
	b2.disabled = not r["can_submit"]
	b2.pressed.connect(func():
		close()
		lv.submit_report())
	page_root.add_child(b2)
