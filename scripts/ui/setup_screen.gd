class_name SetupScreen
extends Control

signal start_pressed(setup: Array, round_limit: int)
signal back_pressed

const BOT_NAMES: Array[String] = ["Bot Sari", "Bot Bima", "Bot Laras", "Bot Raka"]
const LIMITS := {15: "Singkat", 25: "Sedang", 0: "Sampai tuntas"}

var mode: Array[String] = ["human", "bot", "bot", "off"]
var names: Array[String] = ["Pemain 1", "Pemain 2", "Pemain 3", "Pemain 4"]
var limit := 15
var _list: VBoxContainer
var _m: MarginContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.13, 0.42, 0.62, 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var m := MarginContainer.new()
	_m = m
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var safe := Ui.safe_margins(self)
	m.add_theme_constant_override("margin_top", 36 + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 36 + int(safe.bottom))
	add_child(m)
	var sheet := Ui.card(56, 36)
	sheet.size_flags_vertical = SIZE_SHRINK_CENTER
	m.add_child(sheet)
	_list = Ui.col(20)
	sheet.add_child(_list)
	_rebuild()
	_fit()
	resized.connect(_fit)


func _fit() -> void:
	var side := maxi(36, int((get_viewport_rect().size.x - 1060) / 2))
	_m.add_theme_constant_override("margin_left", side)
	_m.add_theme_constant_override("margin_right", side)


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	_list.add_child(Ui.label("Siapa yang main?", 72, Ui.INK, 800))
	_list.add_child(Ui.label("Teman bergantian memakai perangkat ini. Urutan main diacak saat mulai.", 34, Ui.INK_SOFT, 500, true))
	for i in 4:
		_list.add_child(_player_row(i))
	_list.add_child(Ui.label("Lama permainan", 48, Ui.INK, 800))
	var h := Ui.row(18)
	for l: int in LIMITS:
		var text: String = LIMITS[l] + ("\n%d putaran" % l if l else "\ntanpa batas")
		var b := Ui.button(text, func() -> void:
			limit = l
			_rebuild(), "dark" if limit == l else "plain", "", 32)
		b.size_flags_stretch_ratio = 1.0 if l else 1.25
		h.add_child(b)
	_list.add_child(h)
	var ready_count := mode.filter(func(x: String) -> bool: return x != "off").size()
	var bottom := Ui.row(18)
	var back := Ui.button("Kembali", func() -> void: back_pressed.emit(), "plain")
	back.size_flags_stretch_ratio = 0.5
	bottom.add_child(back)
	var go := Ui.button("Mulai main" if ready_count > 1 else "Minimal 2 pemain", _start, "primary", "play", 44)
	go.disabled = ready_count < 2
	bottom.add_child(go)
	_list.add_child(bottom)


func _player_row(i: int) -> Control:
	var off := mode[i] == "off"
	var p := Ui.panel(Color("efe9de") if off else Ui.SAND, 40, 22)
	var h := Ui.row(24)
	p.add_child(h)
	h.add_child(Ui.badge(Ui.PLAYER_ICONS[i], 104, Color(Ui.PLAYER_COLORS[i], 0.35 if off else 1.0)))
	if mode[i] == "human":
		var e := LineEdit.new()
		e.text = names[i]
		e.max_length = 12
		e.add_theme_font_override("font", Ui.font(800))
		e.add_theme_font_size_override("font_size", 40)
		e.add_theme_color_override("font_color", Ui.INK)
		e.add_theme_color_override("caret_color", Ui.INK)
		for st in ["normal", "focus"]:
			e.add_theme_stylebox_override(st, Ui.box(Color.WHITE, 22, 20, 4, Color("e6d6bb") if st == "normal" else Ui.BLUE))
		e.size_flags_horizontal = SIZE_EXPAND_FILL
		e.text_changed.connect(func(t: String) -> void: names[i] = t)
		h.add_child(e)
	else:
		var l := Ui.label("Kosong" if off else BOT_NAMES[i], 40, Ui.INK_SOFT if off else Ui.INK, 800)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(l)
	var next: String = {"human": "bot", "bot": "off", "off": "human"}[mode[i]]
	var b := Ui.button({"human": "Orang", "bot": "Bot", "off": "Tambah"}[mode[i]], func() -> void:
		mode[i] = next
		_rebuild(), "dark" if mode[i] == "human" else "primary" if off else "warm", {"human": "user", "bot": "bot", "off": "plus"}[mode[i]], 34)
	b.size_flags_horizontal = SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(270, 108)
	h.add_child(b)
	return p


func _start() -> void:
	var setup := []
	# Token pemain mengikuti nomor barisnya supaya warna sesuai pilihan.
	for i in 4:
		if mode[i] != "off":
			var n := BOT_NAMES[i] if mode[i] == "bot" else names[i].strip_edges()
			setup.append({"name": n if n != "" else "Pemain %d" % (i + 1), "bot": mode[i] == "bot", "token": i})
	start_pressed.emit(setup, limit)
