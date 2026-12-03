extends Node
## Player settings + input map (rebindable). Saved to user://settings.cfg

signal changed

const PATH := "user://settings.cfg"

var values := {
	"fullscreen": true,
	"resolution": Vector2i(1920, 1080),
	"quality": 2,            # 0 low, 1 medium, 2 high
	"brightness": 1.0,
	"fov": 72.0,
	"sensitivity": 0.12,
	"vol_master": 0.9,
	"vol_sfx": 1.0,
	"vol_voice": 1.0,
	"vol_ambience": 0.9,
	"subtitle_size": 1,      # 0 small, 1 medium, 2 large
	"screen_shake": 1.0,
	"reduce_flicker": false,
	"language": "ko",
	"invert_y": false,
	"hints": true,
	"marker": 2,             # objective marker: 0 off, 1 when stuck (after 45 s), 2 always
}

const DEFAULT_KEYS := {
	"move_forward": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
	"sprint": [KEY_SHIFT], "crouch": [KEY_CTRL], "interact": [KEY_E], "rotate_item": [KEY_R],
	"drop_item": [KEY_G], "flashlight": [KEY_F], "notebook": [KEY_TAB], "camera_tool": [KEY_C],
	"phone": [KEY_M], "pause": [KEY_ESCAPE], "help": [KEY_H],
	"tool_1": [KEY_1], "tool_2": [KEY_2], "tool_3": [KEY_3], "tool_4": [KEY_4], "tool_5": [KEY_5],
	"tool_6": [KEY_6], "tool_7": [KEY_7], "tool_8": [KEY_8], "holster": [KEY_Q],
}
const MOUSE_ACTIONS := {"use": MOUSE_BUTTON_LEFT, "alt_use": MOUSE_BUTTON_RIGHT,
	"tool_next": MOUSE_BUTTON_WHEEL_DOWN, "tool_prev": MOUSE_BUTTON_WHEEL_UP}

var keys := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	keys = DEFAULT_KEYS.duplicate(true)
	load_settings()
	_build_input_map()
	apply()

func _build_input_map() -> void:
	for action in keys:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	for action in MOUSE_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_ACTIONS[action]
		InputMap.action_add_event(action, mb)

func rebind(action: String, keycode: int) -> void:
	keys[action] = [keycode]
	_build_input_map()
	save_settings()

func key_name(action: String) -> String:
	if MOUSE_ACTIONS.has(action):
		return {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB"}.get(MOUSE_ACTIONS[action], "Wheel")
	if keys.has(action) and keys[action].size() > 0:
		return OS.get_keycode_string(keys[action][0])
	return "?"

func get_v(k: String):
	return values.get(k)

func set_v(k: String, v) -> void:
	values[k] = v
	apply()
	save_settings()

func apply() -> void:
	var lang: String = values.language
	if lang == "":
		var sys := OS.get_locale_language()
		lang = "ko"
	TranslationServer.set_locale(lang)
	if not Engine.is_editor_hint() and DisplayServer.get_name() != "headless" and not OS.has_feature("autotest"):
		if values.fullscreen:
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_size(values.resolution)
	for bus in ["Master", "SFX", "Voice", "Ambience"]:
		var idx := AudioServer.get_bus_index(bus)
		if idx >= 0:
			var key = {"Master": "vol_master", "SFX": "vol_sfx", "Voice": "vol_voice", "Ambience": "vol_ambience"}[bus]
			AudioServer.set_bus_volume_db(idx, linear_to_db(max(0.0001, float(values[key]))))
	changed.emit()

func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in values:
		cf.set_value("settings", k, values[k])
	for a in keys:
		cf.set_value("keys", a, keys[a])
	cf.save(PATH)

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for k in values:
		if cf.has_section_key("settings", k):
			values[k] = cf.get_value("settings", k)
	for a in keys:
		if cf.has_section_key("keys", a):
			keys[a] = cf.get_value("keys", a)
