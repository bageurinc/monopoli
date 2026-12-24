class_name Ui
extends RefCounted
## Warna, huruf, dan pembuat komponen yang dipakai semua layar.

const TEAL := Color("0e3b43")
const TEAL_DARK := Color("0a2c33")
const TEAL_MID := Color("17525c")
const CREAM := Color("fbf3e1")
const SAND := Color("eadfc6")
const INK := Color("12282d")
const INK_SOFT := Color("55686b")
const MANGO := Color("ffb627")
const CORAL := Color("d9482b")
const GREEN := Color("1f8a5b")

const PLAYER_COLORS: Array[Color] = [Color("ffc21a"), Color("4cc3ff"), Color("b79bff"), Color("9be04f")]
const PLAYER_ICONS: Array[String] = ["rocket", "gamepad-2", "star", "coffee"]

static var _fonts := {}
static var _icons := {}


static func font(weight := 600) -> Font:
	if not _fonts.has(weight):
		var f := FontVariation.new()
		f.base_font = preload("res://assets/fonts/PlusJakartaSans.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = f
	return _fonts[weight]


static func icon(name: String) -> Texture2D:
	# Disimpan supaya tekstur tetap hidup selama dipakai _draw().
	if not _icons.has(name):
		_icons[name] = load("res://assets/icons/%s.svg" % name)
	return _icons[name]


static func box(color: Color, radius := 28, pad := 0, border := 0, border_color := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.corner_detail = 10
	return s


static func label(text: String, size := 36, color := INK, weight := 600, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func centered(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## kind: "primary" (mangga), "dark", "plain" (krem), "danger".
static func button(text: String, action: Callable, kind := "primary", icon_name := "", size := 38) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 116
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg: Color = {"primary": MANGO, "dark": TEAL_MID, "plain": SAND, "danger": CORAL}[kind]
	var fg: Color = CREAM if kind in ["dark", "danger"] else INK
	b.add_theme_font_override("font", font(800))
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := box(bg, 30, 20)
		s.content_margin_top = 12
		s.border_width_bottom = 8
		s.border_color = bg.darkened(0.25)
		if st == "pressed":
			s.border_width_bottom = 0
			s.bg_color = bg.darkened(0.12)
		elif st == "disabled":
			s.bg_color = Color(bg, 0.35)
			s.border_width_bottom = 0
		b.add_theme_stylebox_override(st, s)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.5))
	b.add_theme_color_override("icon_disabled_color", Color(fg, 0.5))
	if icon_name != "":
		b.icon = icon(icon_name)
		b.add_theme_constant_override("icon_max_width", 48)
		b.add_theme_constant_override("h_separation", 16)
	b.pressed.connect(action)
	return b


static func icon_rect(name: String, size: float, color := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Ikon di dalam lingkaran berwarna, dipakai untuk bidak dan kluster.
static func badge(name: String, size: float, bg: Color, fg := INK) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, int(size / 2), int(size * 0.2)))
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(icon_rect(name, size * 0.6, fg))
	return p


static func row(gap := 20) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func col(gap := 20) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func panel(color: Color, radius := 28, pad := 28) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius, pad))
	return p


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func kawung(alpha := 0.045) -> TextureRect:
	var t := TextureRect.new()
	t.texture = preload("res://assets/art/kawung.svg")
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.modulate = Color(1, 1, 1, alpha)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Margin aman (poni kamera, bilah navigasi) dalam satuan kanvas.
static func safe_margins(node: Control) -> Dictionary:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var k := node.get_viewport_rect().size.y / maxf(win.y, 1)
	if not OS.has_feature("mobile"):
		return {"top": 0.0, "bottom": 0.0}
	return {"top": maxf(safe.position.y, 0) * k, "bottom": maxf(win.y - safe.end.y, 0) * k}
