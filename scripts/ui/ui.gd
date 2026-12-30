class_name Ui
extends RefCounted
## Warna, huruf, dan pembuat komponen yang dipakai semua layar.

const CREAM := Color("fffaf0")
## Lembar kertas untuk kartu dan panel.
const PAPER := Color("fbf3e2")
const SAND := Color("f0e0c2")
const INK := Color("4a2f1c")
const INK_SOFT := Color("80654c")
const MANGO := Color("f0b040")
const ORANGE := Color("e8762f")
const CORAL := Color("c8553d")
const GREEN := Color("4d8a3f")
const BLUE := Color("2a6f97")
const PURPLE := Color("7b4b94")

const PLAYER_COLORS: Array[Color] = [Color("f3bf3f"), Color("67b9dd"), Color("bd95de"), Color("93c95f")]

static var _fonts := {}
static var _icons := {}
static var _landmarks := {}


static func font(weight := 600) -> Font:
	if not _fonts.has(weight):
		var f := FontVariation.new()
		f.base_font = preload("res://assets/fonts/Fredoka.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = f
	return _fonts[weight]


static func char_icon(id: int, royal := false) -> String:
	return Characters.EMBLEMS[id] if royal else Characters.LIST[id].icon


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
	l.add_theme_font_override("font", font(mini(weight, 700)))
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


## kind: "primary" (hijau), "dark" (biru), "plain" (krem), "warm" (oranye), "white", "danger".
static func button(text: String, action: Callable, kind := "primary", icon_name := "", size := 38) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = 116
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg: Color = {"primary": GREEN, "dark": BLUE, "plain": SAND, "warm": ORANGE, "white": Color.WHITE, "danger": CORAL}[kind]
	var fg: Color = INK if kind in ["plain", "white"] else CREAM
	b.add_theme_font_override("font", font(700))
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := box(bg, 56, 24)
		s.content_margin_top = 12
		s.corner_detail = 16
		s.border_width_bottom = 12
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


## Kolom isian nama pemain.
static func line_edit(text: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.max_length = 12
	e.add_theme_font_override("font", font(800))
	e.add_theme_font_size_override("font_size", 40)
	e.add_theme_color_override("font_color", INK)
	e.add_theme_color_override("font_placeholder_color", INK_SOFT)
	e.add_theme_color_override("caret_color", INK)
	for st in ["normal", "focus"]:
		e.add_theme_stylebox_override(st, box(Color.WHITE, 22, 20, 4, Color("e6d6bb") if st == "normal" else BLUE))
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return e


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


## Tombol bulat bercincin putih seperti stiker.
static func round_button(icon_name: String, color: Color, size: float, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(size, size)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	for st in ["normal", "hover", "pressed", "disabled"]:
		var bg := color.darkened(0.12) if st == "pressed" else color
		var s := box(bg, int(size / 2), 0, int(size * 0.045), CREAM)
		s.border_width_bottom += 0 if st == "pressed" else int(size * 0.055)
		s.border_color = bg.darkened(0.3)
		s.corner_detail = 24
		s.shadow_color = Color(0.25, 0.15, 0.05, 0.22)
		s.shadow_size = 10
		s.shadow_offset = Vector2(0, 8)
		b.add_theme_stylebox_override(st, s)
	if icon_name != "":
		var t := icon_rect(icon_name, size * 0.5)
		t.set_anchors_preset(Control.PRESET_CENTER)
		t.offset_left = -size * 0.25
		t.offset_right = size * 0.25
		t.offset_top = -size * 0.25
		t.offset_bottom = size * 0.25
		b.add_child(t)
	b.pressed.connect(action)
	return b


## Panel kertas bersudut besar dengan bayangan, untuk melayang di atas papan 3D.
static func card(radius := 44, pad := 30) -> PanelContainer:
	var p := panel(PAPER, radius, pad)
	var s := p.get_theme_stylebox("panel") as StyleBoxFlat
	s.shadow_color = Color(0.25, 0.15, 0.05, 0.25)
	s.shadow_size = 14
	s.shadow_offset = Vector2(0, 8)
	return p


## Kolom di dalam kartu yang bisa digulir bila lebih tinggi dari layar.
## footer: tombol yang selalu terlihat di bawahnya.
static func fitted(card_box: Control, footer: Control, gap := 20) -> VBoxContainer:
	var outer := col(gap)
	card_box.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	outer.add_child(footer)
	var list := col(gap)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var fit := func() -> void:
		if card_box.is_inside_tree():
			var room := card_box.get_viewport_rect().size.y - 160 - footer.get_combined_minimum_size().y
			scroll.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, room)
	list.minimum_size_changed.connect(fit)
	footer.minimum_size_changed.connect(fit)
	card_box.resized.connect(fit)
	return list


## Pita batik kawung mendatar.
static func batik(height := 28.0, cloth := CORAL, thread := Color("f3dcae")) -> Control:
	var c := ColorRect.new()
	c.color = cloth
	c.custom_minimum_size.y = height
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.clip_contents = true
	var t := TextureRect.new()
	t.texture = preload("res://assets/paper/batik_kawung.svg")
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.modulate = thread
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.scale = Vector2.ONE * height / 128.0
	c.add_child(t)
	c.resized.connect(func() -> void: t.size = c.size / t.scale)
	return c


## Pratinjau mini diorama 3D landmark khas kota untuk ditampilkan di kartu.
static func landmark_preview(tile_name: String, color: Color, size := Vector2(176, 144), royal := false) -> Control:
	var pivot := Node3D.new()
	var plinth := MeshInstance3D.new()
	plinth.mesh = Models.plinth(color.lightened(0.12))
	pivot.add_child(plinth)
	var key := [tile_name, royal]
	if not _landmarks.has(key):
		_landmarks[key] = preload("res://scripts/world/royal.gd").landmark(tile_name) if royal else Models.landmark(tile_name)
	var lm := MeshInstance3D.new()
	lm.mesh = _landmarks[key]
	lm.position.y = 0.16
	pivot.add_child(lm)
	return _diorama(pivot, color, size)


## Gelas dan sepasang dadu dari satu skin.
static func skin_preview(skin: String) -> Control:
	var pivot := Node3D.new()
	var cup := MeshInstance3D.new()
	cup.mesh = Models.dice_cup(skin)
	cup.position = Vector3(-0.35, 0, -0.35)
	pivot.add_child(cup)
	for k in 2:
		var d := MeshInstance3D.new()
		d.mesh = Models.die(skin)
		d.basis = (Basis(Vector3.UP, 0.4 - k) * Models.die_basis([1, 5][k])).scaled(Vector3.ONE * 0.6)
		d.position = Vector3(0.05 + k * 0.75, 0.3, 0.85 - k * 0.65)
		pivot.add_child(d)
	return _diorama(pivot, BLUE, Vector2(300, 230))


## Panggung 3D kecil yang memutar isinya.
static func _diorama(pivot: Node3D, color: Color, size: Vector2) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = size
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", box(color.darkened(0.22), 26, 0, 4, Color(1, 1, 1, 0.35)))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = size
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = color.darkened(0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8dff5")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 130, 0)
	sun.light_color = Color("ffd9ad")
	sun.light_energy = 0.85
	vp.add_child(sun)
	vp.add_child(pivot)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.3
	cam.near = 1.0
	cam.far = 40.0
	vp.add_child(cam)
	cam.look_at_from_position(Basis(Vector3.UP, PI / 4) * Vector3(0, sin(0.52), cos(0.52)) * 12.0, Vector3(0, 0.82, 0))
	pivot.ready.connect(func() -> void:
		var tw := pivot.create_tween().set_loops()
		tw.tween_property(pivot, "rotation:y", TAU, 14.0).from(0.0))
	return frame


## Header kartu sertifikat kota: pratinjau landmark 3D, nama kota, kluster, harga, dan pita batik.
static func city_banner(title: String, subtitle: String, icon_name: String, color: Color, price_tag := "", preview_name := "", royal := false) -> Control:
	var wrap := col(0)
	var top := PanelContainer.new()
	var s := box(color, 0, 22)
	s.corner_radius_top_left = 30
	s.corner_radius_top_right = 30
	s.border_width_bottom = 4
	s.border_color = color.darkened(0.28)
	top.add_theme_stylebox_override("panel", s)
	var h := row(22)
	if preview_name != "":
		h.add_child(landmark_preview(preview_name, color, Vector2(176, 144), royal))
	else:
		h.add_child(badge(icon_name, 88, Color(1, 1, 1, 0.22), Color.WHITE))
	var info := col(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sub_row := row(8)
	sub_row.add_child(icon_rect(icon_name, 26, Color(1, 1, 1, 0.88)))
	sub_row.add_child(label(subtitle, 26, Color(1, 1, 1, 0.9), 600, true))
	info.add_child(sub_row)
	info.add_child(label(title, 46, Color.WHITE, 800, true))
	if price_tag != "":
		var tag := PanelContainer.new()
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var ts := box(CREAM, 16, 10)
		ts.content_margin_left = 18
		ts.content_margin_right = 18
		tag.add_theme_stylebox_override("panel", ts)
		tag.add_child(label(price_tag, 28, INK, 800))
		info.add_child(tag)
	h.add_child(info)
	top.add_child(h)
	wrap.add_child(top)
	wrap.add_child(batik(16, color.darkened(0.22), Color("f7e4bc")))
	return wrap


## Kotak metrik ringkas (label kecil di atas, angka tebal di bawah).
static func stat_pill(label_text: String, value_text: String, accent := INK) -> Control:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", box(SAND, 20, 14, 2, Color(INK, 0.1)))
	var c := col(-2)
	c.add_child(centered(label(label_text, 24, INK_SOFT, 600)))
	c.add_child(centered(label(value_text, 34, accent, 800)))
	p.add_child(c)
	return p


## Kotak pilihan karakter: ikon, nama, dan kemampuannya.
static func character_row(id: int, color: Color, with_perk: bool, royal := false) -> Control:
	var h := row(22)
	var role := Characters.appearance(id, royal)
	h.add_child(badge(role.icon, 92, color))
	var c := col(-2)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.add_child(label(role.name, 40, INK, 700))
	if with_perk:
		c.add_child(label(role.text, 31, INK_SOFT, 500, true))
	h.add_child(c)
	return h


## Tulisan judul dengan garis tepi tebal supaya terbaca di atas papan 3D.
static func outlined(text: String, size: int, color := Color.WHITE, outline := INK) -> Label:
	var l := centered(label(text, size, color, 700))
	l.add_theme_constant_override("outline_size", int(size * 0.28))
	l.add_theme_color_override("font_outline_color", outline)
	return l


## Layar lebar (desktop) memakai susunan yang berbeda dari HP.
static func wide(node: CanvasItem) -> bool:
	var s := node.get_viewport_rect().size
	return s.x > s.y


## Margin aman (poni kamera, bilah navigasi) dalam satuan kanvas.
static func safe_margins(node: Control) -> Dictionary:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var k := node.get_viewport_rect().size.y / maxf(win.y, 1)
	if not OS.has_feature("mobile"):
		return {"top": 0.0, "bottom": 0.0}
	return {"top": maxf(safe.position.y, 0) * k, "bottom": maxf(win.y - safe.end.y, 0) * k}
