extends Control
## Settings: display, graphics, brightness, FOV, mouse, audio, subtitles, shake, flicker, language, keys.

signal closed

var grid: GridContainer
var _rebinding := ""
var _rebind_btn: Button

func _ready() -> void:
	anchor_right = 1.0; anchor_bottom = 1.0
	offset_left = 0; offset_top = 0; offset_right = 0; offset_bottom = 0
	var bg := ColorRect.new(); bg.color = Color(0.04, 0.04, 0.045, 0.94)
	bg.anchor_right = 1.0; bg.anchor_bottom = 1.0
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.anchor_right = 1.0; sc.anchor_bottom = 1.0
	sc.offset_left = 110; sc.offset_top = 70; sc.offset_right = -110; sc.offset_bottom = -50
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	v.add_child(UIStyle.label(tr("MENU_SETTINGS"), 34, UIStyle.HUD_TEXT, true))
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	_toggle("SET_FULLSCREEN", "fullscreen")
	_options("SET_RESOLUTION", "resolution", [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)], func(r): return "%dx%d" % [r.x, r.y])
	_options("SET_QUALITY", "quality", [0, 1, 2], func(q): return tr(["SET_LOW", "SET_MEDIUM", "SET_HIGH"][q]))
	_slider("SET_BRIGHTNESS", "brightness", 0.6, 1.6, 0.05)
	_slider("SET_FOV", "fov", 60.0, 95.0, 1.0)
	_slider("SET_SENS", "sensitivity", 0.03, 0.4, 0.01)
	_toggle("SET_INVERT_Y", "invert_y")
	_slider("SET_VOL_MASTER", "vol_master", 0.0, 1.0, 0.05)
	_slider("SET_VOL_SFX", "vol_sfx", 0.0, 1.0, 0.05)
	_slider("SET_VOL_VOICE", "vol_voice", 0.0, 1.0, 0.05)
	_slider("SET_VOL_AMB", "vol_ambience", 0.0, 1.0, 0.05)
	_options("SET_SUB_SIZE", "subtitle_size", [0, 1, 2], func(q): return tr(["SET_SMALL", "SET_MEDIUM", "SET_LARGE"][q]))
	_slider("SET_SHAKE", "screen_shake", 0.0, 1.0, 0.1)
	_toggle("SET_REDUCE_FLICKER", "reduce_flicker")
	_toggle("SET_HINTS", "hints")
	_options("SET_MARKER", "marker", [2, 1, 0], func(q): return tr(["SET_MARKER_OFF", "SET_MARKER_STUCK", "SET_MARKER_ALWAYS"][q]))
	_options("SET_LANGUAGE", "language", ["ko", "en", "ja"], func(l): return {"ko": "한국어", "en": "English", "ja": "日本語"}[l])
	v.add_child(UIStyle.label(tr("SET_KEYS"), 24, UIStyle.HUD_TEXT, true))
	var kg := GridContainer.new(); kg.columns = 2
	kg.add_theme_constant_override("h_separation", 40)
	v.add_child(kg)
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "crouch", "interact", "rotate_item", "drop_item", "flashlight", "notebook", "camera_tool", "holster", "help"]:
		var kl := UIStyle.label(tr("KEY_" + a.to_upper()), 18, UIStyle.HUD_DIM)
		kl.custom_minimum_size = Vector2(300, 30)
		kg.add_child(kl)
		var b := UIStyle.flat_button(Settings.key_name(a), 18, UIStyle.HUD_TEXT)
		b.pressed.connect(func():
			_rebinding = a; _rebind_btn = b; b.text = tr("SET_PRESS_KEY"))
		kg.add_child(b)
	var back := UIStyle.flat_button("← " + tr("UI_BACK"), 24, UIStyle.HUD_TEXT)
	back.pressed.connect(func():
		closed.emit()
		queue_free())
	v.add_child(back)

func _input(event: InputEvent) -> void:
	if _rebinding != "" and event is InputEventKey and event.pressed:
		Settings.rebind(_rebinding, event.physical_keycode)
		_rebind_btn.text = Settings.key_name(_rebinding)
		_rebinding = ""
		get_viewport().set_input_as_handled()

func _row(key: String) -> void:
	var l := UIStyle.label(tr(key), 19, UIStyle.HUD_DIM)
	l.custom_minimum_size = Vector2(300, 34)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grid.add_child(l)

func _toggle(key: String, sk: String) -> void:
	_row(key)
	var c := CheckButton.new()
	c.button_pressed = Settings.get_v(sk)
	c.toggled.connect(func(on): Settings.set_v(sk, on))
	grid.add_child(c)

func _slider(key: String, sk: String, mn: float, mx: float, step: float) -> void:
	_row(key)
	var h := HBoxContainer.new()
	var s := HSlider.new()
	s.min_value = mn; s.max_value = mx; s.step = step
	s.value = float(Settings.get_v(sk))
	s.custom_minimum_size = Vector2(360, 24)
	var l := UIStyle.label("%.2f" % s.value, 16, UIStyle.HUD_TEXT)
	l.custom_minimum_size = Vector2(60, 0)
	s.value_changed.connect(func(val):
		l.text = "%.2f" % val
		Settings.set_v(sk, val))
	h.add_child(s); h.add_child(l)
	grid.add_child(h)

func _options(key: String, sk: String, opts: Array, fmt: Callable) -> void:
	_row(key)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(360, 34)
	for i in opts.size():
		ob.add_item(fmt.call(opts[i]), i)
		if opts[i] == Settings.get_v(sk): ob.select(i)
	ob.item_selected.connect(func(i): Settings.set_v(sk, opts[i]))
	grid.add_child(ob)
