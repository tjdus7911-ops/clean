extends RefCounted
class_name UIStyle
## Shared fonts/colours. Plain, document-like styling (no dashboard cards / gradients).

const INK := Color(0.13, 0.12, 0.11)
const PAPER := Color(0.91, 0.88, 0.80)
const PAPER_DARK := Color(0.83, 0.79, 0.70)
const RED := Color(0.66, 0.12, 0.08)
const HUD_TEXT := Color(0.88, 0.87, 0.82)
const HUD_DIM := Color(0.62, 0.61, 0.57)

static var _fonts := {}

static func font(bold := false) -> Font:
	var k := "b" if bold else "r"
	if not _fonts.has(k):
		_fonts[k] = load("res://assets/fonts/NotoSansCJK-Bold.ttc" if bold else "res://assets/fonts/NotoSansCJK-Regular.ttc")
	return _fonts[k]

static func hand() -> Font:
	if not _fonts.has("h"):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/NanumPen.ttf")
		f.fallbacks = [load("res://assets/fonts/NotoSansCJK-Regular.ttc")]
		_fonts["h"] = f
	return _fonts["h"]

static func label(text: String, size := 18, color := INK, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(bold))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	# no wrapping by default: a wrapping label with no width collapses to one character per line
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

static func wlabel(text: String, size := 18, color := INK, bold := false, min_width := 0.0) -> Label:
	## wrapping label - only for labels whose width comes from a container or min_width
	var l := label(text, size, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if min_width > 0:
		l.custom_minimum_size.x = min_width
	return l

static func shadowed(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 4)
	return l

static func flat_button(text: String, size := 20, color := INK) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_override("font", font(false))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", RED)
	b.add_theme_color_override("font_focus_color", RED)
	b.add_theme_color_override("font_pressed_color", RED)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	return b

static func paper_box(color := PAPER) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = Color(0.55, 0.5, 0.42)
	sb.set_border_width_all(1)
	sb.content_margin_left = 18; sb.content_margin_right = 18
	sb.content_margin_top = 14; sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	return sb
