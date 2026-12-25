class_name DamdasSetupScreen
extends Control
## Layar pengaturan permainan Damdas 16 Batu (Lawan Bot atau 2 Pemain).

signal start_pressed(setup: Array)
signal back_pressed

var vs_bot := true
var names: Array[String] = ["Pemain 1", "Pemain 2"]
var _list: VBoxContainer
var _footer := Ui.row(18)
var _m: MarginContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.12, 0.07, 0.4)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	_m = MarginContainer.new()
	_m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var safe := Ui.safe_margins(self)
	_m.add_theme_constant_override("margin_top", 36 + int(safe.top))
	_m.add_theme_constant_override("margin_bottom", 36 + int(safe.bottom))
	add_child(_m)
	var sheet := Ui.card(56, 36)
	sheet.size_flags_vertical = SIZE_SHRINK_CENTER
	_m.add_child(sheet)
	_list = Ui.fitted(sheet, _footer, 20)
	_rebuild()
	_fit()
	resized.connect(_fit)


func _fit() -> void:
	var side := maxi(36, int((get_viewport_rect().size.x - 1060) / 2))
	_m.add_theme_constant_override("margin_left", side)
	_m.add_theme_constant_override("margin_right", side)


func _rebuild() -> void:
	for c in _list.get_children() + _footer.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	_list.add_child(Ui.label("Damdas 16 Batu", 72, Ui.INK, 800))
	_list.add_child(Ui.label("16 bidak per pemain. Makan beruntun, masuk gunung jadi Raja, dan hati-hati kena ndam!", 33, Ui.INK_SOFT, 500, true))

	var mode_row := Ui.row(18)
	mode_row.add_child(Ui.button("Lawan Bot", func() -> void:
		vs_bot = true
		_rebuild(), "dark" if vs_bot else "plain", "bot", 38))
	mode_row.add_child(Ui.button("2 Pemain", func() -> void:
		vs_bot = false
		_rebuild(), "dark" if not vs_bot else "plain", "users", 38))
	_list.add_child(mode_row)

	_list.add_child(_player_row(0, "Merah • Selatan", DamdasWorld.P0_COLOR, false))
	_list.add_child(_player_row(1, "Biru • Utara", DamdasWorld.P1_COLOR, vs_bot))

	var back := Ui.button("Kembali", func() -> void: back_pressed.emit(), "plain")
	back.size_flags_stretch_ratio = 0.5
	_footer.add_child(back)
	_footer.add_child(Ui.button("Mulai main", _start, "primary", "play", 44))


func _player_row(idx: int, side_label: String, color: Color, is_bot: bool) -> Control:
	var p := Ui.panel(Ui.SAND, 36, 18)
	var h := Ui.row(24)
	p.add_child(h)
	h.add_child(Ui.badge("bot" if is_bot else "user", 96, color, Color.WHITE))
	var info := Ui.col(6)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(info)
	if is_bot:
		info.add_child(Ui.label("Bot Damdas", 40, Ui.INK, 800))
	else:
		var e := Ui.line_edit(names[idx])
		e.text_changed.connect(func(t: String) -> void: names[idx] = t)
		info.add_child(e)
	info.add_child(Ui.label(side_label, 28, Ui.INK_SOFT, 600))
	return p


func _start() -> void:
	var n0 := names[0].strip_edges()
	var n1 := "Bot Damdas" if vs_bot else names[1].strip_edges()
	var setup := [
		{"name": n0 if n0 != "" else "Pemain 1", "bot": false},
		{"name": n1 if n1 != "" else "Pemain 2", "bot": vs_bot},
	]
	start_pressed.emit(setup)
