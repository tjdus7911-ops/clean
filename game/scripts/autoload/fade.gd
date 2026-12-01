extends CanvasLayer
## Full-screen fade + chapter title cards.
var rect: ColorRect
var title: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	rect = ColorRect.new()
	rect.color = Color(0, 0, 0, 0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	title = Label.new()
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.85, 0.83, 0.78))
	title.modulate.a = 0
	add_child(title)

func fade_out(t := 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 1.0, t)
	await tw.finished

func fade_in(t := 0.8) -> void:
	var tw := create_tween()
	tw.tween_property(rect, "color:a", 0.0, t)
	await tw.finished

func set_black(on: bool) -> void:
	rect.color.a = 1.0 if on else 0.0

func show_title(text: String, sub := "", hold := 2.5) -> void:
	title.text = text + ("\n\n" + sub if sub != "" else "")
	var tw := create_tween()
	tw.tween_property(title, "modulate:a", 1.0, 0.8)
	tw.tween_interval(hold)
	tw.tween_property(title, "modulate:a", 0.0, 0.8)
	await tw.finished

func flash(color := Color(1, 1, 1), t := 0.12) -> void:
	var c := rect.color
	rect.color = Color(color.r, color.g, color.b, 0.55)
	var tw := create_tween()
	tw.tween_property(rect, "color", Color(c.r, c.g, c.b, 0.0), t)
