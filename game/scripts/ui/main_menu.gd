extends Node3D
## Main menu over a slow, dark view of the Saebyeok office.

var box: VBoxContainer
var menu_root: VBoxContainer
var panel: Control
var cam: Camera3D
var _t := 0.0

func _ready() -> void:
	Game.level = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	var w: Node3D = load("res://assets/models/levels/office.glb").instantiate()
	add_child(w)
	# gameplay placement planes (stains, UV marks) carry a debug material - not part of the backdrop
	for m in w.find_children("*", "MeshInstance3D", true, false):
		var nm := String(m.name)
		if nm.begins_with("STAIN_") or nm.begins_with("UVT_") or nm.begins_with("WP_") or nm.begins_with("BEHIND_"):
			m.visible = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.55)
	env.ambient_light_energy = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.glow_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.75
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	# the office after hours: the four ceiling fluorescents (cold) and the CEO's desk lamp (warm)
	for p in [Vector3(2.0, 2.3, -3.5), Vector3(5.0, 2.3, -3.5), Vector3(2.0, 2.3, -5.6), Vector3(5.0, 2.3, -5.6)]:
		var l := OmniLight3D.new(); l.position = p; l.omni_range = 6.0; l.light_energy = 0.55
		l.light_color = Color(0.85, 0.95, 0.92); l.shadow_enabled = true
		add_child(l)
	var lamp := OmniLight3D.new(); lamp.position = Vector3(2.35, 1.05, -5.96); lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.2; lamp.omni_range = 2.5
	add_child(lamp)
	cam = Camera3D.new(); cam.fov = 58; add_child(cam); cam.current = true
	_place_cam()
	var ui := CanvasLayer.new(); add_child(ui)
	# readable left column: dark fade behind the menu text
	var fade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.88)); grad.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill_to = Vector2(1, 0)
	fade.texture = gt
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.anchor_bottom = 1.0; fade.anchor_right = 0.0
	fade.offset_right = 900
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	menu_root = VBoxContainer.new()
	menu_root.anchor_top = 0.0; menu_root.anchor_bottom = 1.0
	menu_root.offset_left = 110; menu_root.offset_top = 120; menu_root.offset_bottom = -60; menu_root.offset_right = 760
	menu_root.add_theme_constant_override("separation", 6)
	ui.add_child(menu_root)
	var title := UIStyle.label(tr("TITLE_GAME"), 64, Color(0.88, 0.86, 0.8), true)
	menu_root.add_child(title)
	var sub := UIStyle.label(tr("MENU_SUBTITLE"), 18, Color(0.62, 0.6, 0.56))
	menu_root.add_child(sub)
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 70); menu_root.add_child(gap)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	menu_root.add_child(box)
	_add("MENU_NEW", func(): Game.new_game())
	var cont := _add("MENU_CONTINUE", func(): SaveManager.load_game())
	cont.disabled = not SaveManager.has_save()
	_add("MENU_CHAPTERS", _chapters)
	_add("MENU_SETTINGS", _settings)
	_add("MENU_CREDITS", _credits)
	_add("MENU_QUIT", func(): get_tree().quit())
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; menu_root.add_child(sp)
	var ver := UIStyle.label("build v5", 14, Color(0.45, 0.44, 0.42))
	menu_root.add_child(ver)
	panel = Control.new(); panel.anchor_right = 1.0; panel.anchor_bottom = 1.0; panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel)
	Audio.ambience("amb_office", -14.0, 3.0)
	Fade.fade_in(1.2)

func _add(key: String, cb: Callable) -> Button:
	var b := UIStyle.flat_button(tr(key), 28, Color(0.86, 0.84, 0.78))
	b.name = key
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.39, 0.37))
	b.pressed.connect(func():
		Audio.play("ui_click", null, -10.0)
		cb.call())
	box.add_child(b)
	return b

func _clear_panel() -> void:
	for c in panel.get_children(): c.queue_free()

func _side_box() -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.025, 0.86)
	sb.content_margin_left = 34; sb.content_margin_right = 34; sb.content_margin_top = 26; sb.content_margin_bottom = 26
	pc.add_theme_stylebox_override("panel", sb)
	pc.offset_left = 640; pc.offset_top = 300
	panel.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	return v

func _chapters() -> void:
	_clear_panel()
	var v := _side_box()
	for ch in ["prologue", "ch1", "ch2", "ch3", "ch4", "ch5"]:
		var ok = ch == "prologue" or (ch == "ch1" and Achievements.is_unlocked("ACH_FIRST_DAY"))
		var dev = ch in ["ch2", "ch3", "ch4", "ch5"]
		var label := tr("CHAPTER_" + ch) + ("   — " + tr("MENU_COMING_SOON") if dev else ("" if ok else "   — " + tr("MENU_LOCKED")))
		var b := UIStyle.flat_button(label, 22, Color(0.86, 0.84, 0.78))
		b.disabled = not ok
		b.add_theme_color_override("font_disabled_color", Color(0.42, 0.41, 0.39))
		b.pressed.connect(func():
			Game.new_game() if ch == "prologue" else _start_chapter(ch))
		v.add_child(b)

func _start_chapter(ch: String) -> void:
	Game.flags.clear()
	Quests.reset_all(); Evidence.reset(); Anomaly.reset(); Diagnosis.reset(); Containment.reset(); Horror.reset()
	Game.start_time_msec = Time.get_ticks_msec()
	Game.goto_chapter(ch)

func _settings() -> void:
	_clear_panel()
	menu_root.visible = false          # settings take the whole screen
	var s = load("res://scripts/ui/settings_menu.gd").new()
	panel.add_child(s)
	s.closed.connect(func():
		menu_root.visible = true
		_clear_panel())

func _credits() -> void:
	_clear_panel()
	var v := _side_box()
	v.add_child(UIStyle.wlabel(tr("CREDITS_TEXT"), 20, Color(0.8, 0.78, 0.74), false, 700))

func _place_cam() -> void:
	# slow drift near the entrance, looking across the staff desk toward the CEO's corner
	cam.position = Vector3(6.4 + sin(_t * 0.05) * 0.35, 1.6 + sin(_t * 0.13) * 0.02, -1.4)
	cam.look_at(Vector3(2.4, 1.05, -5.6))

func _process(delta: float) -> void:
	_t += delta
	_place_cam()
