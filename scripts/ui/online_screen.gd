class_name OnlineScreen
extends Control
## Membuat ruangan, masuk dengan kode, dan menunggu pemain lain.

signal back_pressed
signal game_started
signal preview_requested(mode_id: String, map_id: String, pick: Callable)
signal lobby_map_changed

var map_id := Board.MODERN
var _last_preview := []

enum Page { HOME, CODE, WAIT, LOBBY }

var room: OnlineRoom  ## diisi main; null sebelum menyambung
var open_room: Callable  ## func(code, nama)
var player_name := ""
var typed := ""
var message := ""
var _page := Page.HOME
var _list: VBoxContainer
var _footer := Ui.row(18)
var _m: MarginContainer
var _chat: ChatBox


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
	_list = Ui.fitted(sheet, _footer, 18)
	if room:
		watch(room)
	_rebuild()
	_fit()
	resized.connect(_fit)


func _fit() -> void:
	var side := maxi(36, int((get_viewport_rect().size.x - 1060) / 2))
	_m.add_theme_constant_override("margin_left", side)
	_m.add_theme_constant_override("margin_right", side)


## Mengikuti ruangan yang baru disambungkan.
func watch(r: OnlineRoom) -> void:
	room = r
	_page = Page.LOBBY if r.room.get("state", "") in ["lobby", "over"] else Page.WAIT
	r.room_changed.connect(_on_room_changed)
	r.failed.connect(_on_failed)
	r.game_arrived.connect(_on_game)
	_chat = ChatBox.new(r)
	add_child(_chat)
	# Permainan berikutnya bisa saja sudah dimulai selagi hasil masih dibaca.
	if not r.queue.is_empty():
		_on_game.call_deferred()
	if is_node_ready():
		_rebuild()


func _on_game() -> void:
	if room.room.get("state", "") == "play" or room.queue.back().sync:
		game_started.emit()


func _on_room_changed() -> void:
	if room.room.get("state", "") == "lobby":
		_page = Page.LOBBY
		_rebuild()


func _on_failed(text: String) -> void:
	message = text
	_chat.queue_free()
	_chat = null
	room.queue_free()
	room = null
	_last_preview.clear()
	lobby_map_changed.emit()
	_page = Page.CODE if typed != "" else Page.HOME
	_rebuild()


func _start_room(code: String) -> void:
	message = ""
	open_room.call(code, player_name.strip_edges())


func _rebuild() -> void:
	for c in _list.get_children() + _footer.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	match _page:
		Page.HOME: _home()
		Page.CODE: _code()
		Page.WAIT: _wait()
		Page.LOBBY: _lobby()


func _title(text: String, sub: String) -> void:
	_list.add_child(Ui.label(text, 72, Ui.INK, 800))
	if sub != "":
		_list.add_child(Ui.label(sub, 34, Ui.INK_SOFT, 500, true))
	if message != "":
		_list.add_child(Ui.label(message, 34, Ui.CORAL, 700, true))


func _name_row() -> Control:
	var p := Ui.panel(Ui.SAND, 40, 22)
	var h := Ui.row(24)
	p.add_child(h)
	h.add_child(Ui.badge("user", 92, Ui.BLUE, Color.WHITE))
	var e := Ui.line_edit(player_name)
	e.placeholder_text = "Namamu"
	e.text_changed.connect(func(t: String) -> void: player_name = t)
	h.add_child(e)
	return p


func _back(text: String, action: Callable) -> Button:
	var b := Ui.button(text, action, "plain")
	b.size_flags_stretch_ratio = 0.5
	return b


func _home() -> void:
	_title("Main online", "Main bareng teman dari HP atau laptop masing-masing. Dadu dan uang dihitung otomatis, jadi tidak ada yang bisa curang.")
	_list.add_child(_name_row())
	_list.add_child(Ui.button("Buat ruangan", _start_room.bind(""), "primary", "plus", 44))
	_list.add_child(Ui.button("Masuk dengan kode", func() -> void:
		message = ""
		_page = Page.CODE
		_rebuild(), "dark", "users", 44))
	_list.add_child(Ui.button("Kembali", func() -> void: back_pressed.emit(), "plain"))


func _code() -> void:
	_title("Kode ruangan", "Minta kode 6 angka dari teman yang membuat ruangan.")
	_list.add_child(_name_row())
	var digits := Ui.row(12)
	for i in 6:
		var box := Ui.panel(Ui.CREAM if i < typed.length() else Ui.SAND, 24, 8)
		(box.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(5)
		(box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Ui.BLUE if i == typed.length() else Color("e6d6bb")
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		box.custom_minimum_size.y = 128
		var l := Ui.centered(Ui.label(typed[i] if i < typed.length() else "", 72, Ui.INK, 800))
		box.add_child(l)
		digits.add_child(box)
	_list.add_child(digits)
	# Papan angka sendiri, supaya tidak bergantung pada papan ketik HP.
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	for k: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "x"]:
		if k == "":
			grid.add_child(Ui.spacer())
			continue
		var b := Ui.button("" if k == "x" else k, _press.bind(k), "warm" if k == "x" else "plain", "x" if k == "x" else "", 48)
		if k == "x":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.tooltip_text = "Hapus"
		grid.add_child(b)
	_list.add_child(grid)
	_footer.add_child(_back("Kembali", func() -> void:
		typed = ""
		message = ""
		_page = Page.HOME
		_rebuild()))
	var go := Ui.button("Gabung", _join, "primary", "arrow-right", 44)
	go.disabled = typed.length() < 6
	_footer.add_child(go)


func _press(k: String) -> void:
	message = ""
	if k == "x":
		typed = typed.left(-1)
	elif typed.length() < 6:
		typed += k
	_rebuild()


func _join() -> void:
	if typed.length() == 6:
		_start_room(typed)


func _unhandled_key_input(e: InputEvent) -> void:
	if _page != Page.CODE or not e.is_pressed():
		return
	if e.keycode == KEY_BACKSPACE:
		_press("x")
	elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_join()
	elif e.unicode >= 48 and e.unicode <= 57:
		_press(char(e.unicode))


func _wait() -> void:
	_title("Menyambung", "Sebentar, sedang masuk ke ruangan.")
	_list.add_child(Ui.button("Batal", _cancel, "plain"))


func _cancel() -> void:
	if room:
		room.leave()
		room = null
	back_pressed.emit()


## Tombol kembali Android: mundur satu halaman.
func go_back() -> void:
	if _chat and _chat.close():
		return
	if _page == Page.CODE:
		_page = Page.HOME
		_rebuild()
	else:
		_cancel()


func request_preview() -> void:
	var select := func(id: String) -> void: room.send({"t": "map", "map_id": id})
	preview_requested.emit(room.room.mode, map_id, select if room.is_host() else Callable())


func _lobby() -> void:
	var host := room.is_host()
	map_id = room.room.get("map_id", Board.MODERN)
	var current := [map_id, room.room.mode, host]
	if current != _last_preview:
		_last_preview = current
		lobby_map_changed.emit()
	_title("Ruangan", "" if room.connected else "Sambungan terputus. Mencoba lagi.")
	var code_box := Ui.panel(Ui.MANGO, 40, 18)
	var cv := Ui.col(-6)
	cv.add_child(Ui.centered(Ui.label("Kode ruangan", 32, Ui.INK, 600)))
	cv.add_child(Ui.centered(Ui.label("%s %s" % [room.code.left(3), room.code.right(3)], 110, Ui.INK, 800)))
	code_box.add_child(cv)
	_list.add_child(code_box)
	_list.add_child(Ui.button(("Pilih peta • " if host else "Lihat peta • ") + Board.MAP_NAMES[map_id], request_preview, "dark", "map"))
	_list.add_child(Ui.button("Bagikan link undangan", _share, "dark", "users"))
	_list.add_child(_chat.wide_button())
	var count := 0
	for i in 4:
		var seat: Variant = room.room.seats[i]
		count += int(seat != null)
		_list.add_child(_seat_row(i, seat, host))
	_list.add_child(Ui.button("Ganti karakter", _pick_character, "warm", "users"))
	_list.add_child(Ui.button("Talent · " + RintisGame.talent_name(room.my_seat().get("talent", 0)), _pick_talent, "primary", "zap"))
	var mode: String = room.room.mode
	if host:
		_list.add_child(SetupScreen.mode_row(mode, func(x: String) -> void: room.send({"t": "mode", "mode": x})))
	_list.add_child(Ui.label(("" if host else "Mode %s. " % SetupScreen.MODE_TEXT[mode][0]) + SetupScreen.description(mode, map_id), 31, Ui.INK_SOFT, 500, true))
	_list.add_child(_limit_row(host))
	var frequency: int = room.room.get("frequency", 2)
	if host:
		_list.add_child(SetupScreen.frequency_row(frequency, func(x: int) -> void: room.send({"t": "frequency", "frequency": x})))
	else:
		_list.add_child(Ui.label("Frekuensi bencana dan peristiwa: " + Board.FREQUENCIES[frequency], 34, Ui.INK, 700, true))
	var missions: bool = room.room.get("missions", true)
	if host:
		_list.add_child(SetupScreen.mission_toggle(missions, func() -> void: room.send({"t": "missions", "missions": not missions})))
	else:
		_list.add_child(Ui.label("Misi rahasia • " + ("Aktif" if missions else "Mati"), 34, Ui.INK, 700))
	if Account.available() and not room.my_seat().get("member", false):
		_list.add_child(Ui.label("Kamu main sebagai tamu. Masuk dengan Google di menu utama supaya hasilmu masuk riwayat dan peringkat.", 31, Ui.INK_SOFT, 500, true))
	_footer.add_child(_back("Keluar", _cancel))
	var text := "Mulai main"
	if not host:
		text = "Menunggu pembuat ruangan"
	elif count < 2:
		text = "Minimal 2 pemain"
	var go := Ui.button(text, room.send.bind({"t": "start"}), "primary", "play" if host else "", 44 if host else 34)
	go.disabled = not host or count < 2 or not room.connected
	_footer.add_child(go)


func _pick_talent() -> void:
	add_child(SetupScreen.talent_sheet(room.my_seat().get("talent", 0),
		func(id: int) -> void: room.send({"t": "talent", "id": id})))


func _pick_character() -> void:
	var taken: Array[int] = []
	var you: int = room.room.you
	for i in 4:
		var seat: Variant = room.room.seats[i]
		if seat != null and i != you and not seat.bot:
			taken.append(seat.char)
	add_child(SetupScreen.character_sheet(room.my_seat().char, taken, Ui.PLAYER_COLORS[you], room.room.mode == Board.QUICK,
		func(id: int) -> void: room.send({"t": "char", "char": id}), map_id == Board.KINGDOM))


func _seat_row(i: int, seat: Variant, host: bool) -> Control:
	var p := Ui.panel(Color(Ui.SAND, 0.5) if seat == null else Ui.SAND, 36, 12)
	var h := Ui.row(24)
	h.custom_minimum_size.y = 100
	p.add_child(h)
	h.add_child(Ui.badge("user" if seat == null else Ui.char_icon(seat.char, map_id == Board.KINGDOM), 88, Color(Ui.PLAYER_COLORS[i], 0.35 if seat == null else 1.0)))
	var c := Ui.col(-4)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(c)
	if seat == null:
		c.add_child(Ui.label("Menunggu teman", 38, Ui.INK_SOFT, 700))
		if host:
			h.add_child(_side_button("Bot", {"t": "bot", "slot": i}, "primary", "plus"))
		return p
	c.add_child(Ui.label(seat.name, 40, Ui.INK, 800))
	var notes: Array[String] = [Characters.appearance(seat.char, map_id == Board.KINGDOM).name]
	notes.append(RintisGame.talent_name(seat.get("talent", 0)))
	if i == room.room.you:
		notes.append("Kamu")
	if seat.host:
		notes.append("Pembuat ruangan")
	if seat.get("member", false):
		notes.append("Akun Google")
	if not seat.online:
		notes.append("Terputus")
	if room.room.mode == Board.QUICK and i == room.room.you:
		c.add_child(Ui.label(Characters.appearance(seat.char, map_id == Board.KINGDOM).text, 28, Ui.INK_SOFT, 500, true))
	if not notes.is_empty():
		c.add_child(Ui.label(", ".join(notes), 28, Ui.INK_SOFT, 600, true))
	if host and i != room.room.you:
		h.add_child(_side_button("", {"t": "remove", "slot": i}, "warm", "x"))
	return p


func _side_button(text: String, m: Dictionary, kind: String, icon_name: String) -> Button:
	var b := Ui.button(text, room.send.bind(m), kind, icon_name, 34)
	b.size_flags_horizontal = SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(210 if text != "" else 104, 100)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if text != "" else HORIZONTAL_ALIGNMENT_CENTER
	return b


func _limit_row(host: bool) -> Control:
	var limit: int = room.room.limit
	if not host:
		return Ui.label("Lama permainan: %s" % ("%d putaran" % limit if limit else "tanpa batas"), 36, Ui.INK, 700)
	var h := Ui.row(18)
	var limits: Dictionary = SetupScreen.LIMITS[room.room.mode]
	for l: int in limits:
		var text: String = limits[l] + ("\n%d putaran" % l if l else "\ntanpa batas")
		var b := Ui.button(text, room.send.bind({"t": "limit", "limit": l}), "dark" if limit == l else "plain", "", 32)
		b.size_flags_stretch_ratio = 1.0 if l else 1.25
		h.add_child(b)
	return h


func _share() -> void:
	var link := room.invite_link()
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("petakShare").open(link)
	else:
		DisplayServer.clipboard_set("Ayo main Petak Rintis, kode ruangan %s: %s" % [room.code, link])
	message = "Link undangan disalin." if not OS.has_feature("web") else ""
	_rebuild()
