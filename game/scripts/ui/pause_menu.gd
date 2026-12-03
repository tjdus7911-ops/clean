extends CanvasLayer
## Esc pause menu: resume / settings / load last checkpoint / main menu.

var root: Control
var box: VBoxContainer
var settings_panel: Node

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = ColorRect.new()
	(root as ColorRect).color = Color(0, 0, 0, 0.72)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	box = VBoxContainer.new()
	box.position = Vector2(120, 260)
	box.add_theme_constant_override("separation", 10)
	root.add_child(box)
	box.add_child(UIStyle.label(tr("PAUSE_TITLE"), 34, UIStyle.HUD_TEXT, true))
	for item in [["PAUSE_RESUME", resume], ["PAUSE_GUIDE", _guide], ["MENU_SETTINGS", _settings], ["PAUSE_LOAD", _load], ["PAUSE_MAIN", _main]]:
		var b := UIStyle.flat_button(tr(item[0]), 24, UIStyle.HUD_TEXT)
		b.pressed.connect(item[1])
		box.add_child(b)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if root.visible:
			if settings_panel and is_instance_valid(settings_panel):
				settings_panel.queue_free(); settings_panel = null; box.visible = true
			else:
				resume()
		elif not Game.ui_blockers.has("notebook") and not Game.ui_blockers.has("label"):
			pause()
		get_viewport().set_input_as_handled()

func pause() -> void:
	root.visible = true
	box.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Game.block_input("pause", true)

func resume() -> void:
	root.visible = false
	get_tree().paused = false
	Game.block_input("pause", false)
	if not Game.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _guide() -> void:
	var g = get_tree().get_first_node_in_group("controls_guide")
	if g: g.toggle()

func _settings() -> void:
	box.visible = false
	settings_panel = load("res://scripts/ui/settings_menu.gd").new()
	settings_panel.closed.connect(func():
		settings_panel = null
		box.visible = true)
	root.add_child(settings_panel)

func _load() -> void:
	resume()
	SaveManager.load_game()

func _main() -> void:
	resume()
	Game.to_main_menu()
