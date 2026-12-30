class_name GameScreen
extends Control
## Menghubungkan mesin aturan dengan papan, dadu, dan panel aksi.

signal acted(action: Dictionary)
signal exit_pressed
signal replay_pressed

## Lama gerakan dibanding kecepatan normal. Santai adalah bawaan; server ruangan
## memberi jeda sesuai santai (playTime di cloudflare/room.js).
const PACES := {"santai": 1.5, "normal": 1.0, "cepat": 0.6}
const PACE_LABELS := {"santai": "1x", "normal": "1.5x", "cepat": "2x"}

var game: RintisGame
var online: OnlineRoom  ## null untuk permainan di satu perangkat
var main: Node  ## menyediakan sfx(nama) dan settings
var board: World
var log_label: Label
var round_label: Label
var action_box: VBoxContainer
var chips: Array[PanelContainer] = []
## Tanda pemain yang tinggal satu kota lagi dari menang cepat.
var crowns: Array[Control] = []
var cash_labels: Array[Label] = []
var name_labels: Array[Label] = []
var shown_cash: Array[int] = []
var _players_row: HBoxContainer
var _sheet: Sheet
var _sheet_layer: Control
var _chat: ChatBox  ## null untuk permainan di satu perangkat
var _awaiting := false
var _auto := {}  ## jual otomatis yang sedang jalan: {due, steps}
var _offer_amount := 0
var _skippable := false
var _skipped := false
var _recent_logs: Array[String] = []


func _ready() -> void:
	if online:
		_take_update()
		online.room_changed.connect(_refresh_chips)
		online.failed.connect(_on_room_lost)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var touch := Control.new()
	touch.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	touch.gui_input.connect(_board_input)
	add_child(touch)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	m.mouse_filter = MOUSE_FILTER_IGNORE
	var safe := Ui.safe_margins(self)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 24)
	m.add_theme_constant_override("margin_top", 28 + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 36 + int(safe.bottom))
	add_child(m)
	var v := Ui.col(20)
	m.add_child(v)
	_players_row = Ui.row(14)
	_players_row.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(_players_row)
	var second := Ui.row(0)
	v.add_child(second)
	var menu_btn := Ui.round_button("menu", Ui.MANGO, 124, open_menu)
	_pace_btn = Ui.button("", _cycle_pace, "plain", "play", 28)
	_pace_btn.custom_minimum_size = Vector2(124, 68)
	_refresh_pace()
	var left := Ui.col(18)
	left.size_flags_vertical = SIZE_SHRINK_BEGIN
	left.add_child(menu_btn)
	left.add_child(_pace_btn)
	_hand_btn = Ui.button("", _open_hand, "dark", "", 27)
	_hand_btn.custom_minimum_size = Vector2(124, 92)
	left.add_child(_hand_btn)
	second.add_child(left)
	second.add_child(Ui.spacer())
	var pill := Ui.card(34, 14)
	pill.size_flags_vertical = SIZE_SHRINK_BEGIN
	(pill.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 34
	(pill.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 34
	round_label = Ui.label("", 34, Ui.INK, 700)
	pill.add_child(round_label)
	var middle := Ui.col(12)
	middle.size_flags_vertical = SIZE_SHRINK_BEGIN
	middle.add_child(pill)
	var tools := Ui.row(12)
	tools.size_flags_horizontal = SIZE_SHRINK_CENTER
	_mission_btn = Ui.button("Misi", _open_mission, "dark", "scroll-text", 30)
	_mission_btn.custom_minimum_size = Vector2(194, 82)
	tools.add_child(_mission_btn)
	var bank := Ui.button("Bank", _open_bank, "plain", "banknote", 30)
	bank.custom_minimum_size = Vector2(194, 82)
	tools.add_child(bank)
	middle.add_child(tools)
	second.add_child(middle)
	_challenge_btn = Ui.button("", func() -> void: _open_challenge(), "warm", "zap", 32)
	_challenge_btn.size_flags_horizontal = SIZE_SHRINK_CENTER
	_challenge_btn.visible = false
	middle.add_child(_challenge_btn)
	second.add_child(Ui.spacer())
	_map_btn = Ui.round_button("map", Ui.BLUE, 124, func() -> void:
		board.overview = not board.overview)
	_map_btn.visible = not main.settings.still
	_rot_btn = Ui.round_button("rotate-cw", Ui.BLUE, 124, func() -> void:
		board.rotate_camera(1))
	_rot_btn.visible = not main.settings.still
	var views := Ui.col(18)
	views.size_flags_vertical = SIZE_SHRINK_BEGIN
	views.custom_minimum_size.x = 124
	views.add_child(_map_btn)
	views.add_child(_rot_btn)
	_zoom_in = Ui.round_button("zoom-in", Ui.BLUE, 124, board.toggle_map_zoom)
	_zoom_out = Ui.round_button("zoom-out", Ui.BLUE, 124, board.toggle_map_zoom)
	views.add_child(_zoom_in)
	views.add_child(_zoom_out)
	second.add_child(views)
	v.add_child(Ui.spacer())
	_log_pill = PanelContainer.new()
	var ls := Ui.box(Color(0.16, 0.12, 0.1, 0.72), 32, 14)
	ls.content_margin_left = 34
	ls.content_margin_right = 34
	_log_pill.add_theme_stylebox_override("panel", ls)
	_log_pill.size_flags_horizontal = SIZE_SHRINK_CENTER
	_log_pill.mouse_filter = MOUSE_FILTER_IGNORE
	log_label = Ui.centered(Ui.label("", 34, Color.WHITE, 600))
	_log_pill.add_child(log_label)
	_log_pill.visible = false
	v.add_child(_log_pill)
	action_box = Ui.col(18)
	v.add_child(action_box)
	_sheet_layer = Control.new()
	_sheet_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sheet_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sheet_layer)
	_fx = Effects.new()
	add_child(_fx)
	if online:
		_chat = ChatBox.new(online, func() -> void: main.sfx("step"))
		_chat.toast_top = 330.0
		add_child(_chat)
		left.add_child(_chat.round_button(124))
	_build_chips()
	_fit()
	resized.connect(_fit)
	board.knocked.connect(_on_knock)
	board.stepped.connect(_on_knock)
	board.thrown.connect(_on_throw)
	board.setup(game)
	# Permainan yang dilanjutkan atau disambung lagi sudah pernah dibuka.
	if game.rolls.is_empty():
		main.say_opening()
	if online:
		_run_online()
	else:
		_run()


var _map_btn: Button
var _rot_btn: Button
var _pace_btn: Button
var _hand_btn: Button
var _mission_btn: Button
## Tantangan yang sedang berlaku; ketuk untuk membaca isinya.
var _challenge_btn: Button
var _zoom_in: Button
var _zoom_out: Button
var _fx: Effects
var _log_pill: PanelContainer
var _drag := 0.0
## Jari yang sedang menyentuh papan: nomor jari ke posisinya.
var _touches := {}


## Di layar lebar, kartu aksi pindah ke kanan supaya bidak tidak tertutup.
func _fit() -> void:
	var w := get_viewport_rect().size.x - 48
	_players_row.custom_minimum_size.x = minf(w, 1240)
	var is_card := _root_box != null and action_box != _root_box
	_action_root().custom_minimum_size.x = minf(w, 860 if is_card else 1000)
	_action_root().size_flags_horizontal = SIZE_SHRINK_END if is_card and Ui.wide(self) else SIZE_SHRINK_CENTER


var _primary: Button
var _meter: ThrowMeter
## Tenaga lemparan pemain di perangkat ini, 0 pelan sampai 1 kencang.
var _power := 0.5


## Tombol dadu: tahan untuk mengisi tenaga, lepas untuk melempar.
func _throwable(b: Button, caption: Label = null, shaken: Control = null) -> void:
	_meter = ThrowMeter.attach(b, caption, shaken)
	_meter.thrown.connect(func(power: float) -> void:
		_power = power
		if power >= 0.34 and not main.settings.get("held", false):
			main.settings.held = true
			main.save_settings()
		act({"do": "roll"}))


func _input(e: InputEvent) -> void:
	if not _skippable:
		return
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed) \
			or (e is InputEventKey and e.pressed and not e.is_echo() and e.keycode in [KEY_SPACE, KEY_ENTER]):
		_skipped = true
		get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_echo():
		return
	if e.keycode in [KEY_SPACE, KEY_ENTER]:
		var meter: ThrowMeter = _meter if is_instance_valid(_meter) else null
		if meter and not e.is_pressed():
			if meter.held:
				meter.stop()
				meter.thrown.emit(meter.power)
		elif e.is_pressed() and _sheet == null:
			if meter:
				meter.begin()
			elif is_instance_valid(_primary) and not _primary.disabled:
				_primary.pressed.emit()
		return
	if not e.is_pressed():
		return
	match e.keycode:
		KEY_ESCAPE:
			if not close_sheet() and _sheet == null:
				open_menu()
		KEY_M:
			if _sheet == null:
				if _map_btn.visible:
					_map_btn.pressed.emit()
		KEY_Q:
			if _sheet == null:
				board.rotate_camera(-1)
		KEY_E:
			if _sheet == null:
				board.rotate_camera(1)


## Geser untuk melihat sekeliling, cubit atau putar roda mouse untuk
## memperbesar, klik kanan untuk memutar, ketuk petak untuk detailnya.
func _board_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
	elif e is InputEventScreenDrag:
		_touch_move(e)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		board.zoom_at(e.position, e.position, 0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.92)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and not e.pressed:
		board.end_drag_yaw()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_drag = 0.0
		elif _drag < 24.0:
			var i := board.pick(e.position)
			if i >= 0:
				open_tile(i)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		board.drag_yaw(-e.relative.x * 0.006)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag += e.relative.length()
		if _drag >= 24.0 and _touches.size() < 2:
			board.pan(e.relative)


func _touch_move(e: InputEventScreenDrag) -> void:
	if not _touches.has(e.index):
		return
	var before: Vector2 = _touches[e.index]
	_touches[e.index] = e.position
	if _touches.size() != 2:
		return
	# Cubitan bukan ketukan, jadi melepas jari tidak membuka detail kota.
	_drag = INF
	for k: int in _touches:
		if k != e.index:
			var other: Vector2 = _touches[k]
			board.zoom_at((before + other) / 2, (e.position + other) / 2,
				maxf(before.distance_to(other), 1.0) / maxf(e.position.distance_to(other), 1.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_touches.clear()


func _build_chips() -> void:
	for p in game.players.size():
		var pl := game.players[p]
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = SIZE_EXPAND_FILL
		chip.custom_minimum_size.y = 118
		chip.mouse_filter = MOUSE_FILTER_STOP
		chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		chip.gui_input.connect(func(e: InputEvent) -> void:
			# Sentuhan juga datang sebagai klik mouse. Kalau keduanya ditangani, klik
			# yang kedua mengenai latar lembar yang baru terbuka dan menutupnya.
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				open_assets(p))
		var h := Ui.row(12)
		h.add_child(Ui.badge(Ui.char_icon(pl.char, game.board.royal), 72, Ui.PLAYER_COLORS[pl.token]))
		var c := Ui.col(-4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.size_flags_vertical = SIZE_SHRINK_CENTER
		var n := Ui.label(pl.name, 27, Ui.INK_SOFT, 600)
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.add_child(n)
		var cash := Ui.label("", 28 if game.board.royal and game.players.size() == 4 else 35, Ui.INK, 700)
		c.add_child(cash)
		h.add_child(c)
		chip.add_child(h)
		_players_row.add_child(chip)
		var crown := Ui.badge("crown", 48, Ui.CORAL, Color.WHITE)
		crown.size_flags_vertical = SIZE_SHRINK_BEGIN
		crown.visible = false
		h.add_child(crown)
		crowns.append(crown)
		chips.append(chip)
		cash_labels.append(cash)
		name_labels.append(n)
		shown_cash.append(pl.cash)
	_refresh_chips()


func _refresh_chips() -> void:
	for p in chips.size():
		var active := p == game.actor() and game.phase != RintisGame.Phase.OVER
		var out: bool = game.players[p].out
		var style := Ui.box(Ui.CREAM if active else Ui.PAPER, 48, 14, 7, Ui.MANGO if active else Ui.SAND)
		style.border_width_bottom = 12
		style.shadow_size = 8
		style.shadow_color = Color(Ui.INK, 0.22)
		chips[p].add_theme_stylebox_override("panel", style)
		chips[p].modulate.a = 0.55 if out else 1.0
		crowns[p].visible = not game.winning_tiles(p).is_empty() and game.phase != RintisGame.Phase.OVER
		cash_labels[p].text = "Bangkrut" if out else game.currency(shown_cash[p])
		if online:
			name_labels[p].text = "Kamu" if p == online.me else game.players[p].name
			if online.seat_of(game.players[p].token).get("away", false) and not out:
				name_labels[p].text += " (bot)"
	_hand_btn.text = "Kartu\n%d/%d" % [game.players[_human_player()].hand.size(), Board.HAND_LIMIT]
	_hand_btn.visible = game.phase != RintisGame.Phase.OVER
	_mission_btn.visible = game.missions and _hand_btn.visible
	_mission_btn.disabled = not online and game.players[game.actor()].bot
	_challenge_btn.visible = game.challenge >= 0 and game.phase != RintisGame.Phase.OVER
	if game.challenge >= 0:
		var def := game.board.challenge_info(game.challenge)
		_challenge_btn.text = def.name
		_challenge_btn.icon = Ui.icon(def.icon)
	_refresh_round()


func _refresh_round() -> void:
	var text := "Putaran %d" % game.round_no + (" dari %d" % game.round_limit if game.round_limit else "")
	if online and game.phase != RintisGame.Phase.OVER:
		if not online.connected:
			text = "Menyambung lagi"
		elif _waiting and online.seconds_left() in range(0, 31):
			text = "%s: %d detik" % [game.players[game.actor()].name if game.actor() != online.me else "Waktumu", online.seconds_left()]
	if round_label.text != text:
		round_label.text = text


# --- Alur utama ------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	while true:
		_clear_actions()
		await _play_events()
		if game.phase == RintisGame.Phase.OVER:
			DirAccess.remove_absolute(main.account.save_path())
			_show_results()
			return
		_save()
		var p := game.actor()
		if game.players[p].bot:
			_thinking(p)
			await _wait(0.55)
			while _sheet != null:
				await _sheet.tree_exited
			game.apply(Bot.choose(game))
		else:
			_show_actions(p)
			_awaiting = true
			var a: Dictionary = await acted
			_awaiting = false
			game.apply(a)


# --- Mode online -----------------------------------------------------------

var _waiting := false  ## semua kejadian sudah tampil, menunggu server


## Server yang menjalankan aturan. Di sini kejadian ditampilkan satu per satu,
## lalu pilihan pemain dikirim saat gilirannya.
func _run_online() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	while true:
		_clear_actions()
		await _play_events()
		if game.phase == RintisGame.Phase.OVER:
			OnlineRoom.forget_session()
			_show_results()
			return
		if online.queue.is_empty():
			_waiting = true
			_show_turn()
			await online.game_arrived
			_waiting = false
			_awaiting = false
		if _take_update():
			for p in game.players.size():
				shown_cash[p] = game.players[p].cash
			board.setup(game)


## true bila tampilan harus disamakan ulang, bukan dianimasikan.
func _take_update() -> bool:
	var m := online.next_update()
	game = RintisGame.from_dict(m.state)
	board.game = game
	if not m.sync:
		game.events.assign(m.events)
	return m.sync


func _show_turn() -> void:
	var p := game.actor()
	_refresh_chips()
	if online.my_seat().get("away", false) and not game.players[online.me].out:
		_clear_actions()
		_use_card()
		action_box.add_child(_heading("bot", "Bot menggantikanmu", "Kamu terlalu lama tidak memilih.", Ui.BLUE))
		action_box.add_child(Ui.button("Main lagi sendiri", online.send.bind({"t": "back"}), "primary", "play"))
	elif p == online.me:
		_show_actions(p)
		_awaiting = true
	else:
		_thinking(p)


func _process(_dt: float) -> void:
	var full := board.overview or board.still
	_zoom_in.visible = full and board.map_zoom > 0.95
	_zoom_out.visible = full and not _zoom_in.visible
	if online:
		_refresh_round()


func _on_room_lost(text: String) -> void:
	if game.phase == RintisGame.Phase.OVER:
		return
	var s := Sheet.new("Keluar dari ruangan", "users", Ui.CORAL, Color.WHITE, false)
	s.body.add_child(Ui.label(text, 38, Ui.INK, 600, true))
	s.body.add_child(Ui.button("Ke menu", func() -> void: exit_pressed.emit(), "primary"))
	_open(s)


func _wait(t: float) -> void:
	await get_tree().create_timer(t * _speed()).timeout


func _wait_skippable(seconds: float) -> void:
	_skipped = false
	var t := 0.0
	while t < seconds and is_inside_tree():
		_skippable = t >= 0.35
		if _skipped:
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	_skippable = false
	_skipped = false


func _cycle_pace() -> void:
	var names := PACES.keys()
	main.settings.pace = names[(names.find(main.settings.pace) + 1) % names.size()]
	main.save_settings()
	_refresh_pace()


func _refresh_pace() -> void:
	if _pace_btn:
		_pace_btn.text = PACE_LABELS.get(main.settings.pace, "1x")


func _speed() -> float:
	var pace: float = PACES[main.settings.pace]
	# Menyusul server hanya kalau sudah tertinggal beberapa langkah.
	if online and online.queue.size() > 2:
		pace = minf(pace, 1.0 if online.queue.size() <= 4 else 0.5)
	return pace


func act(a: Dictionary) -> void:
	if not _awaiting:
		return
	if online:
		_awaiting = false
		online.act(a)
		_thinking(game.actor())
	else:
		acted.emit(a)


func _save() -> void:
	var f := FileAccess.open(main.account.save_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(JSON.from_native(game.to_dict())))


static func load_save(path: String) -> RintisGame:
	if not FileAccess.file_exists(path):
		return null
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if raw == null:
		return null
	var d: Variant = JSON.to_native(raw)
	return RintisGame.from_dict(d) if d is Dictionary else null


func _play_events() -> void:
	var list := game.take_events()
	for e in list:
		# Cap TERBELI hanya untuk pembelian, bukan gadai atau warisan utang.
		var bought: int = e.tile if e.t == "own" and _was_free.get(e.tile, false) and game.tiles[e.tile].owner >= 0 else -1
		match e.t:
			"turn":
				_refresh_chips()
				board.highlight = -1
				board.refresh_rents()  # sewa berubah saat tantangan datang atau berakhir
				await board.follow(e.p)
				if e.p == online.me if online else not game.players[e.p].bot:
					main.sfx("turn")
				_say(_turn_text(e.p))
				await _wait(0.3)
			"roll":
				# Bot melempar dengan tenaga acak. Tenaga pemain lain tidak dikirim.
				var own: bool = e.p == online.me if online else not game.players[e.p].bot
				var power := _power if own else randf_range(0.15, 0.85) if game.players[e.p].bot else 0.5
				_power = 0.5
				await board.roll_dice(e.p, e.d1, e.d2, 1.0 * _speed(), power)
				_fx.dice_result(e.d1, e.d2, _speed())
				if e.d2 == 0:
					main.sfx("bad")
					_say("%s: 1 dadu pecah! Keluar %d" % [game.players[e.p].name, e.d1])
				else:
					_say("%s dapat %d" % [game.players[e.p].name, e.d1 + e.d2] + (", kembar!" if e.d1 == e.d2 else ""))
				await _wait(0.35)
			"move":
				await board.walk(e.p, e.from, e.steps, 0.27 * _speed())
				board.highlight = board.token_tile[e.p]
			"server":
				main.sfx("bad")
				await board.jump(e.p, Board.SERVER_POS, 0.9 * _speed())
				board.highlight = Board.SERVER_POS
			"cash":
				await _animate_cash(e)
			"card":
				await _show_card(e)
			"used":
				_say("%s memakai %s" % [game.players[e.p].name, game.card_name(e.card)])
				main.sfx("card")
				_fx.card_badge(e.card in ["shield", "tax", "rent"])
				_refresh_chips()
				await _wait(0.8)
			"challenge":
				await _show_challenge(game.board.challenge_info(e.id))
			"own":
				board.sync_tile(e.tile)
				board.refresh_rents()
				if e.tile == bought:
					_fx.stamp("TERBELI", board.tile_screen(e.tile), Ui.CORAL, 0.9 * _speed())
					await _wait(0.35)
			"takeover":
				main.sfx("build")
				_fx.stamp("DIAMBIL ALIH", board.tile_screen(e.tile), Ui.PURPLE, 1.1 * _speed())
				await board.swap_flag(e.tile)
				board.refresh_rents()
				await _wait(0.4)
			"build":
				# Pembangunan sendiri dilihat dari dekat; milik lawan lebih singkat.
				var mine: bool = e.p == online.me if online else not game.players[e.p].bot
				var ruined: bool = game.challenge >= 0 and game.board.challenge_info(game.challenge).has("ruin") and list.any(func(x: Dictionary) -> bool: return x.t == "challenge")
				if ruined:
					main.sfx("bad")
				await board.build_up(e.tile, _levels[e.tile], _speed() * (1.0 if mine else 0.7), mine, ruined)
				if ruined:
					_fx.stamp("RUSAK", board.tile_screen(e.tile), Ui.CORAL, 0.8 * _speed())
				else:
					main.sfx("build")
				if e.level == Board.MAX_LEVEL:
					_fx.stamp("ISTANA" if game.board.royal else "IKON KOTA", board.tile_screen(e.tile), Ui.GREEN, 1.0 * _speed())
				await _wait(0.3)
			"auction":
				_say("Lelang %s dimulai" % game.board.tiles[e.tile].name)
				await _wait(0.4)
			"bid":
				var who: String = game.players[e.p].name
				_say("%s menawar %s" % [who, game.currency(e.amount)] if e.amount else "%s mundur dari lelang" % who)
				_refresh_chips()
				await _wait(0.3)
			"offer":
				_say("%s menawar %s untuk %s" % [game.players[e.p].name, game.currency(e.amount), game.board.tiles[e.tile].name])
				_refresh_chips()
				await _wait(0.6)
			"debt":
				main.sfx("bad")
				_say("%s kekurangan uang" % game.players[e.p].name)
			"bankrupt":
				main.sfx("bad")
				_refresh_chips()
				board.hide_token(e.p)
				await _wait(0.8)
			"log":
				_say(e.text)
				await _wait(0.5)
	for i in Board.SIZE:
		_was_free[i] = game.tiles[i].owner < 0
		_levels[i] = game.tiles[i].level
	_refresh_chips()
	await _warn_near_win()


var _was_free := {}
## Tingkat bangunan yang sedang tampil di papan.
var _levels := {}
var _warned := {}


## Memberi tahu sekali setiap kali seorang pemain tinggal satu kota dari menang.
func _warn_near_win() -> void:
	if game.phase == RintisGame.Phase.OVER:
		return
	for p in game.players.size():
		var need := game.winning_tiles(p)
		if need.is_empty():
			_warned.erase(p)
		elif not _warned.has(p):
			_warned[p] = true
			var names := need.map(func(i: int) -> String: return game.board.tiles[i].name)
			var who := "Kamu" if online and p == online.me else str(game.players[p].name)
			main.sfx("card")
			_say("%s tinggal %s lagi untuk menang!" % [who, " atau ".join(names.slice(0, 3))])
			await _wait(1.4)


func _turn_text(p: int) -> String:
	return "Giliranmu" if online and p == online.me else "Giliran %s" % game.players[p].name


func _on_knock() -> void:
	main.sfx("step")


func _on_throw(power: float) -> void:
	main.sfx("dice", lerpf(-7.0, 4.0, power))


func _say(text: String) -> void:
	if text == "":
		_recent_logs.clear()
		log_label.text = ""
		_log_pill.visible = false
		return
	if _recent_logs.is_empty() or _recent_logs[-1] != text:
		_recent_logs.append(text)
		if _recent_logs.size() > 2:
			_recent_logs.remove_at(0)
	log_label.text = "\n".join(_recent_logs)
	_log_pill.visible = true
	_log_pill.reset_size()


func _animate_cash(e: Dictionary) -> void:
	main.sfx("cash")
	var from := _chip_point(e.from) if e.from >= 0 else board.token_screen(e.to)
	var to := _chip_point(e.to) if e.to >= 0 else board.token_screen(e.from)
	_fx.coins(from, to, clampi(2 + e.amount / 60, 3, 9), 0.5 * _speed(), e.from < 0)
	for side in [[e.from, -1], [e.to, 1]]:
		var p: int = side[0]
		if p < 0:
			continue
		shown_cash[p] += side[1] * e.amount
		var f := Ui.label(("+" if side[1] > 0 else "-") + str(e.amount), 44, Color("9be04f") if side[1] > 0 else Color("ff8a70"), 800)
		f.add_theme_constant_override("outline_size", 14)
		f.add_theme_color_override("font_outline_color", Ui.INK)
		_sheet_layer.add_child(f)
		f.global_position = chips[p].global_position + Vector2(chips[p].size.x * 0.4, chips[p].size.y)
		var tw := f.create_tween()
		tw.tween_property(f, "position:y", f.position.y + 46, 0.7)
		tw.parallel().tween_property(f, "modulate:a", 0.0, 0.7).set_delay(0.35)
		tw.tween_callback(f.queue_free)
	_refresh_chips()
	await _wait(0.35)


func _chip_point(p: int) -> Vector2:
	return chips[p].global_position + chips[p].size * Vector2(0.18, 0.5)


func _show_card(e: Dictionary) -> void:
	_say("")
	main.sfx("card")
	_clear_actions()
	_use_card()
	var style: Array = {
		"inovasi": ["gift", "Kartu Kejutan", Ui.MANGO],
		"gotong": ["handshake", "Kartu Gotong Royong", Color("ff9d5c")],
		"rescue": ["heart-pulse", "Kartu Pemulihan", Ui.GREEN],
	}[e.deck]
	action_box.add_child(_heading(style[0], style[1], "Untuk %s" % game.players[e.p].name, style[2], Ui.INK))
	action_box.add_child(Ui.label(e.text, 38, Ui.INK, 700, true))
	action_box.add_child(Ui.centered(Ui.label("Ketuk untuk lanjut", 26, Ui.INK_SOFT, 600)))
	_fx.reveal(action_box.get_parent())
	# Kartu sudah cukup lama untuk dibaca, jadi tidak ikut melambat.
	await _wait_skippable((2.0 if game.players[e.p].bot else 2.6) / maxf(_speed(), 1.0) * _speed())
	_clear_actions()


func _challenge_text(def: Dictionary) -> String:
	if def.has("region"):
		var names: PackedStringArray = []
		for i in game.board.cluster_tiles(game.closed_cluster):
			names.append(game.board.tiles[i].name)
		return "Bebas sewa putaran ini di %s." % ", ".join(names)
	if def.has("duration") and game.round_no > game.last_challenge:
		return "Putaran terakhir pandemi. Sewa masih turun 25%."
	return def.text


func _show_challenge(def: Dictionary) -> void:
	_say("")
	var good: bool = def.get("good", false)
	main.sfx("card" if good else "bad")
	_clear_actions()
	_use_card()
	action_box.add_child(_heading(def.icon, def.name, "Peristiwa untuk semua pemain", Ui.GREEN if good else Ui.CORAL))
	action_box.add_child(Ui.label(_challenge_text(def), 38, Ui.INK, 700, true))
	if def.has("ruin"):
		action_box.add_child(Ui.label(RUIN_NOTE, 30, Ui.INK_SOFT, 600, true))
	action_box.add_child(Ui.centered(Ui.label("Ketuk untuk lanjut", 26, Ui.INK_SOFT, 600)))
	_refresh_chips()
	_fx.reveal(action_box.get_parent())
	if def.name == "Banjir":
		_fx.rain(3.0)
		board.flood()
	elif def.name in ["Gempa Bumi", "Gunung Meletus"]:
		board.quake()
	elif def.name == "Angin Puting Beliung":
		_fx.gust()
	elif def.name == "Kebakaran":
		_fx.embers()
	elif good:
		_fx.confetti(1.5)
	elif def.name in ["Mati Lampu", "Kabut Tebal"]:
		_fx.blackout(3.0)
	await _wait_skippable(3.2 / maxf(_speed(), 1.0) * _speed())
	_clear_actions()


const RUIN_NOTE := "Kartu Bebas Bencana otomatis mencegah satu kerusakan. Bangunan tingkat maksimal aman. Jika rusak, bantuan mengganti separuh biaya bangun."


func _open_challenge() -> void:
	var def := game.board.challenge_info(game.challenge)
	var s := Sheet.new(def.name, def.icon, Ui.GREEN if def.get("good", false) else Ui.CORAL, Color.WHITE)
	s.body.add_child(Ui.label(_challenge_text(def), 38, Ui.INK, 600, true))
	if def.has("ruin"):
		s.body.add_child(Ui.label(RUIN_NOTE, 34, Ui.INK_SOFT, 600, true))
	s.body.add_child(Ui.label("Frekuensi %s. Peristiwa diacak dengan kunci yang sama seperti dadu." % Board.FREQUENCIES[game.frequency], 32, Ui.INK_SOFT, 500, true))
	_open(s)


# --- Panel aksi ------------------------------------------------------------

func _clear_actions() -> void:
	for c in _action_root().get_children():
		_action_root().remove_child(c)
		c.queue_free()
	action_box = _action_root()


var _root_box: VBoxContainer


func _action_root() -> VBoxContainer:
	if _root_box == null:
		_root_box = action_box
	return _root_box


## Isi berikutnya ditaruh di kartu putih (opsional garis tepi warna kluster).
func _use_card(accent := Color.TRANSPARENT) -> void:
	var c := Ui.card(48, 30)
	if accent.a > 0.0:
		var s := c.get_theme_stylebox("panel") as StyleBoxFlat
		s.set_border_width_all(4)
		s.border_color = Color(accent, 0.55)
	_action_root().add_child(c)
	action_box = Ui.col(18)
	c.add_child(action_box)
	_fit()


func _roll_button(mid: VBoxContainer, dice: Control, caption: String, color: Color) -> void:
	var button := Button.new()
	button.focus_mode = FOCUS_NONE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(604, 184)
	for state in ["normal", "hover", "pressed"]:
		var style := Ui.box(color.darkened(0.1) if state == "pressed" else color, 86)
		button.add_theme_stylebox_override(state, style)
		style.border_color = Color("a9421d")
		style.border_width_bottom = 5 if state == "pressed" else 18
		style.shadow_size = 10
		style.shadow_color = Color(Ui.INK, 0.35)
		style.shadow_offset = Vector2(0, 7)
	mid.add_child(button)
	_primary = button
	var content := Ui.row(18)
	content.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	content.offset_bottom = -18
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	dice.custom_minimum_size = Vector2(184, 144)
	content.add_child(dice)
	var label := Ui.centered(Ui.label(caption, 54, Color.WHITE, 700))
	label.custom_minimum_size.x = 340
	label.add_theme_color_override("font_shadow_color", Color("b7431b"))
	label.add_theme_constant_override("shadow_offset_y", 5)
	content.add_child(label)
	button.add_child(content)
	_throwable(button, label, dice)
	if not main.settings.get("held", false):
		var hint := Ui.centered(Ui.label("Tahan untuk lebih kencang", 27, Color.WHITE, 700))
		hint.add_theme_constant_override("outline_size", 12)
		hint.add_theme_color_override("font_outline_color", Ui.INK)
		mid.add_child(hint)


## Baris bawah: aset, satu tombol besar, dan catatan dadu.
func _dock(color: Color, center: Control, action: Dictionary, caption: String) -> void:
	var h := Ui.row(0)
	_action_root().add_child(h)
	_fit()
	var assets := Ui.round_button("building-2", Ui.PURPLE, 148, open_assets)
	var p := _human_player()
	var ready_count := _buildable(p) if p == game.actor() else 0
	if ready_count > 0:
		var dot := Ui.badge("arrow-up", 60, Ui.GREEN, Color.WHITE)
		dot.position = Vector2(100, -14)
		assets.add_child(dot)
	h.add_child(assets)
	h.add_child(Ui.spacer())
	var mid := Ui.col(10)
	h.add_child(mid)
	if action.get("do") == "roll":
		_roll_button(mid, center, caption, color)
	else:
		var big := Ui.round_button("", color, 300, func() -> void: act(action))
		big.disabled = action.is_empty()
		_primary = big
		center.set_anchors_and_offsets_preset(PRESET_CENTER)
		center.offset_left = -92
		center.offset_right = 92
		center.offset_top = -92
		center.offset_bottom = 92
		big.add_child(center)
		mid.add_child(big)
		var cap := Ui.card(44, 10)
		(cap.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 34
		(cap.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 34
		cap.size_flags_horizontal = SIZE_SHRINK_CENTER
		cap.add_child(Ui.centered(Ui.label(caption, 36, Ui.INK, 700)))
		mid.add_child(cap)
	h.add_child(Ui.spacer())
	h.add_child(Ui.round_button("history", Ui.GREEN, 148, open_dice_log))


func _human_player() -> int:
	if online:
		return online.me
	var p := game.actor()
	if not game.players[p].bot:
		return p
	for k in game.players.size():
		if not game.players[k].bot and not game.players[k].out:
			return k
	return p


func _buildable(p: int) -> int:
	var n := 0
	for i in Board.SIZE:
		n += int(game.can_build(p, i))
	return n


func _has_manage_action(p: int) -> bool:
	if _buildable(p) > 0 or game.players[p].loan > 0:
		return true
	var pl := game.players[p]
	for i in Board.SIZE:
		var t := game.tiles[i]
		if game.can_auction(p, i):
			return true
		if t.owner == p and t.pawned and pl.cash >= game.board.redeem_cost(i):
			return true
		if not game.quick() and t.owner >= 0 and t.owner != p and game.can_offer(p, i):
			return true
	return false


func _auto_end_turn(p: int) -> void:
	_dock(Ui.GREEN, Ui.icon_rect("check", 184), {"do": "end_turn"}, "Selesai giliran")
	await get_tree().create_timer(0.4).timeout
	if is_inside_tree() and _awaiting and _sheet == null and game.phase == RintisGame.Phase.MANAGE and game.actor() == p and not _has_manage_action(p):
		act({"do": "end_turn"})


func _cash_after_label(cash: int, cost: int) -> Label:
	var left := cash - cost
	return Ui.label("Sisa uang setelah bayar: %s" % game.currency(left), 28, Ui.CORAL if left < 100 else Ui.INK_SOFT, 600, true)


func _heading(icon_name: String, title: String, sub: String, bg: Color, fg := Color.WHITE) -> Control:
	var h := Ui.row(20)
	h.add_child(Ui.badge(icon_name, 92, bg, fg))
	var c := Ui.col(-2)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.add_child(Ui.label(title, 44, Ui.INK, 800, true))
	if sub != "":
		c.add_child(Ui.label(sub, 30, Ui.INK_SOFT, 600, true))
	h.add_child(c)
	return h


func _player_heading(p: int, title: String, sub := "") -> Control:
	var pl := game.players[p]
	return _heading(Ui.char_icon(pl.char, game.board.royal), title, sub, Ui.PLAYER_COLORS[pl.token], Ui.INK)


func _tile_heading(i: int, sub: String, price_tag := "") -> Control:
	var def := game.board.tiles[i]
	return Ui.city_banner(def.name, sub, game.board.tile_icon(i), game.board.tile_color(i), price_tag, def.name, game.board.royal)


## Menampilkan 3 kota sewarna beserta pemiliknya agar progres kluster langsung terbaca.
func _cluster_strip(i: int) -> Control:
	var def := game.board.tiles[i]
	if def.kind != Board.Kind.CITY:
		return Control.new()
	var mates := game.board.cluster_tiles(def.cluster)
	var accent := game.board.tile_color(i)
	var h := Ui.row(10)
	for k in mates:
		var t := game.tiles[k]
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = SIZE_EXPAND_FILL
		var s := Ui.box(Ui.CREAM if k == i else Ui.SAND, 16, 10, 3 if k == i else 1, accent if k == i else Color(Ui.INK, 0.12))
		pill.add_theme_stylebox_override("panel", s)
		var r := Ui.row(8)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(20, 20)
		dot.size_flags_vertical = SIZE_SHRINK_CENTER
		var dot_color := Ui.PLAYER_COLORS[game.players[t.owner].token] if t.owner >= 0 else Color(Ui.INK, 0.2)
		dot.add_theme_stylebox_override("panel", Ui.box(dot_color, 10, 0, 2, Ui.INK if t.owner >= 0 else Color.TRANSPARENT))
		r.add_child(dot)
		var lbl := Ui.label(game.board.tiles[k].name, 23, Ui.INK if k == i else Ui.INK_SOFT, 800 if k == i else 600)
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(lbl)
		pill.add_child(r)
		h.add_child(pill)
	return h


func _thinking(p: int) -> void:
	_dock(Color("c9bfae"), Ui.icon_rect(Ui.char_icon(game.players[p].char, game.board.royal), 184), {}, _turn_text(p))


func _buttons(list: Array) -> void:
	var h := Ui.row(16)
	for b: Button in list:
		h.add_child(b)
	action_box.add_child(h)


func _btn(text: String, a: Dictionary, kind := "primary", icon_name := "", enabled := true) -> Button:
	var b := Ui.button(text, act.bind(a), kind, icon_name, 36)
	b.disabled = not enabled
	return b


func _show_actions(p: int) -> void:
	_clear_actions()
	var pl := game.players[p]
	var simple: bool = game.phase == RintisGame.Phase.MANAGE or (game.phase == RintisGame.Phase.ROLL and pl.server < 0)
	if not simple:
		var accent := Color.TRANSPARENT
		match game.phase:
			RintisGame.Phase.BUY: accent = game.board.tile_color(pl.pos)
			RintisGame.Phase.AUCTION: accent = game.board.tile_color(game.auction.tile)
			RintisGame.Phase.TAKEOVER: accent = game.board.tile_color(game.takeover)
			RintisGame.Phase.TRADE: accent = game.board.tile_color(game.trade.tile)
		_use_card(accent)
	match game.phase:
		RintisGame.Phase.ROLL:
			if pl.server >= 0:
				action_box.add_child(_player_heading(p, pl.name, "Di %s, percobaan %d dari 3" % [game.board.tiles[Board.SERVER_POS].name, pl.server + 1]))
				_buttons([_btn("Bayar " + game.currency(Board.SERVER_FEE), {"do": "pay_server"}, "dark", "", pl.cash >= Board.SERVER_FEE),
					_btn("Kartu (%d)" % pl.hand.count("pass"), {"do": "use_pass"}, "dark", "", "pass" in pl.hand)])
				var b := Ui.button("Coba dadu kembar", func() -> void: pass, "primary", "dices", 36)
				action_box.add_child(b)
				_throwable(b)
			else:
				_dock(Ui.ORANGE, DiceIcon.new(), {"do": "roll"}, "Jalan lagi" if game.can_reroll else "Lempar dadu")
		RintisGame.Phase.BUY:
			var i: int = pl.pos
			var price := game.board.price(i)
			action_box.add_child(_tile_heading(i, _tile_sub(i), "Harga %s" % game.currency(price)))
			if game.board.tiles[i].kind == Board.Kind.CITY:
				action_box.add_child(_cluster_strip(i))
			action_box.add_child(_rent_table(i))
			if pl.cash >= price:
				action_box.add_child(_cash_after_label(pl.cash, price))
			_buttons([_btn("Lewati", {"do": "decline"}, "plain") if game.quick() else _btn("Lelang", {"do": "decline"}, "plain", "gavel"),
				_btn("Beli %s" % game.currency(price), {"do": "buy"}, "primary", "", pl.cash >= price)])
			if pl.cash < price and game.raisable(p) >= price:
				action_box.add_child(Ui.label("Uang kurang. Gadai atau jual bangunan lewat Aset.", 28, Ui.INK_SOFT, 600, true))
				action_box.add_child(Ui.button("Kelola aset", open_assets, "plain", "building-2", 34))
		RintisGame.Phase.AUCTION:
			var au := game.auction
			var lead: String = "Belum ada tawaran" if au.leader < 0 else "%s memimpin, %s" % [game.players[au.leader].name, game.currency(au.bid)]
			action_box.add_child(_tile_heading(au.tile, lead, "Harga %s" % game.currency(game.board.price(au.tile))))
			if game.board.tiles[au.tile].kind == Board.Kind.CITY:
				action_box.add_child(_cluster_strip(au.tile))
			if au.has("seller"):
				action_box.add_child(Ui.label("Penjual • %s" % game.players[au.seller].name, 30, Ui.INK_SOFT, 600))
			action_box.add_child(Ui.label("%s, berani tawar berapa?" % pl.name, 32, Ui.INK, 700))
			var bids: Array = []
			for add: int in [10, 50, 100]:
				bids.append(_btn(game.currency(au.bid + add), {"do": "bid", "amount": au.bid + add}, "primary", "", pl.cash >= au.bid + add))
			_buttons(bids)
			action_box.add_child(_btn("Mundur", {"do": "pass_bid"}, "plain"))
		RintisGame.Phase.DEBT:
			var due: int = game.payments[0].amount
			if _sell_next(pl.cash, due):
				action_box.add_child(_player_heading(p, "Menjual aset…", "Untuk membayar %s" % game.currency(due)))
				return
			action_box.add_child(_player_heading(p, "Harus bayar %s" % game.currency(due),
				"%s, uangmu %s" % [pl.name, game.currency(pl.cash)]))
			if pl.cash < due:
				if not pl.aid:
					action_box.add_child(_btn("Bantuan sekali pakai +%s" % game.currency(RintisGame.AID), {"do": "aid"}, "primary", "heart-pulse"))
				if not pl.borrowed:
					action_box.add_child(Ui.button("Pinjam dari bank", _open_bank, "dark", "banknote", 34))
				if game.raisable(p) >= due:
					action_box.add_child(Ui.button("Jual otomatis", _open_auto_sell, "warm", "zap", 34))
				if game.raisable(p) + (0 if pl.aid else RintisGame.AID) + (0 if pl.borrowed else RintisGame.LOAN) < due:
					action_box.add_child(Ui.label("Perlu lelang agar bisa membayar. Pilih aset tanpa bangunan. Jika tak cukup, kamu bangkrut.", 30, Ui.CORAL, 600, true))
			_buttons([Ui.button("Pilih sendiri", open_assets, "plain", "building-2", 36),
				_btn("Bayar", {"do": "settle"}, "primary", "", pl.cash >= due)])
		RintisGame.Phase.MANAGE:
			if not _has_manage_action(p):
				_auto_end_turn(p)
			else:
				_dock(Ui.GREEN, Ui.icon_rect("check", 184), {"do": "end_turn"}, "Selesai giliran")
		RintisGame.Phase.TAKEOVER:
			var i := game.takeover
			var cost := game.takeover_cost(p, i)
			action_box.add_child(_tile_heading(i, "Milik %s • %s" % [game.players[game.tiles[i].owner].name, game.board.levels[game.tiles[i].level]], "Ambil alih %s" % game.currency(cost)))
			action_box.add_child(_cluster_strip(i))
			var win := i in game.winning_tiles(p)
			action_box.add_child(Ui.label("Ambil alih petak ini dan langsung menang!" if win else "Ambil alih petak ini%s?" % (" beserta bangunannya" if game.tiles[i].level > 0 else ""), 34, Ui.CORAL if win else Ui.INK, 700, true))
			action_box.add_child(_cash_after_label(pl.cash, cost))
			_buttons([_btn("Lewati", {"do": "skip_takeover"}, "plain"), _btn("Bayar %s" % game.currency(cost), {"do": "takeover"}, "warm", "flag")])
		RintisGame.Phase.TRADE:
			var tr := game.trade
			action_box.add_child(_tile_heading(tr.tile, "%s menawar petakmu" % game.players[tr.from].name, "Tawaran %s" % game.currency(tr.amount)))
			if game.board.tiles[tr.tile].kind == Board.Kind.CITY:
				action_box.add_child(_cluster_strip(tr.tile))
			action_box.add_child(Ui.label("%s, jual seharga %s? Harga aslinya %s." % [pl.name, game.currency(tr.amount), game.currency(game.board.price(tr.tile))], 34, Ui.INK, 700, true))
			_buttons([_btn("Tolak", {"do": "reject"}, "plain"), _btn("Jual", {"do": "accept"})])


## Menjalankan langkah berikutnya dari jual otomatis. false bila tidak ada.
func _sell_next(cash: int, due: int) -> bool:
	if _auto.get("due", -1) != due or (cash < due and _auto.steps.is_empty()):
		_auto = {}
		return false
	var a: Dictionary = {"do": "settle"} if cash >= due else _auto.steps.pop_front()
	if cash >= due:
		_auto = {}
	act.call_deferred(a)  # Setelah layar siap menerima pilihan.
	return true


func _open_auto_sell() -> void:
	var p := _human_actor()
	if p < 0 or game.phase != RintisGame.Phase.DEBT:
		return
	var due: int = game.payments[0].amount
	var s := Sheet.new("Jual otomatis", "zap", Ui.ORANGE, Color.WHITE)
	s.body.add_child(Ui.label("Pilih yang ingin dijaga. Tagihan %s langsung dibayar setelah uangnya cukup." % game.currency(due), 34, Ui.INK, 500, true))
	for rule: String in AutoSell.RULES:
		var steps := AutoSell.plan(game, p, rule)
		if steps.is_empty():
			continue
		s.body.add_child(Ui.button(AutoSell.RULES[rule][0], func() -> void:
			s.close()
			if _human_actor() == p and game.phase == RintisGame.Phase.DEBT:
				_auto = {"due": due, "steps": steps}
				_show_actions(p), "warm"))
		s.body.add_child(Ui.label(AutoSell.RULES[rule][1], 32, Ui.INK_SOFT, 500, true))
		s.body.add_child(Ui.label(_sale_text(steps, game.players[p].cash - due), 32, Ui.INK, 700, true))
	_open(s)


func _sale_text(steps: Array[Dictionary], left: int) -> String:
	var pawned: Array[String] = []
	var sold := {}
	for a in steps:
		left += AutoSell.worth(game, a)
		var title: String = game.board.tiles[a.tile].name
		if a.do == "pawn":
			pawned.append(title)
		else:
			sold[title] = sold.get(title, 0) + 1
	var lines: Array[String] = []
	if not sold.is_empty():
		lines.append("Jual bangunan: " + ", ".join(sold.keys().map(func(k: String) -> String: return "%s (%d tingkat)" % [k, sold[k]])))
	if not pawned.is_empty():
		lines.append("Gadai: " + ", ".join(pawned))
	lines.append("Sisa uang setelah bayar: " + game.currency(left))
	return "\n".join(lines)


func _tile_sub(i: int) -> String:
	var def := game.board.tiles[i]
	if def.kind != Board.Kind.CITY:
		return "Transportasi"
	if game.board.royal:
		var region := Board.SIDES.find_custom(func(bounds: Vector2i) -> bool: return i >= bounds.x and i <= bounds.y)
		return "Wilayah %d • %s" % [region + 1, Board.ROYAL_GROUPS[def.cluster]]
	return Board.CLUSTERS[def.cluster].name


func _rent_table(i: int, current := -1) -> Control:
	var h := Ui.row(8)
	var heads: Array = []
	var vals: Array = []
	if game.board.tiles[i].kind == Board.Kind.NET:
		heads = ["Punya 1", "Punya 2", "Punya 3"]
		vals = Board.NET_RENT.slice(1)
	else:
		heads = game.board.levels
		for l in 5:
			vals.append(game.board.city_rent(i, l))
	var accent := game.board.tile_color(i)
	for k in heads.size():
		var on := k == current
		var is_icon: bool = game.board.tiles[i].kind == Board.Kind.CITY and k == Board.MAX_LEVEL
		var p := PanelContainer.new()
		p.size_flags_horizontal = SIZE_EXPAND_FILL
		var bg := Ui.MANGO if on else (Color("f6e4b8") if is_icon else Ui.SAND)
		p.add_theme_stylebox_override("panel", Ui.box(bg, 18, 10, 3 if on else 1, accent if on else Color(Ui.INK, 0.12)))
		var c := Ui.col(-4)
		c.add_child(Ui.centered(Ui.label(("★ " if is_icon else "") + heads[k], 22, Ui.INK if on or is_icon else Ui.INK_SOFT, 700 if on or is_icon else 600)))
		c.add_child(Ui.centered(Ui.label(str(vals[k]), 36, Ui.INK, 800)))
		p.add_child(c)
		h.add_child(p)
	var v := Ui.col(6)
	v.add_child(Ui.label("Sewa (emas)" if game.board.royal else "Sewa (juta rupiah)", 26, Ui.INK_SOFT, 600))
	v.add_child(h)
	return v


# --- Lembar ----------------------------------------------------------------

func _open(s: Sheet) -> void:
	if _chat and game.phase != RintisGame.Phase.OVER:
		_chat.close()
	if _sheet != null:
		_sheet.queue_free()
	_sheet = s
	s.tree_exited.connect(func() -> void:
		if _sheet == s:
			_sheet = null)
	_sheet_layer.add_child(s)


func close_sheet() -> bool:
	if _chat and _chat.close():
		return true
	if _sheet == null or game.phase == RintisGame.Phase.OVER:
		return false
	_sheet.close()
	return true


func _human_actor() -> int:
	var p := game.actor()
	return p if _awaiting and not game.players[p].bot else -1


func open_tile(i: int) -> void:
	var def := game.board.tiles[i]
	var bg := game.board.tile_color(i)
	var s := Sheet.new(def.name, game.board.tile_icon(i), bg, Color.WHITE)
	if not game.board.is_ownable(i):
		var hero := Ui.row(22)
		hero.add_child(Ui.landmark_preview(def.name, bg, Vector2(184, 150), game.board.royal))
		var desc := Ui.label(_special_text(i), 36, Ui.INK, 500, true)
		desc.size_flags_vertical = SIZE_SHRINK_CENTER
		hero.add_child(desc)
		s.body.add_child(hero)
		_open(s)
		return
	var t := game.tiles[i]
	var is_city: bool = def.kind == Board.Kind.CITY
	var owner_text := "Belum dimiliki" if t.owner < 0 else "Milik %s%s" % [game.players[t.owner].name, " (Digadai)" if t.pawned else ""]
	var hero := Ui.row(20)
	hero.add_child(Ui.landmark_preview(def.name, bg, Vector2(186, 154), game.board.royal))
	var side := Ui.col(12)
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	side.size_flags_vertical = SIZE_SHRINK_CENTER
	side.add_child(Ui.label("%s • %s" % [_tile_sub(i), owner_text], 32, Ui.INK, 700, true))
	var stats := Ui.row(12)
	stats.add_child(Ui.stat_pill("Harga", game.currency(def.price)))
	if t.owner >= 0:
		stats.add_child(Ui.stat_pill("Sewa", game.currency(game.rent(i)), bg))
	if is_city:
		stats.add_child(Ui.stat_pill("Bangun", game.currency(game.build_cost(_human_player(), i))))
	side.add_child(stats)
	hero.add_child(side)
	s.body.add_child(hero)
	if is_city:
		s.body.add_child(_cluster_strip(i))
	s.body.add_child(_rent_table(i, t.level if is_city and t.owner >= 0 else -1))
	if is_city:
		s.body.add_child(Ui.label("Punya semua petak sewarna membuat sewa lahan dua kali lipat.", 28, Ui.INK_SOFT, 500, true))
	if game.quick() and t.owner >= 0:
		s.body.add_child(Ui.label("Aman dari ambil alih karena sudah punya %s." % game.board.levels[Board.MAX_LEVEL] if t.level >= Board.MAX_LEVEL
			else "Lawan yang singgah bisa mengambil alih dengan %s." % game.currency(RintisGame.TAKEOVER_FACTOR * (def.price + t.level * game.board.build_cost(i))), 28, Ui.INK_SOFT, 600, true))
	var p := _human_actor()
	var run := func(a: Dictionary) -> void:
		s.close()
		act(a)
	if p >= 0 and t.owner == p and game.can_manage(p):
		if t.pawned:
			var b := Ui.button("Tebus %s" % game.currency(game.board.redeem_cost(i)), run.bind({"do": "redeem", "tile": i}), "primary", "lock")
			b.disabled = game.players[p].cash < game.board.redeem_cost(i) or game.phase == RintisGame.Phase.DEBT
			s.body.add_child(b)
		else:
			if is_city:
				var why := game.build_block_reason(p, i)
				var bcost := game.build_cost(p, i)
				var text := why if why != "" else "Bangun %s, %s" % [game.board.levels[t.level + 1], game.currency(bcost)]
				var b := Ui.button(text, run.bind({"do": "build", "tile": i}), "primary", "house")
				b.disabled = why != ""
				s.body.add_child(b)
				if why == "":
					s.body.add_child(_cash_after_label(game.players[p].cash, bcost))
			if t.level > 0:
				s.body.add_child(Ui.button("Jual satu tingkat, dapat %s" % game.currency(game.board.build_cost(i) / 2), run.bind({"do": "sell_level", "tile": i}), "plain", "minus"))
			else:
				s.body.add_child(Ui.button("Gadaikan, dapat %s" % game.currency(game.board.pawn_value(i)), run.bind({"do": "pawn", "tile": i}), "plain", "banknote"))
				if game.can_auction(p, i):
					var minimum := game.board.pawn_value(i) + RintisGame.AUCTION_STEP
					s.body.add_child(Ui.button("Lelang mulai %s" % game.currency(minimum), run.bind({"do": "auction", "tile": i}), "dark", "gavel"))
					s.body.add_child(Ui.label("Sekali per putaran. Jika tidak ada penawar, aset tetap milikmu.", 30, Ui.INK_SOFT, 500, true))
	elif p >= 0 and t.owner >= 0 and t.owner != p:
		if game.can_offer(p, i):
			_add_offer(s, i, p, run)
		elif t.level > 0 and not game.quick():
			s.body.add_child(Ui.label("Petak yang sudah dibangun tidak bisa ditawar.", 32, Ui.INK_SOFT, 600, true))
	_open(s)


func _add_offer(s: Sheet, i: int, p: int, run: Callable) -> void:
	var cash: int = game.players[p].cash
	_offer_amount = mini(int(game.board.price(i) * 1.5), cash)
	var value := Ui.centered(Ui.label("", 52, Ui.INK, 800))
	value.size_flags_horizontal = SIZE_EXPAND_FILL
	value.size_flags_vertical = SIZE_SHRINK_CENTER
	var change := func(d: int) -> void:
		_offer_amount = clampi(_offer_amount + d, 10, cash)
		value.text = game.currency(_offer_amount)
	change.call(0)
	var h := Ui.row(18)
	var minus := Ui.button("", change.bind(-10), "plain", "minus")
	var plus := Ui.button("", change.bind(10), "plain", "plus")
	for b: Button in [minus, plus]:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		b.custom_minimum_size.x = 150
	h.add_child(minus)
	h.add_child(value)
	h.add_child(plus)
	s.body.add_child(h)
	s.body.add_child(Ui.button("Kirim tawaran", func() -> void: run.call({"do": "offer", "tile": i, "amount": _offer_amount}), "primary", "handshake"))


func _special_text(i: int) -> String:
	match game.board.tiles[i].kind:
		Board.Kind.START: return "Setiap kali melewati petak ini, terima %s." % game.currency(game.start_bonus())
		Board.Kind.CARD: return "Ambil satu kartu dan jalankan isinya. Tumpukan kartu dikocok acak, sama adilnya dengan dadu."
		Board.Kind.FEE: return "Bayar pajak %s." % game.currency(game.board.tiles[i].fee)
		Board.Kind.SERVER: return "Kalau cuma lewat, tidak terjadi apa-apa. Untuk keluar, bayar %s, pakai Kartu Bebas %s, atau lempar dadu kembar." % [game.currency(Board.SERVER_FEE), game.board.tiles[i].name]
		Board.Kind.REST: return "Beristirahat di balai tanpa biaya." if game.board.royal else "Istirahat sambil ngopi. Tidak ada biaya."
	return "Langsung pindah ke %s tanpa menerima uang dari Mulai." % game.board.tiles[Board.SERVER_POS].name


func _mission_text(id: String) -> String:
	match id:
		"cities": return "Miliki 5 kerajaan tanpa gadai." if game.board.royal else "Miliki 5 kota tanpa gadai."
		"buildings": return "Miliki 3 bangunan setingkat %s atau lebih tinggi." % game.board.levels[3]
		"cash": return "Kumpulkan %s tunai setelah dikurangi sisa pinjaman." % game.currency(2000)
		"safe": return "Lewati 3 putaran berturut-turut tanpa membayar sewa."
		"transport": return "Kuasai ketiga petak transportasi tanpa gadai."
	return ""


func _open_mission(reveal := false) -> void:
	var p: int = online.me if online else _human_actor()
	if p < 0 or not game.players[p].has("quest"):
		return
	var pl := game.players[p]
	var s := Sheet.new("Misi %s" % pl.name, "scroll-text")
	if not online and not reveal and game.alive().filter(func(i: int) -> bool: return not game.players[i].bot).size() > 1:
		s.body.add_child(Ui.label("Serahkan perangkat kepada %s. Tutup misi sebelum berganti pemain." % pl.name, 36, Ui.INK, 600, true))
		s.body.add_child(Ui.button("Lihat misi saya", _open_mission.bind(true), "dark", "lock"))
	else:
		var q: Dictionary = pl.quest
		var goal: int = RintisGame.MISSIONS[q.id]
		var progress := game.mission_progress(p)
		s.body.add_child(Ui.label(_mission_text(q.id), 42, Ui.INK, 700, true))
		var bar := ProgressBar.new()
		bar.max_value = goal
		bar.value = progress
		bar.show_percentage = false
		bar.custom_minimum_size.y = 28
		bar.add_theme_stylebox_override("background", Ui.box(Ui.SAND, 14, 0))
		bar.add_theme_stylebox_override("fill", Ui.box(Ui.GREEN, 14, 0))
		s.body.add_child(bar)
		var status := "Tuntas" if q.done else "%d dari %d" % [progress, goal]
		s.body.add_child(Ui.label(status + " • " + ("Sudah menerima " if q.done else "Hadiah ") + game.currency(RintisGame.REWARD), 34, Ui.INK, 600, true))
		s.body.add_child(Ui.button("Tutup misi", s.close, "dark", "check"))
	_open(s)


func _open_bank() -> void:
	var p := _human_player()
	var pl := game.players[p]
	var s := Sheet.new("Bank • %s" % pl.name, "banknote")
	var allowed := _human_actor() == p and game.can_manage(p)
	var run := func(action: String) -> void:
		s.close()
		if p == _human_actor() and game.can_manage(p):
			act({"do": action})
	s.body.add_child(Ui.label("Tunai %s • Sisa pinjaman %s" % [game.currency(pl.cash), game.currency(pl.loan)], 37, Ui.INK, 700, true))
	s.body.add_child(Ui.label("Pinjaman sekali per permainan. Bunga tetap 10%%. Bayar %s setiap melewati Mulai hingga lunas. Sisa pinjaman mengurangi kekayaan." % game.currency(RintisGame.INSTALLMENT), 32, Ui.INK_SOFT, 500, true))
	if not pl.borrowed:
		var text := "Pinjam %s • Kembalikan %s" % [game.currency(RintisGame.LOAN), game.currency(RintisGame.LOAN_DUE)]
		var b := Ui.button(text, run.bind("borrow"), "dark", "banknote", 34)
		b.disabled = not allowed
		s.body.add_child(b)
	elif pl.loan > 0:
		var b := Ui.button("Lunasi " + game.currency(pl.loan), run.bind("repay"), "dark", "check")
		b.disabled = not allowed or game.phase == RintisGame.Phase.DEBT or pl.cash < pl.loan
		s.body.add_child(b)
	else:
		s.body.add_child(Ui.label("Pinjaman sudah lunas.", 34, Ui.GREEN, 700))
	var aid := "Bantuan darurat sudah dipakai." if pl.aid else "Saat tagihan melebihi uang tunai, kamu bisa meminta bantuan %s satu kali." % game.currency(RintisGame.AID)
	s.body.add_child(Ui.label(aid, 32, Ui.INK_SOFT, 500, true))
	s.body.add_child(Ui.button("Kelola dan lelang aset", open_assets, "plain", "gavel", 34))
	_open(s)


func _open_hand() -> void:
	var p := _human_player()
	var pl := game.players[p]
	var s := Sheet.new("Kartu %s (%d/%d)" % [pl.name, pl.hand.size(), Board.HAND_LIMIT], "gift")
	s.body.add_child(Ui.label("Kartu berasal dari Kejutan dan Gotong Royong. Saat penuh, kartu simpanan baru ditukar dengan %s." % game.currency(50), 32, Ui.INK_SOFT, 500, true))
	if pl.hand.is_empty():
		s.body.add_child(Ui.label("Belum ada kartu tersimpan.", 36, Ui.INK, 700))
	for card: String in pl.hand:
		var manual := card in ["free", "half", "travel", "pass"]
		var can_play := _human_actor() == p and game.phase == RintisGame.Phase.ROLL
		var detail := "Otomatis saat terkena biaya."
		match card:
			"shield": detail = "Otomatis mencegah kerusakan dari satu bencana."
			"insurance": detail = "Otomatis mencegah kerusakan dari dua bencana."
			"pass": detail = "Pakai saat ditahan, sebelum melempar dadu."
			"travel": detail = "Pilih tujuan sebagai pengganti lemparan dadu."
			"free", "half": detail = "Pilih lokasi yang boleh dibangun sebelum melempar dadu."
		var b := Ui.button(game.card_name(card), _pick_card.bind(p, card), "dark" if manual else "plain", "arrow-right" if manual else "shield-check", 36)
		b.disabled = not manual or not can_play or (pl.server >= 0) != (card == "pass")
		s.body.add_child(b)
		s.body.add_child(Ui.label(detail, 31, Ui.INK_SOFT, 500, true))
	_open(s)


func _pick_card(p: int, card: String) -> void:
	if _human_actor() != p or game.phase != RintisGame.Phase.ROLL:
		return
	if card == "pass":
		close_sheet()
		act({"do": "use_pass"})
		return
	var s := Sheet.new(game.card_name(card), "map" if card == "travel" else "house")
	var count := 0
	for i in Board.SIZE:
		if not game.can_use_card(card, i):
			continue
		var title: String = game.board.tiles[i].name
		if card == "travel":
			var owner: int = game.tiles[i].owner
			if owner < 0:
				title += " • Beli " + game.currency(game.board.price(i))
			elif owner != p:
				title += " • Sewa " + game.currency(game.toll(p, i))
		else:
			title += " • " + game.currency(game.build_cost(p, i, card))
		s.body.add_child(Ui.button(title, func() -> void:
			s.close()
			if _human_actor() == p and game.can_use_card(card, i):
				act({"do": "use_card", "card": card, "tile": i}), "dark", "", 34))
		count += 1
	if count == 0:
		s.body.add_child(Ui.label("Belum ada lokasi yang bisa dibangun. Kartumu tetap tersimpan.", 34, Ui.INK, 600, true))
	s.body.add_child(Ui.button("Kembali ke kartu", _open_hand, "plain"))
	_open(s)


func open_assets(target := -1) -> void:
	var p := target if target >= 0 else _human_player()
	var pl := game.players[p]
	var s := Sheet.new("Aset %s" % pl.name, Ui.char_icon(pl.char, game.board.royal), Ui.PLAYER_COLORS[pl.token])
	s.body.add_child(Ui.label("Kekayaan %s. Uang tunai %s. Sisa pinjaman %s. Kartu tersimpan: %d/%d." % [game.currency(game.net_worth(p)), game.currency(pl.cash), game.currency(pl.loan), pl.hand.size(), Board.HAND_LIMIT], 34, Ui.INK_SOFT, 600, true))
	if pl.has("talent"):
		var id := int(pl.talent)
		s.body.add_child(Ui.label("%s · Terpakai %d/%d" % [RintisGame.talent_name(id), pl.uses, 1 + id % 2], 34, Ui.INK, 700))
	if game.quick():
		s.body.add_child(Ui.character_row(pl.char, Ui.PLAYER_COLORS[pl.token], true, game.board.royal))
	var any := false
	for i in Board.SIZE:
		if game.tiles[i].owner == p:
			any = true
			s.body.add_child(_asset_row(p, i, s))
	if not any:
		s.body.add_child(Ui.label("Belum punya aset. Beli saat berhenti di petak kosong.", 36, Ui.INK, 500, true))
	_open(s)


func _asset_row(p: int, i: int, s: Sheet) -> Control:
	var t := game.tiles[i]
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size.y = 128
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, Ui.box(Ui.SAND if st != "pressed" else Ui.SAND.darkened(0.1), 28))
	b.pressed.connect(open_tile.bind(i))
	var h := Ui.row(20)
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	h.offset_left = 20
	h.offset_right = -20
	b.add_child(h)
	h.add_child(Ui.badge(game.board.tile_icon(i), 80, game.board.tile_color(i), Color.WHITE))
	var c := Ui.col(-4)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.add_child(Ui.label(game.board.tiles[i].name, 38, Ui.INK, 800))
	var state: String = "Digadai" if t.pawned else ("Transportasi" if game.board.tiles[i].kind == Board.Kind.NET else game.board.levels[t.level])
	c.add_child(Ui.label("%s, sewa %s" % [state, game.currency(game.rent(i))], 30, Ui.INK_SOFT, 600))
	h.add_child(c)
	if p == _human_actor() and game.can_manage(p) and game.can_build(p, i):
		var build_btn := Ui.button(game.currency(game.build_cost(p, i)), func() -> void:
			s.close()
			act({"do": "build", "tile": i}), "primary", "arrow-up", 30)
		build_btn.custom_minimum_size = Vector2(244 if game.board.royal else 196, 92)
		build_btn.add_theme_constant_override("icon_max_width", 38)
		build_btn.add_theme_constant_override("h_separation", 10)
		for state_name in ["normal", "hover", "pressed", "disabled"]:
			var style := build_btn.get_theme_stylebox(state_name) as StyleBoxFlat
			style.set_corner_radius_all(38)
			style.content_margin_top = 8
			style.content_margin_bottom = 16 if state_name != "pressed" else 8
			style.border_width_bottom = 8 if state_name != "pressed" else 0
		build_btn.size_flags_horizontal = SIZE_SHRINK_END
		build_btn.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(build_btn)
	elif game.can_build(p, i):
		h.add_child(Ui.badge("arrow-up", 72, Ui.GREEN, Color.WHITE))
	h.add_child(Ui.icon_rect("arrow-right", 44, Ui.INK_SOFT))
	return b


func open_dice_log() -> void:
	var s := Sheet.new("Catatan dadu", "shield-check", Ui.GREEN, Color.WHITE)
	_fill_dice_log(s.body)
	_open(s)


func _fill_dice_log(v: VBoxContainer) -> void:
	var count: Array[int] = [0, 0, 0, 0, 0, 0]
	var total := 0
	for r in game.rolls:
		count[r.d1 - 1] += 1
		total += 1
		if r.d2 > 0:
			count[r.d2 - 1] += 1
			total += 1
	total = maxi(total, 1)
	v.add_child(Ui.label("%d lemparan. Rata-rata jangka panjang tiap angka adalah 17%%." % game.rolls.size(), 34, Ui.INK_SOFT, 600, true))
	var peak: int = maxi(count.max(), 1)
	var bars := Ui.row(18)
	for k in 6:
		var c := Ui.col(6)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.alignment = BoxContainer.ALIGNMENT_END
		c.custom_minimum_size.y = 290
		c.add_child(Ui.centered(Ui.label("%d%%" % roundi(100.0 * count[k] / total), 30, Ui.INK, 700)))
		var bar := Panel.new()
		bar.custom_minimum_size.y = 6 + 180.0 * count[k] / peak
		bar.add_theme_stylebox_override("panel", Ui.box(Ui.BLUE, 10))
		c.add_child(bar)
		c.add_child(Ui.centered(Ui.label(str(k + 1), 34, Ui.INK, 800)))
		bars.add_child(c)
	v.add_child(bars)
	for p in game.players.size():
		var last: Array[String] = []
		var sum := 0
		var n := 0
		for r in game.rolls:
			if r.p == p:
				last.append("%d (pecah)" % r.d1 if r.d2 == 0 else "%d+%d" % [r.d1, r.d2])
				sum += r.d1 + r.d2
				n += 1
		var h := Ui.row(18)
		h.add_child(Ui.badge(Ui.char_icon(game.players[p].char, game.board.royal), 72, Ui.PLAYER_COLORS[game.players[p].token]))
		var c := Ui.col(-4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_child(Ui.label("%s, rata-rata %s" % [game.players[p].name, "%.1f" % (float(sum) / n) if n else "belum ada"], 32, Ui.INK, 800))
		c.add_child(Ui.label("Terakhir: " + (", ".join(last.slice(-6)) if n else "-"), 29, Ui.INK_SOFT, 600))
		h.add_child(c)
		v.add_child(h)
	var over := game.phase == RintisGame.Phase.OVER
	v.add_child(Ui.label("Kode kunci dibuat sebelum lemparan pertama:", 30, Ui.INK, 700, true))
	var code := Ui.label(game.rng.commitment(), 26, Ui.INK_SOFT, 500)
	code.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	v.add_child(code)
	if over:
		v.add_child(Ui.label("Kunci aslinya: %s\nUntuk memeriksa: hitung SHA-256 dari kunci ini, hasilnya harus sama dengan kode di atas." % game.rng.seed_hex, 28, Ui.INK, 600, true))
	else:
		v.add_child(Ui.label("Kunci aslinya dibuka setelah permainan selesai, jadi siapa pun bisa menghitung ulang semua dadu.", 28, Ui.INK_SOFT, 500, true))


func open_menu() -> void:
	var s := Sheet.new("Menu", "menu", Ui.MANGO, Ui.INK)
	s.body.add_child(Ui.label(Board.MAP_NAMES[game.map_id], 34, Ui.INK_SOFT, 600))
	var toggle := func(key: String) -> void:
		main.settings[key] = not main.settings[key]
		main.save_settings()
		open_menu()
	s.body.add_child(Ui.button("Suara: %s" % ("nyala" if main.settings.sound else "mati"), toggle.bind("sound"), "plain", "volume-2" if main.settings.sound else "volume-x"))
	s.body.add_child(Ui.button("Kamera: %s" % ("diam" if main.settings.still else "ikuti bidak"), func() -> void:
		toggle.call("still")
		_map_btn.visible = not main.settings.still
		_rot_btn.visible = not main.settings.still
		board.cut(func() -> void:
			board.overview = false
			board.still = main.settings.still), "plain", "map"))
	s.body.add_child(Ui.button("Gerakan: %s" % main.settings.pace, func() -> void:
		_cycle_pace()
		open_menu(), "plain", "play"))
	s.body.add_child(Ui.button("Grafis: " + board.graphics, func() -> void:
		var names := World.PRESETS.keys()
		board.set_graphics(names[(names.find(board.graphics) + 1) % names.size()])
		main.settings.graphics = board.graphics
		main.save_settings()
		open_menu(), "plain"))
	if online:
		s.body.add_child(Ui.label("Ruangan %s. Kalau kamu keluar, bot menggantikanmu dan kamu bisa kembali lewat menu utama." % online.code, 32, Ui.INK_SOFT, 600, true))
	s.body.add_child(Ui.button("Keluar dari ruangan" if online else "Simpan dan keluar", func() -> void: exit_pressed.emit(), "dark", "arrow-right"))
	_open(s)


func _show_results() -> void:
	main.sfx("win")
	board.overview = false
	await board.follow(game.winner)
	board.crown_winner(game.winner)
	_fx.confetti(1.6 * _speed())
	_fx.fireworks(1.6 * _speed())
	await _wait(1.6)
	_say("%s menang!" % game.players[game.winner].name)
	var s := Sheet.new("%s menang!" % game.players[game.winner].name, "trophy", Ui.MANGO, Ui.INK, false)
	s.body.add_child(Ui.label(Board.MAP_NAMES[game.map_id] + " • " + game.end_reason + ".", 34, Ui.INK_SOFT, 600, true))
	var place := 0
	for p in game.ranking():
		place += 1
		var pl := game.players[p]
		var row := Ui.panel(Ui.MANGO if p == game.winner else Ui.SAND, 28, 20)
		var h := Ui.row(22)
		var num := Ui.label(str(place), 48, Ui.INK, 800)
		num.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(num)
		if p == game.winner:
			h.add_child(_fx.trophy())
		else:
			h.add_child(Ui.badge(Ui.char_icon(pl.char, game.board.royal), 80, Ui.PLAYER_COLORS[pl.token].lightened(0.35)))
		var c := Ui.col(-4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_child(Ui.label(pl.name, 38, Ui.INK, 800))
		var owned := 0
		for t in game.tiles:
			owned += int(t.owner == p)
		c.add_child(Ui.label("Bangkrut" if pl.out else "%d petak, tunai %s" % [owned, game.currency(pl.cash)], 29, Ui.INK, 500))
		h.add_child(c)
		var w := Ui.label(game.currency(game.net_worth(p)), 40, Ui.INK, 800)
		w.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(w)
		row.add_child(h)
		s.body.add_child(row)
		if pl.has("quest"):
			var result := "Tuntas" if pl.quest.done else "Belum tuntas"
			s.body.add_child(Ui.label("%s • %s" % [result, _mission_text(pl.quest.id)], 30, Ui.INK_SOFT, 600, true))
		if pl.loan > 0 and not pl.out:
			s.body.add_child(Ui.label("Sisa pinjaman " + game.currency(pl.loan), 30, Ui.INK_SOFT, 600))
	if online:
		var gained := Ui.centered(Ui.label("", 36, Ui.INK, 700, true))
		var show_points := func() -> void:
			gained.visible = online.points >= 0
			gained.text = "+%d poin peringkat · XP dan misi diperbarui di Profil" % online.points if online.points > 0 else "Tersimpan di riwayatmu, tanpa poin peringkat"
		online.points_arrived.connect(show_points)
		show_points.call()
		s.body.add_child(gained)
		s.body.add_child(_chat.wide_button())
	var h := Ui.row(16)
	h.add_child(Ui.button("Ke menu", func() -> void: exit_pressed.emit(), "plain"))
	h.add_child(Ui.button("Main lagi", func() -> void: replay_pressed.emit(), "primary", "play"))
	s.body.add_child(h)
	s.body.add_child(Ui.label("Bukti dadu", 40, Ui.INK, 800))
	_fill_dice_log(s.body)
	_open(s)
