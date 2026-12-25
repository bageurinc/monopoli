class_name ProfileSheet
extends AccountSheet
## Nama, angka, dan riwayat permainan online pemain yang masuk dengan Google.

const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]


func _init(p_account: Account) -> void:
	super(p_account, "Profil", "user", Ui.BLUE, Color.WHITE)


func _ready() -> void:
	super()
	_load()


func _load() -> void:
	var d: Dictionary = await load_data("/api/me", _load)
	if d.is_empty():
		return
	body.add_child(_name_row(d.name if d.name != "" else account.display_name))
	var total: Dictionary = d.total if d.total is Dictionary else {"games": 0, "wins": 0, "points": 0}
	var month: Dictionary = d.month if d.month is Dictionary else {"points": 0, "place": 0}
	var h := Ui.row(14)
	h.add_child(stat(str(month.points), "Poin bulan ini", Ui.MANGO))
	h.add_child(stat("#%d" % month.place if month.points > 0 else "-", "Peringkat", Ui.MANGO))
	body.add_child(h)
	h = Ui.row(14)
	h.add_child(stat(str(total.games), "Main online"))
	h.add_child(stat(str(total.wins), "Menang"))
	h.add_child(stat("%d%%" % roundi(100.0 * total.wins / total.games) if total.games > 0 else "-", "Persen menang"))
	body.add_child(h)
	body.add_child(Ui.label("Riwayat", 44, Ui.INK, 700))
	if d.history.is_empty():
		body.add_child(Ui.label("Belum ada permainan. Main online selagi masuk dengan Google, nanti hasilnya muncul di sini.", 33, Ui.INK_SOFT, 500, true))
	for g: Dictionary in d.history:
		body.add_child(_game_row(g))
	body.add_child(Ui.button("Keluar dari akun", account.sign_out, "plain"))


func _name_row(now: String) -> Control:
	var c := Ui.col(8)
	var h := Ui.row(16)
	var e := Ui.line_edit(now)
	e.placeholder_text = "Namamu"
	h.add_child(e)
	var note := Ui.label("Nama ini tampil di peringkat.", 29, Ui.INK_SOFT, 500, true)
	var save := Ui.button("Simpan", func() -> void: pass, "primary")
	save.size_flags_horizontal = SIZE_SHRINK_END
	save.custom_minimum_size = Vector2(230, 100)
	save.disabled = true
	e.text_changed.connect(func(t: String) -> void: save.disabled = t.strip_edges() in ["", account.display_name])
	save.pressed.connect(func() -> void:
		save.disabled = true
		var d: Dictionary = await account.fetch("/api/me", {"name": e.text})
		if d.status == 200:
			account.set_display_name(d.name)
		if not is_instance_valid(note):
			return
		if d.status == 200:
			e.text = d.name
			note.text = "Nama tersimpan."
		else:
			save.disabled = false
			note.text = d.get("error", "Belum tersimpan. Periksa internet, lalu coba lagi."))
	h.add_child(save)
	c.add_child(h)
	c.add_child(note)
	return c


static func _game_row(g: Dictionary) -> Control:
	var me: Dictionary = g.players[g.seat]
	var map_id: String = g.get("map_id", Board.MODERN)
	var won: bool = g.place == 1 and not g.away
	var p := Ui.panel(Ui.MANGO if won else Ui.SAND, 28, 18)
	var h := Ui.row(20)
	p.add_child(h)
	h.add_child(Ui.badge(Ui.char_icon(me.char, map_id == Board.KINGDOM), 84, Color.WHITE))
	var c := Ui.col(-2)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(c)
	var title := "Keluar sebelum selesai" if g.away else "Menang" if won else "Juara %d dari %d" % [g.place, g.players.size()]
	c.add_child(Ui.label(title, 38, Ui.INK, 700, true))
	var rivals: Array[String] = []
	for i: int in g.players.size():
		if i != g.seat:
			rivals.append(g.players[i].name)
	c.add_child(Ui.label("Lawan " + ", ".join(rivals), 29, Ui.INK, 500, true))
	c.add_child(Ui.label(Board.MAP_NAMES[map_id], 29, Ui.INK, 600))
	c.add_child(Ui.label("%s, %s" % [SetupScreen.MODE_TEXT[g.mode][0], when(g.ended_at)], 27, Ui.INK_SOFT, 500))
	var n := Ui.label("+%d" % g.points, 44, Ui.INK if g.points > 0 else Ui.INK_SOFT, 700)
	n.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(n)
	return p


## Waktu di perangkat pemain, misalnya "25 Des 10.30". ms: milidetik sejak 1970.
static func when(ms: int) -> String:
	@warning_ignore("integer_division")
	var t := Time.get_datetime_dict_from_unix_time(ms / 1000 + int(Time.get_time_zone_from_system().bias) * 60)
	return "%d %s %02d.%02d" % [t.day, MONTHS[t.month - 1], t.hour, t.minute]
