## The look of Annihila's own screens: dark translucent panels, thin bronze lines,
## Cinzel for titles and DM Sans for everything that has to be read. One theme,
## made in code, for the opening and the character creator.
class_name HouseStyle
extends RefCounted

const INK := Color("f4ead4")
const QUIET := Color("b9ad97")
const GOLD := Color("e2b866")
const BRONZE := Color("8f6d3c")
const NIGHT := Color(0.043, 0.047, 0.067, 0.80)
const DEEP := Color(0.02, 0.022, 0.035, 0.62)
const WARN := Color("e79a7a")

static var _theme: Theme
static var _titles: Font
static var _words: Font


static func titles() -> Font:
	if _titles == null:
		_titles = _weight(load("res://assets/fonts/cinzel.woff2"), 560)
	return _titles


static func words() -> Font:
	if _words == null:
		_words = _weight(load("res://assets/fonts/dm-sans.woff2"), 440)
	return _words


static func _weight(font: Font, weight: int) -> Font:
	var v := FontVariation.new()
	v.base_font = font
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return v


static func box(fill: Color, line := Color.TRANSPARENT, width := 0, margin := 0, corner := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(width)
	s.set_corner_radius_all(corner)
	s.set_content_margin_all(margin)
	s.anti_aliasing_size = 0.7
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = words()
	t.default_font_size = 19
	t.set_color("font_color", "Label", INK)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_constant("shadow_offset_x", "Label", 0)
	# The ring that says where the keyboard or controller is.
	var ring := box(Color.TRANSPARENT, GOLD, 2, 0, 4)
	ring.set_expand_margin_all(3)
	for kind: String in ["Button", "OptionButton", "CheckButton", "LineEdit"]:
		t.set_stylebox("focus", kind, ring)
		t.set_color("font_color", kind, INK)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, GOLD)
		t.set_color("font_hover_pressed_color", kind, GOLD)
		t.set_color("font_focus_color", kind, INK)
		t.set_color("font_disabled_color", kind, Color(QUIET, 0.45))
	for kind: String in ["Button", "OptionButton"]:
		t.set_stylebox("normal", kind, padded(box(Color(1, 1, 1, 0.045), Color(BRONZE, 0.55), 1), 14, 7))
		t.set_stylebox("hover", kind, padded(box(Color(GOLD, 0.13), Color(GOLD, 0.8), 1), 14, 7))
		t.set_stylebox("pressed", kind, padded(box(Color(GOLD, 0.20), GOLD, 1), 14, 7))
		t.set_stylebox("hover_pressed", kind, padded(box(Color(GOLD, 0.26), GOLD, 1), 14, 7))
		t.set_stylebox("disabled", kind, padded(box(Color(1, 1, 1, 0.02), Color(BRONZE, 0.22), 1), 14, 7))
	t.set_stylebox("normal", "LineEdit", padded(box(DEEP, Color(BRONZE, 0.7), 1), 12, 8))
	t.set_color("font_placeholder_color", "LineEdit", Color(QUIET, 0.6))
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_stylebox("panel", "PanelContainer", box(NIGHT, Color(BRONZE, 0.6), 1, 22, 4))
	var track := box(Color(1, 1, 1, 0.14), Color.TRANSPARENT, 0, 0, 2)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", StyleBoxEmpty.new())
	t.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxEmpty.new())
	t.set_icon("grabber", "HSlider", _diamond(20, INK))
	t.set_icon("grabber_highlight", "HSlider", _diamond(24, GOLD))
	t.set_icon("grabber_disabled", "HSlider", _diamond(18, QUIET))
	t.set_stylebox("focus", "HSlider", ring)
	for kind: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", kind, padded(box(Color(1, 1, 1, 0.05), Color.TRANSPARENT, 0, 0, 3), 3, 0))
		for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(state, kind, padded(box(Color(BRONZE, 0.8) if state == "grabber" else GOLD, Color.TRANSPARENT, 0, 0, 3), 3, 3))
	t.set_stylebox("panel", "PopupMenu", box(Color(0.05, 0.055, 0.075, 0.97), Color(BRONZE, 0.8), 1, 8, 4))
	t.set_stylebox("hover", "PopupMenu", box(Color(GOLD, 0.18)))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_font_size("font_size", "PopupMenu", 19)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.05, 0.055, 0.075, 0.97), Color(BRONZE, 0.8), 1, 8, 3))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 17)
	_theme = t
	return t


static func padded(s: StyleBoxFlat, across: int, down: int) -> StyleBoxFlat:
	s.content_margin_left = across
	s.content_margin_right = across
	s.content_margin_top = down
	s.content_margin_bottom = down
	return s


static func _diamond(size: int, color: Color) -> Texture2D:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><path d='M12 1.5 L22.5 12 L12 22.5 L1.5 12Z' fill='#0b0c11'/><path d='M12 4 L20 12 L12 20 L4 12Z' fill='#%s'/></svg>" % color.to_html(false)
	return picture(svg, size / 24.0)


static func picture(svg: String, scale: float) -> ImageTexture:
	var image := Image.new()
	image.load_svg_from_string(svg, scale)
	return ImageTexture.create_from_image(image)


## Small line drawings on a 24-unit square, all with one weight of line.
const GLYPHS := {
	"species": "<circle cx='12' cy='6.5' r='3.5'/><path d='M5 21c0-5 3-8 7-8s7 3 7 8'/><path d='M2.5 15.5c.6-2.2 1.8-3.6 3.5-4.2M21.5 15.5c-.6-2.2-1.8-3.6-3.5-4.2'/>",
	"ancestry": "<path d='M12 21V9M12 13C8 13 6 10.500 6 6c4 0 6 2.500 6 7ZM12 17c4 0 6-2.500 6-7-4 0-6 2.500-6 7Z'/><path d='M8 21h8'/>",
	"presence": "<path d='M4 4c2.500 1.200 5.500 1.200 8 0 2.500 1.200 5.500 1.200 8 0v7c0 5-3.500 8.500-8 10-4.500-1.500-8-5-8-10Z'/><path d='M8.500 10h1.500M14 10h1.500M9 15c2 1.300 4 1.300 6 0'/>",
	"face": "<path d='M6 9c0-4 2.500-6.500 6-6.500S18 5 18 9c0 6-2.500 12-6 12S6 15 6 9Z'/><path d='M9 10.500h1.500M13.500 10.500H15M12 11v3.500M10.300 17h3.400'/>",
	"eyes": "<path d='M2 12c3-4.700 6.300-7 10-7s7 2.300 10 7c-3 4.700-6.300 7-10 7s-7-2.300-10-7Z'/><circle cx='12' cy='12' r='3.300'/><circle cx='12' cy='12' r='.6'/>",
	"body": "<circle cx='12' cy='4.500' r='2.500'/><path d='M7 9.500h10M12 9.500v6M7 9.500 5.500 15M17 9.500l1.500 5.500M12 15.500 9 22M12 15.500l3 6.500'/>",
	"hair": "<path d='M5 21c-1-8 0-18 7-18s8 10 7 18'/><path d='M9 21c.5-5-.5-7-.5-10C11 11 14 9.500 15 7.500c0 4 1 8 0 13.500'/>",
	"surface": "<path d='M12 2.500c3.500 4.200 6 7.500 6 11a6 6 0 0 1-12 0c0-3.500 2.500-6.800 6-11Z'/><path d='M9.200 14a3 3 0 0 0 2.800 3'/>",
	"undead": "<path d='M5 11c0-5 3-8 7-8s7 3 7 8c0 2.200-.8 3.800-2.300 4.800V20H7.300v-4.200C5.800 14.800 5 13.200 5 11Z'/><circle cx='9.300' cy='11.300' r='1.600'/><circle cx='14.700' cy='11.300' r='1.600'/><path d='M10.500 20v-2.500M13.500 20v-2.500'/>",
	"clothing": "<path d='M9 3 4 6l1.500 5L8 10v11h8V10l2.500 1L20 6l-5-3c-.7 1.500-1.700 2.200-3 2.200S9.700 4.500 9 3Z'/>",
	"voice": "<path d='M5 9.500v5M9 6v12M13 8.500v7M17 4.500v15M21 10v4'/>",
	"identity": "<path d='M4 20c5-1 13-8 16-16-8 2-14 8-15 13'/><path d='M4 20l6.500-7'/>",
	"undo": "<path d='M8 5 3.500 9.500 8 14'/><path d='M4 9.500h9.500a6 6 0 0 1 0 12H9'/>",
	"redo": "<path d='m16 5 4.500 4.500L16 14'/><path d='M20 9.500h-9.500a6 6 0 0 0 0 12H15'/>",
	"dice": "<path d='M12 2.500 20.500 7v10L12 21.500 3.500 17V7Z'/><path d='M3.500 7 12 11.500 20.500 7M12 11.500v10'/><circle cx='12' cy='7' r='.5'/><circle cx='7.700' cy='14.500' r='.5'/><circle cx='16.300' cy='13' r='.5'/><circle cx='16.300' cy='16.500' r='.5'/>",
	"reset": "<path d='M4 12a8 8 0 1 0 2.600-5.900'/><path d='M4 3.500V8h4.500'/>",
	"left": "<path d='M15 4.500 7.500 12l7.500 7.500'/>", "right": "<path d='M9 4.500 16.500 12 9 19.500'/>",
	"light": "<circle cx='12' cy='12' r='4'/><path d='M12 2v2.500M12 19.500V22M2 12h2.500M19.500 12H22M5 5l1.700 1.700M17.300 17.300 19 19M19 5l-1.700 1.700M6.700 17.300 5 19'/>",
	"full": "<circle cx='12' cy='4.500' r='2'/><path d='M12 7v8M8 10h8M12 15l-3 7M12 15l3 7'/>",
	"upper": "<circle cx='12' cy='7' r='3.200'/><path d='M4 21c0-5 3-8 8-8s8 3 8 8'/>",
	"lower": "<path d='M8 3v8l-1 9H4.500M16 3v8l1 9h2.500M8 3h8'/>",
	"portrait": "<path d='M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4'/><circle cx='12' cy='10.500' r='3'/><path d='M7.500 17.500c.7-2.300 2.300-3.500 4.500-3.500s3.800 1.200 4.500 3.500'/>",
	"free": "<path d='M4 12c0-2.500 3.500-4 8-4s8 1.500 8 4-3.500 4-8 4'/><path d='M14.500 13 12 16l2.500 3'/>",
	"walk": "<circle cx='13' cy='4' r='2'/><path d='M12.500 8 11 14l3.500 3 .5 5M11 14l-3.500 7.500M12.500 8 8 10.500 7 14M12.500 8l3 3.500 3 .5'/>",
	"horizon": "<path d='M2 18 8 9l4 5 3.500-5L22 18'/><path d='M2 21h20'/><circle cx='17' cy='5' r='1.800'/>",
	"play": "<path d='M8 5v14l11-7Z'/>", "search": "<circle cx='10.500' cy='10.500' r='6.500'/><path d='m15.500 15.500 5.500 5.500'/>",
	"look": "<path d='M6 3h12v18l-6-4.500L6 21Z'/>", "check": "<path d='m4.500 12.500 5 5 10-11'/>", "gear": "<circle cx='12' cy='12' r='3'/><path d='M12 3v3M12 18v3M3 12h3M18 12h3M5.600 5.600l2.100 2.100M16.300 16.300l2.100 2.100M18.400 5.600l-2.100 2.100M7.700 16.300l-2.100 2.100'/>",
}
static var _glyphs := {}

static func glyph(id: String, scale := 2.5) -> Texture2D:
	var key := "%s %.1f" % [id, scale]
	if not _glyphs.has(key):
		_glyphs[key] = picture("<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='#ffffff' stroke-width='1.5' stroke-linecap='round' stroke-linejoin='round'>%s</svg>" % GLYPHS[id], scale)
	return _glyphs[key]


# --- Parts used by every screen ----------------------------------------------------------

static func title(text: String, size := 30, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", titles())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func text(what: String, size := 18, color := QUIET, wrap := false) -> Label:
	var l := Label.new()
	l.text = what
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 100
	return l


static func button(words_: String, action: Callable, glyph_id := "", tip := "") -> Button:
	var b := Button.new()
	b.text = words_
	b.tooltip_text = tip
	if glyph_id:
		b.icon = glyph(glyph_id)
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_constant_override("h_separation", 10)
	b.pressed.connect(action)
	return b


## A small square button that is only a drawing. Always says what it does.
static func small(glyph_id: String, tip: String, action: Callable, side := 44) -> Button:
	var b := button("", action, glyph_id, tip)
	b.custom_minimum_size = Vector2(side, side)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.accessibility_name = tip
	return b


## Darkness from the left edge, so that words can stand on any sky.
static func shade(across: float, depth: float) -> TextureRect:
	var fade := Gradient.new()
	fade.set_color(0, Color(0.02, 0.022, 0.035, depth))
	fade.set_color(1, Color(0.02, 0.022, 0.035, 0.0))
	var picture_ := GradientTexture2D.new()
	picture_.gradient = fade
	picture_.width = 256
	picture_.height = 4
	var r := TextureRect.new()
	r.texture = picture_
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.anchor_right = across
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A thin line with a diamond at its middle.
static func rule(width := 0.0) -> Control:
	var r := Rule.new()
	r.custom_minimum_size = Vector2(width, 14)
	return r


class Rule extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y * 0.5
		var mid := size.x * 0.5
		var line := PackedVector2Array([Vector2(0, y), Vector2(mid - 9, y)])
		var fade := PackedColorArray([Color(HouseStyle.BRONZE, 0.0), Color(HouseStyle.GOLD, 0.85)])
		draw_polyline_colors(line, fade, 1.2, true)
		line = PackedVector2Array([Vector2(size.x, y), Vector2(mid + 9, y)])
		draw_polyline_colors(line, fade, 1.2, true)
		draw_colored_polygon(PackedVector2Array([Vector2(mid, y - 4), Vector2(mid + 4, y), Vector2(mid, y + 4), Vector2(mid - 4, y)]), HouseStyle.GOLD)


## A panel with fine drawn corners.
class Frame extends PanelContainer:
	func _ready() -> void:
		add_theme_stylebox_override("panel", HouseStyle.box(HouseStyle.NIGHT, Color(HouseStyle.BRONZE, 0.45), 1, 24, 2))
		resized.connect(queue_redraw)

	func _draw() -> void:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at := corner * size
			var into := Vector2(1, 1) - corner * 2.0
			for step: Array in [[6.0, 34.0, 0.9], [11.0, 18.0, 0.45]]:
				var p: Vector2 = at + into * float(step[0])
				var line := PackedVector2Array([p + Vector2(into.x * step[1], 0), p, p + Vector2(0, into.y * step[1])])
				draw_polyline(line, Color(HouseStyle.GOLD, step[2]), 1.2, true)
