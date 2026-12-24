class_name GameScreen
extends Control
## Menghubungkan mesin aturan dengan papan, dadu, dan panel aksi.

signal acted(action: Dictionary)
signal exit_pressed
signal replay_pressed

const SAVE_PATH := "user://save.json"

var game: RintisGame
var main: Node  ## menyediakan sfx(nama) dan settings
var board: BoardView
var dice: DiceView
var log_label: Label
var round_label: Label
var action_box: VBoxContainer
var chips: Array[PanelContainer] = []
var cash_labels: Array[Label] = []
var shown_cash: Array[int] = []
var _players_row: HBoxContainer
var _sheet: Sheet
var _sheet_layer: Control
var _awaiting := false
var _offer_amount := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(Ui.kawung())
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var safe := Ui.safe_margins(self)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 14)
	m.add_theme_constant_override("margin_top", 20 + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 18 + int(safe.bottom))
	add_child(m)
	var v := Ui.col(14)
	m.add_child(v)
	_players_row = Ui.row(12)
	v.add_child(_players_row)
	board = BoardView.new()
	board.size_flags_vertical = SIZE_EXPAND_FILL
	board.tile_tapped.connect(open_tile)
	v.add_child(board)
	_build_center()
	var bar := Ui.row(12)
	bar.add_child(_tab("Aset", "building-2", open_assets))
	bar.add_child(_tab("Dadu", "history", open_dice_log))
	bar.add_child(_tab("Aturan", "circle-help", func() -> void: _open(MenuScreen.rules_sheet())))
	bar.add_child(_tab("Menu", "menu", open_menu))
	v.add_child(bar)
	_sheet_layer = Control.new()
	_sheet_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sheet_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sheet_layer)
	_build_chips()
	board.setup(game)
	board.resized.connect(_layout_center)
	_layout_center.call_deferred()
	_run()


func _tab(text: String, icon_name: String, action: Callable) -> Button:
	var b := Ui.button(text, action, "dark", icon_name, 30)
	b.custom_minimum_size.y = 104
	b.add_theme_constant_override("icon_max_width", 40)
	b.add_theme_constant_override("h_separation", 10)
	return b


# --- Susunan ---------------------------------------------------------------

var _center: Control


func _build_center() -> void:
	_center = Control.new()
	_center.clip_contents = true
	_center.mouse_filter = MOUSE_FILTER_IGNORE
	board.add_child(_center)
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", Ui.box(Color("0a3239"), 26))
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	_center.add_child(back)
	var v := Ui.col(0)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_center.add_child(v)
	var scene := Control.new()
	scene.size_flags_vertical = SIZE_EXPAND_FILL
	scene.clip_contents = true
	scene.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(scene)
	var sky := Panel.new()
	sky.add_theme_stylebox_override("panel", Ui.box(Ui.TEAL_MID, 26))
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	scene.add_child(sky)
	var art := TextureRect.new()
	art.texture = preload("res://assets/art/skyline.svg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	art.offset_top = -520
	art.mouse_filter = MOUSE_FILTER_IGNORE
	scene.add_child(art)
	var top := Ui.col(0)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_top = 26
	scene.add_child(top)
	top.add_child(Ui.centered(Ui.label("Petak Rintis", 72, Ui.CREAM, 800)))
	round_label = Ui.centered(Ui.label("", 30, Ui.MANGO, 700))
	top.add_child(round_label)
	dice = DiceView.new()
	dice.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	dice.offset_left = -160
	dice.offset_right = 160
	dice.offset_top = 165
	dice.offset_bottom = 335
	scene.add_child(dice)
	var lm := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		lm.add_theme_constant_override("margin_" + side, 18)
	v.add_child(lm)
	log_label = Ui.centered(Ui.label("", 31, Ui.CREAM, 600, true))
	log_label.custom_minimum_size.y = 84
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lm.add_child(log_label)
	var panel := Ui.panel(Ui.CREAM, 26, 24)
	v.add_child(panel)
	action_box = Ui.col(18)
	panel.add_child(action_box)


func _layout_center() -> void:
	var r := board.center_rect()
	_center.position = r.position
	_center.size = r.size


func _build_chips() -> void:
	for p in game.players.size():
		var pl := game.players[p]
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = SIZE_EXPAND_FILL
		chip.custom_minimum_size.y = 128
		var h := Ui.row(12)
		h.add_child(Ui.badge(Ui.PLAYER_ICONS[pl.token], 68, Ui.PLAYER_COLORS[pl.token]))
		var c := Ui.col(-4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.size_flags_vertical = SIZE_SHRINK_CENTER
		var n := Ui.label(pl.name, 27, Ui.CREAM, 600)
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.add_child(n)
		var cash := Ui.label("", 34, Ui.CREAM, 800)
		c.add_child(cash)
		h.add_child(c)
		chip.add_child(h)
		_players_row.add_child(chip)
		chips.append(chip)
		cash_labels.append(cash)
		shown_cash.append(pl.cash)
	_refresh_chips()


func _refresh_chips() -> void:
	for p in chips.size():
		var active := p == game.actor() and game.phase != RintisGame.Phase.OVER
		var out: bool = game.players[p].out
		chips[p].add_theme_stylebox_override("panel", Ui.box(Ui.TEAL_MID if active else Ui.TEAL_DARK, 24, 14, 5,
			Ui.MANGO if active else Color.TRANSPARENT))
		chips[p].modulate.a = 0.4 if out else 1.0
		cash_labels[p].text = "Bangkrut" if out else RintisGame.money(shown_cash[p])
	round_label.text = "Putaran %d" % game.round_no + (" dari %d" % game.round_limit if game.round_limit else "")


# --- Alur utama ------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	while true:
		_clear_actions()
		await _play_events()
		if game.phase == RintisGame.Phase.OVER:
			DirAccess.remove_absolute(SAVE_PATH)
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


func _wait(t: float) -> void:
	await get_tree().create_timer(t * _speed()).timeout


func _speed() -> float:
	return 0.45 if main.settings.fast else 1.0


func act(a: Dictionary) -> void:
	if _awaiting:
		acted.emit(a)


func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(JSON.from_native(game.to_dict())))


static func load_save() -> RintisGame:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if raw == null:
		return null
	var d: Variant = JSON.to_native(raw)
	return RintisGame.from_dict(d) if d is Dictionary else null


func _play_events() -> void:
	for e in game.take_events():
		match e.t:
			"turn":
				_refresh_chips()
				board.highlight = -1
				board.queue_redraw()
				if not game.players[e.p].bot:
					main.sfx("turn")
				_say("Giliran %s" % game.players[e.p].name)
				await _wait(0.3)
			"roll":
				main.sfx("dice")
				await dice.play(e.d1, e.d2, 0.7 * _speed())
				_say("%s dapat %d" % [game.players[e.p].name, e.d1 + e.d2] + (", kembar!" if e.d1 == e.d2 else ""))
				await _wait(0.35)
			"move":
				await board.walk(e.p, e.from, e.steps, 0.15 * _speed(), func() -> void: main.sfx("step"))
				board.highlight = board.token_tile[e.p]
			"server":
				main.sfx("bad")
				await board.jump(e.p, Board.SERVER_POS, 0.5 * _speed())
				board.highlight = Board.SERVER_POS
			"cash":
				await _animate_cash(e)
			"card":
				await _show_card(e)
			"own":
				board.sync_tile(e.tile)
			"build":
				main.sfx("build")
				board.sync_tile(e.tile)
				board.highlight = e.tile
				await _wait(0.3)
			"auction":
				_say("Lelang %s dimulai" % Board.TILES[e.tile].name)
				await _wait(0.4)
			"bid":
				var who: String = game.players[e.p].name
				_say("%s menawar %s" % [who, RintisGame.money(e.amount)] if e.amount else "%s mundur dari lelang" % who)
				_refresh_chips()
				await _wait(0.3)
			"offer":
				_say("%s menawar %s untuk %s" % [game.players[e.p].name, RintisGame.money(e.amount), Board.TILES[e.tile].name])
				_refresh_chips()
				await _wait(0.6)
			"debt":
				main.sfx("bad")
				_say("%s kekurangan uang" % game.players[e.p].name)
			"bankrupt":
				main.sfx("bad")
				_refresh_chips()
				board.queue_redraw()
				await _wait(0.8)
			"log":
				_say(e.text)
				await _wait(0.5)
	_refresh_chips()


func _say(text: String) -> void:
	log_label.text = text


func _animate_cash(e: Dictionary) -> void:
	main.sfx("cash")
	for side in [[e.from, -1], [e.to, 1]]:
		var p: int = side[0]
		if p < 0:
			continue
		shown_cash[p] += side[1] * e.amount
		var f := Ui.label(("+" if side[1] > 0 else "-") + str(e.amount), 44, Color("9be04f") if side[1] > 0 else Color("ff8a70"), 800)
		f.add_theme_constant_override("outline_size", 14)
		f.add_theme_color_override("font_outline_color", Ui.TEAL_DARK)
		_sheet_layer.add_child(f)
		f.global_position = chips[p].global_position + Vector2(chips[p].size.x * 0.4, chips[p].size.y)
		var tw := f.create_tween()
		tw.tween_property(f, "position:y", f.position.y + 46, 0.7)
		tw.parallel().tween_property(f, "modulate:a", 0.0, 0.7).set_delay(0.35)
		tw.tween_callback(f.queue_free)
	_refresh_chips()
	await _wait(0.35)


func _show_card(e: Dictionary) -> void:
	main.sfx("card")
	_clear_actions()
	var inov: bool = e.deck == "inovasi"
	action_box.add_child(_heading("lightbulb" if inov else "handshake", "Kartu Inovasi" if inov else "Kartu Gotong Royong",
		"Untuk %s" % game.players[e.p].name, Ui.MANGO if inov else Color("35a7a0"), Ui.INK))
	action_box.add_child(Ui.label(e.text, 38, Ui.INK, 700, true))
	await _wait(2.0 if game.players[e.p].bot else 2.6)
	_clear_actions()


# --- Panel aksi ------------------------------------------------------------

func _clear_actions() -> void:
	for c in action_box.get_children():
		action_box.remove_child(c)
		c.queue_free()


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
	return _heading(Ui.PLAYER_ICONS[pl.token], title, sub, Ui.PLAYER_COLORS[pl.token], Ui.INK)


func _tile_heading(i: int, sub: String) -> Control:
	return _heading(Board.tile_icon(i), Board.TILES[i].name, sub, Board.tile_color(i))


func _thinking(p: int) -> void:
	action_box.add_child(_player_heading(p, game.players[p].name, "Sedang memilih langkah"))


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
	match game.phase:
		RintisGame.Phase.ROLL:
			if pl.server >= 0:
				action_box.add_child(_player_heading(p, pl.name, "Di Ruang Server, percobaan %d dari 3" % (pl.server + 1)))
				_buttons([_btn("Bayar 50 jt", {"do": "pay_server"}, "plain", "", pl.cash >= Board.SERVER_FEE),
					_btn("Kartu (%d)" % pl.passes, {"do": "use_pass"}, "plain", "", pl.passes > 0)])
				action_box.add_child(_btn("Coba dadu kembar", {"do": "roll"}, "primary", "dices"))
			else:
				action_box.add_child(_player_heading(p, pl.name, _build_hint(p, "Jalan lagi!" if game.doubles > 0 else "Giliranmu")))
				var b := _btn("Lempar dadu", {"do": "roll"}, "primary", "dices")
				b.custom_minimum_size.y = 140
				b.add_theme_font_size_override("font_size", 46)
				action_box.add_child(b)
		RintisGame.Phase.BUY:
			var i: int = pl.pos
			action_box.add_child(_tile_heading(i, _tile_sub(i)))
			action_box.add_child(_rent_table(i))
			_buttons([_btn("Lelang", {"do": "decline"}, "plain", "gavel"),
				_btn("Beli %d jt" % Board.price(i), {"do": "buy"}, "primary", "", pl.cash >= Board.price(i))])
			if pl.cash < Board.price(i) and game.raisable(p) >= Board.price(i):
				action_box.add_child(Ui.label("Uang kurang. Gadai atau jual bangunan lewat Aset.", 28, Ui.INK_SOFT, 600, true))
		RintisGame.Phase.AUCTION:
			var au := game.auction
			var lead: String = "Belum ada tawaran" if au.leader < 0 else "%s memimpin, %s" % [game.players[au.leader].name, RintisGame.money(au.bid)]
			action_box.add_child(_tile_heading(au.tile, "Harga %d jt. %s" % [Board.price(au.tile), lead]))
			action_box.add_child(Ui.label("%s, berani tawar berapa?" % pl.name, 32, Ui.INK, 700))
			var bids: Array = []
			for add: int in [10, 50, 100]:
				bids.append(_btn("%d jt" % (au.bid + add), {"do": "bid", "amount": au.bid + add}, "primary", "", pl.cash >= au.bid + add))
			_buttons(bids)
			action_box.add_child(_btn("Mundur", {"do": "pass_bid"}, "plain"))
		RintisGame.Phase.DEBT:
			var due: int = game.payments[0].amount
			action_box.add_child(_player_heading(p, "Harus bayar %s" % RintisGame.money(due),
				"%s, uangmu %s" % [pl.name, RintisGame.money(pl.cash)]))
			_buttons([Ui.button("Jual aset", open_assets, "plain", "building-2", 36),
				_btn("Bayar", {"do": "settle"}, "primary", "", pl.cash >= due)])
		RintisGame.Phase.MANAGE:
			action_box.add_child(_player_heading(p, pl.name, _build_hint(p, "Ada lagi sebelum selesai?")))
			_buttons([Ui.button("Aset", open_assets, "plain", "building-2", 36), _btn("Selesai", {"do": "end_turn"}, "primary", "check")])
		RintisGame.Phase.TRADE:
			var tr := game.trade
			action_box.add_child(_tile_heading(tr.tile, "%s menawar kotamu" % game.players[tr.from].name))
			action_box.add_child(Ui.label("%s, jual seharga %s? Harga aslinya %d jt." % [pl.name, RintisGame.money(tr.amount), Board.price(tr.tile)], 34, Ui.INK, 700, true))
			_buttons([_btn("Tolak", {"do": "reject"}, "plain"), _btn("Jual", {"do": "accept"})])


func _build_hint(p: int, fallback: String) -> String:
	var n := 0
	for i in Board.SIZE:
		n += int(game.can_build(p, i))
	return "%d kota siap dibangun" % n if n else fallback


func _tile_sub(i: int) -> String:
	var def := Board.TILES[i]
	return Board.CLUSTERS[def.cluster].name if def.kind == Board.Kind.CITY else "Jaringan"


func _rent_table(i: int, current := -1) -> Control:
	var h := Ui.row(8)
	var heads: Array = []
	var vals: Array = []
	if Board.TILES[i].kind == Board.Kind.NET:
		heads = ["1 jaringan", "2 jaringan", "3 jaringan"]
		vals = Board.NET_RENT.slice(1)
	else:
		heads = Board.LEVEL_NAMES
		for l in 5:
			vals.append(Board.city_rent(i, l))
	for k in heads.size():
		var on := k == current
		var p := Ui.panel(Ui.MANGO if on else Ui.SAND, 18, 8)
		p.size_flags_horizontal = SIZE_EXPAND_FILL
		var c := Ui.col(-4)
		c.add_child(Ui.centered(Ui.label(heads[k], 24, Ui.INK if on else Ui.INK_SOFT, 600)))
		c.add_child(Ui.centered(Ui.label(str(vals[k]), 36, Ui.INK, 800)))
		p.add_child(c)
		h.add_child(p)
	var v := Ui.col(6)
	v.add_child(Ui.label("Sewa (juta rupiah)", 26, Ui.INK_SOFT, 600))
	v.add_child(h)
	return v


# --- Lembar ----------------------------------------------------------------

func _open(s: Sheet) -> void:
	if _sheet != null:
		_sheet.queue_free()
	_sheet = s
	s.tree_exited.connect(func() -> void:
		if _sheet == s:
			_sheet = null)
	_sheet_layer.add_child(s)


func close_sheet() -> bool:
	if _sheet == null or game.phase == RintisGame.Phase.OVER:
		return false
	_sheet.close()
	return true


func _human_actor() -> int:
	var p := game.actor()
	return p if _awaiting and not game.players[p].bot else -1


func open_tile(i: int) -> void:
	var def := Board.TILES[i]
	var bg := Board.tile_color(i)
	var s := Sheet.new(def.name, Board.tile_icon(i), bg, Color.WHITE)
	if not Board.is_ownable(i):
		s.body.add_child(Ui.label(_special_text(i), 38, Ui.INK, 500, true))
		_open(s)
		return
	var t := game.tiles[i]
	var is_city: bool = def.kind == Board.Kind.CITY
	var owner_text := "Belum dimiliki" if t.owner < 0 else "Milik %s" % game.players[t.owner].name
	s.body.add_child(Ui.label("%s, harga %d jt. %s%s." % [_tile_sub(i), def.price, owner_text, ", sedang digadai" if t.pawned else ""], 36, Ui.INK_SOFT, 600, true))
	s.body.add_child(_rent_table(i, t.level if is_city and t.owner >= 0 else -1))
	if is_city:
		s.body.add_child(Ui.label("Biaya bangun %d jt per tingkat. Kluster lengkap membuat sewa lahan dua kali lipat." % Board.build_cost(i), 32, Ui.INK_SOFT, 500, true))
	if t.owner >= 0:
		s.body.add_child(Ui.label("Sewa sekarang %d jt" % game.rent(i), 40, Ui.INK, 800))
	var p := _human_actor()
	var run := func(a: Dictionary) -> void:
		s.close()
		act(a)
	if p >= 0 and t.owner == p and game.can_manage(p):
		if t.pawned:
			var b := Ui.button("Tebus %d jt" % Board.redeem_cost(i), run.bind({"do": "redeem", "tile": i}), "primary", "lock")
			b.disabled = game.players[p].cash < Board.redeem_cost(i) or game.phase == RintisGame.Phase.DEBT
			s.body.add_child(b)
		else:
			if is_city:
				var why := game.build_block_reason(p, i)
				var text := why if why != "" else "Bangun %s, %d jt" % [Board.LEVEL_NAMES[t.level + 1], Board.build_cost(i)]
				var b := Ui.button(text, run.bind({"do": "build", "tile": i}), "primary", "house")
				b.disabled = why != ""
				s.body.add_child(b)
			if t.level > 0:
				s.body.add_child(Ui.button("Jual satu tingkat, dapat %d jt" % (Board.build_cost(i) / 2), run.bind({"do": "sell_level", "tile": i}), "plain", "minus"))
			else:
				s.body.add_child(Ui.button("Gadaikan, dapat %d jt" % Board.pawn_value(i), run.bind({"do": "pawn", "tile": i}), "plain", "banknote"))
	elif p >= 0 and t.owner >= 0 and t.owner != p:
		if game.can_offer(p, i):
			_add_offer(s, i, p, run)
		elif t.level > 0:
			s.body.add_child(Ui.label("Kota yang sudah dibangun tidak bisa ditawar.", 32, Ui.INK_SOFT, 600, true))
	_open(s)


func _add_offer(s: Sheet, i: int, p: int, run: Callable) -> void:
	var cash: int = game.players[p].cash
	_offer_amount = mini(int(Board.price(i) * 1.5), cash)
	var value := Ui.centered(Ui.label("", 52, Ui.INK, 800))
	value.size_flags_horizontal = SIZE_EXPAND_FILL
	value.size_flags_vertical = SIZE_SHRINK_CENTER
	var change := func(d: int) -> void:
		_offer_amount = clampi(_offer_amount + d, 10, cash)
		value.text = RintisGame.money(_offer_amount)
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
	match Board.TILES[i].kind:
		Board.Kind.START: return "Setiap kali melewati petak ini, terima 200 jt."
		Board.Kind.CARD: return "Ambil satu kartu dan jalankan isinya. Tumpukan kartu dikocok dengan sumber acak yang sama seperti dadu."
		Board.Kind.FEE: return "Bayar biaya cloud 100 jt."
		Board.Kind.SERVER: return "Kalau cuma lewat, tidak terjadi apa-apa. Kalau terkirim ke sini, keluar dengan 50 jt, Kartu Cadangan, atau dadu kembar."
		Board.Kind.REST: return "Istirahat sambil ngopi. Tidak ada biaya."
	return "Akunmu diretas. Langsung pindah ke Ruang Server tanpa melewati Mulai."


func open_assets() -> void:
	var p := _human_actor()
	if p < 0:
		for k in game.players.size():
			if not game.players[k].bot and not game.players[k].out:
				p = k
				break
	if p < 0:
		p = game.current
	var pl := game.players[p]
	var s := Sheet.new("Aset %s" % pl.name, Ui.PLAYER_ICONS[pl.token], Ui.PLAYER_COLORS[pl.token])
	s.body.add_child(Ui.label("Kekayaan %s. Uang tunai %s. Kartu Cadangan: %d." % [RintisGame.money(game.net_worth(p)), RintisGame.money(pl.cash), pl.passes], 34, Ui.INK_SOFT, 600, true))
	var any := false
	for i in Board.SIZE:
		if game.tiles[i].owner == p:
			any = true
			s.body.add_child(_asset_row(p, i))
	if not any:
		s.body.add_child(Ui.label("Belum punya kota. Beli saat berhenti di petak kosong.", 36, Ui.INK, 500, true))
	_open(s)


func _asset_row(p: int, i: int) -> Control:
	var t := game.tiles[i]
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size.y = 128
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, Ui.box(Ui.SAND if st != "pressed" else Ui.SAND.darkened(0.1), 28))
	b.pressed.connect(open_tile.bind(i))
	var h := Ui.row(20)
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 20)
	b.add_child(h)
	h.add_child(Ui.badge(Board.tile_icon(i), 80, Board.tile_color(i), Color.WHITE))
	var c := Ui.col(-4)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.add_child(Ui.label(Board.TILES[i].name, 38, Ui.INK, 800))
	var state: String = "Digadai" if t.pawned else ("Jaringan" if Board.TILES[i].kind == Board.Kind.NET else Board.LEVEL_NAMES[t.level])
	c.add_child(Ui.label("%s, sewa %d jt" % [state, game.rent(i)], 30, Ui.INK_SOFT, 600))
	h.add_child(c)
	if game.can_build(p, i):
		h.add_child(Ui.badge("house", 72, Ui.MANGO))
	h.add_child(Ui.icon_rect("arrow-right", 44, Ui.INK_SOFT))
	return b


func open_dice_log() -> void:
	var s := Sheet.new("Catatan dadu", "shield-check", Ui.GREEN, Color.WHITE)
	_fill_dice_log(s.body)
	_open(s)


func _fill_dice_log(v: VBoxContainer) -> void:
	var count: Array[int] = [0, 0, 0, 0, 0, 0]
	for r in game.rolls:
		count[r.d1 - 1] += 1
		count[r.d2 - 1] += 1
	var total := maxi(game.rolls.size() * 2, 1)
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
		bar.add_theme_stylebox_override("panel", Ui.box(Ui.TEAL_MID, 10))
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
				last.append("%d+%d" % [r.d1, r.d2])
				sum += r.d1 + r.d2
				n += 1
		var h := Ui.row(18)
		h.add_child(Ui.badge(Ui.PLAYER_ICONS[game.players[p].token], 72, Ui.PLAYER_COLORS[game.players[p].token]))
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
		v.add_child(Ui.label("Kunci aslinya: %s\nSHA-256 dari kunci ini harus sama dengan kode di atas." % game.rng.seed_hex, 28, Ui.INK, 600, true))
	else:
		v.add_child(Ui.label("Kunci aslinya dibuka setelah permainan selesai, jadi siapa pun bisa menghitung ulang semua dadu.", 28, Ui.INK_SOFT, 500, true))


func open_menu() -> void:
	var s := Sheet.new("Menu", "menu", Ui.TEAL_MID, Color.WHITE)
	var toggle := func(key: String) -> void:
		main.settings[key] = not main.settings[key]
		main.save_settings()
		open_menu()
	s.body.add_child(Ui.button("Suara: %s" % ("nyala" if main.settings.sound else "mati"), toggle.bind("sound"), "plain", "volume-2" if main.settings.sound else "volume-x"))
	s.body.add_child(Ui.button("Animasi: %s" % ("cepat" if main.settings.fast else "normal"), toggle.bind("fast"), "plain", "play"))
	s.body.add_child(Ui.button("Simpan dan keluar", func() -> void: exit_pressed.emit(), "dark", "arrow-right"))
	_open(s)


func _show_results() -> void:
	main.sfx("win")
	_say("%s menang!" % game.players[game.winner].name)
	var s := Sheet.new("%s menang!" % game.players[game.winner].name, "trophy", Ui.MANGO, Ui.INK, false)
	s.body.add_child(Ui.label(game.end_reason + ".", 34, Ui.INK_SOFT, 600, true))
	var place := 0
	for p in game.ranking():
		place += 1
		var pl := game.players[p]
		var row := Ui.panel(Ui.MANGO if p == game.winner else Ui.SAND, 28, 20)
		var h := Ui.row(22)
		var num := Ui.label(str(place), 48, Ui.INK, 800)
		num.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(num)
		h.add_child(Ui.badge(Ui.PLAYER_ICONS[pl.token], 80, Ui.PLAYER_COLORS[pl.token].lightened(0.35)))
		var c := Ui.col(-4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_child(Ui.label(pl.name, 38, Ui.INK, 800))
		var owned := 0
		for t in game.tiles:
			owned += int(t.owner == p)
		c.add_child(Ui.label("Bangkrut" if pl.out else "%d petak, tunai %s" % [owned, RintisGame.money(pl.cash)], 29, Ui.INK, 500))
		h.add_child(c)
		var w := Ui.label(RintisGame.money(game.net_worth(p)), 40, Ui.INK, 800)
		w.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(w)
		row.add_child(h)
		s.body.add_child(row)
	var h := Ui.row(16)
	h.add_child(Ui.button("Ke menu", func() -> void: exit_pressed.emit(), "plain"))
	h.add_child(Ui.button("Main lagi", func() -> void: replay_pressed.emit(), "primary", "play"))
	s.body.add_child(h)
	s.body.add_child(Ui.label("Bukti dadu", 40, Ui.INK, 800))
	_fill_dice_log(s.body)
	_open(s)
