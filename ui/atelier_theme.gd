extends RefCounted

const GOLD = Color("d7bb92")
const WHITE = Color("f2ede5")
const MUTED = Color("aaa39b")
const DARK = Color("18181d")

static func box(color: Color, edge: Color = Color.TRANSPARENT, radius: int = 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

static func panel(parent: Node, rect: Rect2, color: Color, edge: Color = Color.TRANSPARENT) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", box(color, edge))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

static func label(parent: Node, value: String, rect: Rect2, font_size: int = 18, color: Color = WHITE, centered: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static func button(parent: Node, value: String, rect: Rect2, action: Callable, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = value
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", DARK if accent else WHITE)
	b.add_theme_color_override("font_hover_color", DARK if accent else GOLD)
	b.add_theme_color_override("font_pressed_color", DARK if accent else WHITE)
	b.add_theme_color_override("font_disabled_color", Color("777378"))
	b.add_theme_stylebox_override("normal", box(GOLD if accent else Color("28272c"), GOLD if accent else Color("75695a")))
	b.add_theme_stylebox_override("hover", box(Color("e6d1ad") if accent else Color("373238"), GOLD))
	b.add_theme_stylebox_override("pressed", box(Color("baa47f") if accent else Color("55493d"), GOLD))
	b.add_theme_stylebox_override("disabled", box(Color("222226"), Color("454147")))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOLD))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

static func picture(parent: Node, path: String, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t
