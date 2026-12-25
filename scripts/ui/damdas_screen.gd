class_name DamdasScreen
extends Control
## Layar permainan Damdas 16 Batu: menghubungkan DamdasGame, DamdasWorld, dan HUD.

signal exit_pressed
signal replay_pressed

const SAVE_PATH := "user://damdas_save.json"

var game: DamdasGame
var main: Node
var board: DamdasWorld

var _selected := -1
var _busy := false
var _chips: Array[PanelContainer] = []
var _counts: Array[Label] = []
var _status_label: Label
var _action_box: VBoxContainer
var _sheet: Sheet
var _sheet_layer: Control


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func load_save() -> DamdasGame:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if raw is Dictionary and not bool(raw.get("over", false)):
		return DamdasGame.from_dict(raw)
	return null


static func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


func _save() -> void:
	if game.over:
		clear_save()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(game.to_dict()))


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var touch := Control.new()
	touch.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	touch.gui_input.connect(_on_board_input)
	add_child(touch)

	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	m.mouse_filter = MOUSE_FILTER_IGNORE
	var safe := Ui.safe_margins(self)
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 28 + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 36 + int(safe.bottom))
	add_child(m)

	var v := Ui.col(18)
	m.add_child(v)

	# Baris atas: 2 kartu pemain.
	var top_row := Ui.row(16)
	top_row.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(top_row)
	for i in 2:
		var col := DamdasWorld.P0_COLOR if i == 0 else DamdasWorld.P1_COLOR
		var chip := Ui.card(32, 16)
		chip.custom_minimum_size = Vector2(360, 0)
		var h := Ui.row(16)
		chip.add_child(h)
		h.add_child(Ui.badge("bot" if game.players[i].bot else "user", 74, col, Color.WHITE))
		var info := Ui.col(0)
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.size_flags_vertical = SIZE_SHRINK_CENTER
		info.add_child(Ui.label(game.players[i].name, 32, Ui.INK, 800))
		var cnt := Ui.label("", 28, Ui.INK_SOFT, 600)
		info.add_child(cnt)
		h.add_child(info)
		top_row.add_child(chip)
		_chips.append(chip)
		_counts.append(cnt)

	# Baris kontrol kiri-kanan.
	var ctrl := Ui.row(0)
	v.add_child(ctrl)
	ctrl.add_child(Ui.round_button("menu", Ui.MANGO, 118, open_menu))
	ctrl.add_child(Ui.spacer())
	ctrl.add_child(Ui.round_button("rotate-cw", Ui.BLUE, 118, func() -> void: board.rotate_camera(1)))

	v.add_child(Ui.spacer())

	# Banner status di bawah.
	var pill := PanelContainer.new()
	var ls := Ui.box(Color(0.16, 0.12, 0.1, 0.78), 32, 14)
	ls.content_margin_left = 34
	ls.content_margin_right = 34
	pill.add_theme_stylebox_override("panel", ls)
	pill.size_flags_horizontal = SIZE_SHRINK_CENTER
	pill.mouse_filter = MOUSE_FILTER_IGNORE
	_status_label = Ui.centered(Ui.label("", 34, Color.WHITE, 600))
	pill.add_child(_status_label)
	v.add_child(pill)

	_action_box = Ui.col(14)
	_action_box.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(_action_box)

	_sheet_layer = Control.new()
	_sheet_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sheet_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sheet_layer)

	board.sync_board(game)
	_refresh_ui()
	_maybe_bot_turn()


func _refresh_ui(note := "") -> void:
	for i in 2:
		var pcs := game.piece_count(i)
		var kings := game.king_count(i)
		_counts[i].text = "%d bidak" % pcs + (" • %d Raja" % kings if kings > 0 else "")
		var sb := _chips[i].get_theme_stylebox("panel") as StyleBoxFlat
		var active := not game.over and game.current == i
		sb.set_border_width_all(6 if active else 0)
		sb.border_color = Ui.MANGO if active else Color.TRANSPARENT

	for c in _action_box.get_children():
		c.queue_free()

	if game.over:
		_status_label.text = game.end_reason
		return

	var who: String = game.players[game.current].name
	var is_human := not bool(game.players[game.current].bot)
	if note != "":
		_status_label.text = note
	elif game.chain_pos >= 0:
		_status_label.text = "%s: makan beruntun! Pilih lompatan lagi." % who
	elif not game.ndam_targets.is_empty():
		_status_label.text = "%s: lawan melewatkan makan! Boleh Ndam dulu." % who
	else:
		_status_label.text = "Giliran %s" % who

	if not is_human or _busy:
		return

	if game.chain_pos >= 0:
		var btn := Ui.button("Selesai giliran (lewatkan makan berisiko ndam)", func() -> void:
			_perform({"do": "end_chain"}), "warm", "check", 32)
		btn.custom_minimum_size = Vector2(680, 96)
		_action_box.add_child(btn)
		# Otomatis sorot bidak yang sedang makan beruntun.
		_select_node(game.chain_pos)
	elif not game.ndam_targets.is_empty():
		var target := game.ndam_targets[0]
		var btn := Ui.button("Ndam! Ambil bidak lawan", func() -> void:
			_perform({"do": "ndam", "at": target}), "danger", "flag", 36)
		btn.custom_minimum_size = Vector2(560, 100)
		_action_box.add_child(btn)


func _on_board_input(e: InputEvent) -> void:
	if _busy or game.over or game.players[game.current].bot:
		return
	var pressed: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or (e is InputEventScreenTouch and e.pressed)
	if not pressed:
		return
	var node := board.pick_node(e.position)
	if node < 0:
		if game.chain_pos < 0:
			_clear_selection()
		return

	# Ketuk bidak lawan yang berkedip merah untuk langsung Ndam.
	if game.chain_pos < 0 and node in game.ndam_targets and DamdasGame.owner_of(game.board[node]) == 1 - game.current:
		_perform({"do": "ndam", "at": node})
		return

	# Jika sudah memilih bidak, cek apakah titik tujuan adalah lompatan atau langkah sah.
	if _selected >= 0:
		for j: Dictionary in game.jumps_from(_selected):
			if j.to == node:
				_perform({"do": "jump", "from": _selected, "to": node})
				return
		if game.chain_pos < 0 and node in game.steps_from(_selected):
			_perform({"do": "move", "from": _selected, "to": node})
			return

	# Pilih bidak milik pemain aktif.
	if DamdasGame.owner_of(game.board[node]) == game.current:
		if game.chain_pos >= 0 and node != game.chain_pos:
			return
		_select_node(node)
	elif game.chain_pos < 0:
		_clear_selection()


func _select_node(node: int) -> void:
	_selected = node
	var moves := game.steps_from(node)
	var jumps := game.jumps_from(node)
	board.show_selection(node, moves, jumps)
	if main:
		main.sfx("step", -6.0)


func _clear_selection() -> void:
	_selected = -1
	board.clear_highlights()


func _perform(action: Dictionary) -> void:
	if _busy or not game.apply(action):
		return
	_busy = true
	_selected = -1
	var events := game.take_events()
	var note := ""
	for ev: Dictionary in events:
		match ev.t:
			"move":
				if main:
					main.sfx("step")
				await board.animate_move(ev.from, ev.to, game.board[ev.to], ev.promoted)
				if ev.promoted:
					note = "Bidak naik jadi Raja!"
					if main:
						main.sfx("build")
			"jump":
				if main:
					main.sfx("build")
				await board.animate_jump(ev.from, ev.over, ev.to, game.board[ev.to], ev.promoted)
				if ev.promoted:
					note = "Makan & naik jadi Raja!"
			"ndam":
				if main:
					main.sfx("bad")
				await board.animate_ndam(ev.at)
				note = "Ndam! Bidak lawan diangkat."
			"missed_capture":
				note = "%s melewatkan makan — lawan bisa Ndam!" % game.players[ev.p].name

	if not is_inside_tree():
		return
	board.set_ndam_targets(game.ndam_targets)
	_save()
	_busy = false
	_refresh_ui(note)

	if game.over:
		if main:
			main.sfx("win")
		_open_result()
		return
	_maybe_bot_turn()


func _maybe_bot_turn() -> void:
	if game.over or _busy or not bool(game.players[game.current].bot):
		return
	_busy = true
	await get_tree().create_timer(0.42).timeout
	if not is_inside_tree() or game.over:
		return
	var act := DamdasBot.choose(game)
	_busy = false
	if not act.is_empty():
		_perform(act)


func close_sheet() -> bool:
	if _sheet:
		_sheet.close()
		_sheet = null
		return true
	return false


func _show_sheet(s: Sheet) -> void:
	close_sheet()
	_sheet = s
	s.closed.connect(func() -> void:
		if _sheet == s:
			_sheet = null)
	_sheet_layer.add_child(s)


func open_menu() -> void:
	var s := Sheet.new("Menu Damdas", "menu")
	var sound_btn: Button
	sound_btn = Ui.button("Suara: %s" % ("Nyala" if main.settings.sound else "Mati"), func() -> void:
		main.settings.sound = not main.settings.sound
		main.save_settings()
		sound_btn.text = "Suara: %s" % ("Nyala" if main.settings.sound else "Mati"),
		"plain", "volume-2" if main.settings.sound else "volume-x")
	s.body.add_child(sound_btn)
	s.body.add_child(Ui.button("Cara main Damdas", func() -> void:
		_show_sheet(MenuScreen.damdas_rules_sheet()), "plain", "circle-help"))
	s.body.add_child(Ui.button("Ulangi permainan", func() -> void:
		clear_save()
		s.close()
		replay_pressed.emit(), "warm", "rotate-cw"))
	s.body.add_child(Ui.button("Kembali ke menu utama", func() -> void:
		s.close()
		exit_pressed.emit(), "danger", "x"))
	_show_sheet(s)


func _open_result() -> void:
	var title := "Seri!" if game.winner < 0 else "%s Menang!" % game.players[game.winner].name
	var s := Sheet.new(title, "trophy", Ui.MANGO, Ui.INK, false)
	s.body.add_child(Ui.label(game.end_reason, 36, Ui.INK_SOFT, 600, true))
	var stats := Ui.row(16)
	stats.add_child(Ui.stat_pill(game.players[0].name, "%d bidak" % game.piece_count(0), DamdasWorld.P0_COLOR))
	stats.add_child(Ui.stat_pill(game.players[1].name, "%d bidak" % game.piece_count(1), DamdasWorld.P1_COLOR))
	stats.add_child(Ui.stat_pill("Langkah", str(game.turn_count), Ui.INK))
	s.body.add_child(stats)
	s.body.add_child(Ui.button("Main lagi", func() -> void:
		clear_save()
		s.close()
		replay_pressed.emit(), "primary", "play", 42))
	s.body.add_child(Ui.button("Kembali ke menu utama", func() -> void:
		s.close()
		exit_pressed.emit(), "plain", "", 38))
	_show_sheet(s)
