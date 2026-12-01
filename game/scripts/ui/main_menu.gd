extends Node3D
## Main menu over a slow, dark view of the Saebyeok office.

var box: VBoxContainer
var panel: Control
var cam: Camera3D
var _t := 0.0

func _ready() -> void:
	Game.level = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	var w: Node3D = load("res://assets/models/levels/office.glb").instantiate()
	add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.45, 0.5)
	env.ambient_light_energy = 0.05
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.glow_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.7
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	for p in [Vector3(2.0, 2.3, -5.6), Vector3(8.5, 2.5, -5.6)]:
		var l := OmniLight3D.new(); l.position = p; l.omni_range = 6; l.light_energy = 1.0
		l.light_color = Color(0.85, 0.95, 0.92); l.shadow_enabled = true
		add_child(l)
	var lamp := OmniLight3D.new(); lamp.position = Vector3(7.4, 1.6, -1.5); lamp.light_color = Color(1, 0.2, 0.15); lamp.light_energy = 0.4; lamp.omni_range = 3
	add_child(lamp)
	cam = Camera3D.new(); cam.fov = 60; add_child(cam); cam.current = true
	cam.position = Vector3(4.2, 1.55, -0.8)
	cam.look_at(Vector3(7.6, 1.1, -1.5))
	var ui := CanvasLayer.new(); add_child(ui)
	var shade := ColorRect.new(); shade.color = Color(0, 0, 0, 0.35); shade.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(shade)
	var title := UIStyle.label(tr("TITLE_GAME"), 64, Color(0.86, 0.84, 0.78), true)
	title.position = Vector2(120, 150)
	ui.add_child(title)
	var sub := UIStyle.label("TRACES", 18, Color(0.6, 0.58, 0.54))
	sub.position = Vector2(124, 240)
	ui.add_child(sub)
	box = VBoxContainer.new()
	box.position = Vector2(120, 380)
	box.add_theme_constant_override("separation", 6)
	ui.add_child(box)
	_add("MENU_NEW", func(): Game.new_game())
	var cont := _add("MENU_CONTINUE", func(): SaveManager.load_game())
	cont.disabled = not SaveManager.has_save()
	_add("MENU_CHAPTERS", _chapters)
	_add("MENU_SETTINGS", _settings)
	_add("MENU_CREDITS", _credits)
	_add("MENU_QUIT", func(): get_tree().quit())
	var ver := UIStyle.label("v1 build · " + Time.get_date_string_from_system(), 14, Color(0.45, 0.44, 0.42))
	ver.position = Vector2(124, 1020)
	ui.add_child(ver)
	panel = Control.new(); panel.set_anchors_preset(Control.PRESET_FULL_RECT); panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

func _chapters() -> void:
	_clear_panel()
	var v := VBoxContainer.new(); v.position = Vector2(720, 380); panel.add_child(v)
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
	var s = load("res://scripts/ui/settings_menu.gd").new()
	panel.add_child(s)
	s.closed.connect(_clear_panel)

func _credits() -> void:
	_clear_panel()
	var l := UIStyle.label(tr("CREDITS_TEXT"), 20, Color(0.8, 0.78, 0.74))
	l.position = Vector2(720, 380)
	l.custom_minimum_size = Vector2(900, 0)
	panel.add_child(l)

func _process(delta: float) -> void:
	_t += delta
	cam.position = Vector3(4.2 + sin(_t * 0.05) * 0.4, 1.55 + sin(_t * 0.13) * 0.02, -0.8)
	cam.look_at(Vector3(7.6, 1.1, -1.5))
