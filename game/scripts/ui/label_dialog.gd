extends CanvasLayer
## Writing the seal label: the player chooses which object they sealed (from inspected candidates).

var panel: PanelContainer
var box: ContainmentBox
var list: VBoxContainer

func _ready() -> void:
	layer = 25
	add_to_group("label_dialog")
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.paper_box())
	panel.visible = false
	add_child(panel)
	list = VBoxContainer.new()
	panel.add_child(list)

func open(b: ContainmentBox) -> void:
	box = b
	for c in list.get_children(): c.queue_free()
	list.add_child(UIStyle.label(tr("LABEL_TITLE"), 22, UIStyle.INK, true))
	list.add_child(UIStyle.wlabel(tr("LABEL_HINT"), 16, Color(0.35, 0.32, 0.28), false, 480))
	var opts: Array = Game.level.label_options() if Game.level.has_method("label_options") else []
	for o in opts:
		var bt := UIStyle.flat_button(tr(o), 20)
		bt.name = "label_" + o
		bt.pressed.connect(func(): choose(o))
		list.add_child(bt)
	var cancel := UIStyle.flat_button(tr("UI_CANCEL"), 18, Color(0.45, 0.42, 0.38))
	cancel.pressed.connect(close)
	list.add_child(cancel)
	panel.visible = true
	var vp := get_viewport().get_visible_rect().size
	panel.position = vp / 2 - Vector2(260, 180)
	panel.custom_minimum_size = Vector2(520, 0)
	Game.block_input("label", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func choose(key: String) -> void:
	box.write_label(key)
	close()

func close() -> void:
	panel.visible = false
	Game.block_input("label", false)
	if not Game.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
