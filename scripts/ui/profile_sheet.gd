class_name ProfileSheet
extends AccountSheet
## Setiap pilihan pada menu avatar membuka lembar tersendiri.

const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]

const PAGES := {
	"profile": ["Profil dan statistik", "user"],
	"talent": ["Talent", "zap"],
	"skin": ["Skin dadu", "dices"],
	"missions": ["Misi harian", "gift"],
	"history": ["Riwayat", "history"],
}

var _page: String
var _saved := false


func _init(p_account: Account, page := "profile") -> void:
	_page = page
	super(p_account, PAGES[page][0], PAGES[page][1], Ui.BLUE, Color.WHITE)


func _ready() -> void:
	super()
	_load()


func _load() -> void:
	if not account.signed_in():
		_guest()
		return
	var d: Dictionary = await load_data("/api/me", _load)
	if d.is_empty():
		return
	match _page:
		"profile": _profile(d)
		"history": _history(d)
		"talent": _talents(d.get("talent", 0), d.get("progress", {}))
		"skin": _skins(d.get("progress", {}).get("level", 1))
		"missions":
			if d.has("progress"):
				_missions(d.progress)
			else:
				body.add_child(Ui.label("Misi belum tersedia.", 34))


func _guest() -> void:
	clear()
	if _page == "talent":
		_talents(account.guest_talent, {})
		return
	if _page == "skin":
		_skins(1)
	var notes := {
		"skin": "Masuk dengan Google untuk membuka skin lewat level.",
		"profile": "Main sebagai tamu. Masuk dengan Google untuk menyimpan level, XP dan statistik permainan.",
		"missions": "Selesaikan laga online berpoin untuk mendapatkan XP. Misi berganti setiap pukul 00.00 WIB.",
		"history": "Masuk untuk melihat 20 pertandingan online terakhirmu.",
	}
	body.add_child(Ui.label(notes[_page], 36, Ui.INK, 600, true))
	if Account.available():
		body.add_child(Ui.button("Masuk dengan Google", account.sign_in, "dark", "user"))
	else:
		body.add_child(Ui.label("Login Google tersedia di versi web.", 32, Ui.INK_SOFT, 500, true))


func _profile(d: Dictionary) -> void:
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
	if d.has("progress"):
		_progress(d.progress)
	body.add_child(Ui.button("Keluar dari akun", account.sign_out, "plain"))


func _history(d: Dictionary) -> void:
	if d.history.is_empty():
		body.add_child(Ui.label("Belum ada permainan. Main online selagi masuk dengan Google, nanti hasilnya muncul di sini.", 33, Ui.INK_SOFT, 500, true))
	for g: Dictionary in d.history:
		body.add_child(_game_row(g))


static func level_percent(progress: Dictionary) -> int:
	return 100 if progress.next == null else int(progress.xp) % 100


static func xp_bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 26
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", Ui.box(Color("e0cfac"), 13))
	bar.add_theme_stylebox_override("fill", Ui.box(Ui.GREEN, 13))
	return bar


func _progress(progress: Dictionary) -> void:
	var panel := Ui.panel(Ui.SAND)
	var col := Ui.col(12)
	panel.add_child(col)
	body.add_child(panel)
	col.add_child(Ui.label("Lv. %d · %s" % [progress.level, progress.title], 44, Ui.INK, 800))
	var left := "Level maksimum" if progress.next == null else "%d XP lagi untuk naik level" % (progress.next - progress.xp)
	col.add_child(Ui.label("%d XP · %s" % [progress.xp, left], 32, Ui.INK_SOFT, 600, true))
	var bar := xp_bar()
	bar.value = level_percent(progress)
	col.add_child(bar)
	col.add_child(Ui.label("Laga online berpoin memberi 20 XP, ditambah 10 XP jika menang. Level dan lencana tidak mengubah kekuatan.", 30, Ui.INK_SOFT, 500, true))
	for mode in Board.MODES:
		if progress.modes.has(mode):
			var stats: Dictionary = progress.modes[mode]
			col.add_child(Ui.label("%s · Menang %d dari %d laga berpoin" % [SetupScreen.MODE_TEXT[mode][0], stats.wins, stats.games], 31, Ui.INK, 600, true))


func _missions(progress: Dictionary) -> void:
	body.add_child(Ui.label("Hanya laga berpoin · Hadiah otomatis · Reset 00.00 WIB", 29, Ui.INK_SOFT, 500, true))
	for m: Dictionary in progress.missions:
		var done: bool = m.count >= m.target
		var row := Ui.panel(Ui.MANGO if done else Ui.SAND, 24, 18)
		var state := "Selesai" if done else "%d/%d" % [m.count, m.target]
		row.add_child(Ui.label("%s · %s · +%d XP" % [m.name, state, m.reward], 31, Ui.INK, 600, true))
		body.add_child(row)


func _talents(talent: int, progress: Dictionary) -> void:
	var scope := "Bawaan online" if account.signed_in() else "Main baru · Pemain 1"
	body.add_child(Ui.label(scope + " · " + RintisGame.talent_name(talent), 40, Ui.BLUE, 700, true))
	if not account.signed_in():
		body.add_child(Ui.label("Pilihan tamu berlaku selama aplikasi terbuka.", 30, Ui.INK_SOFT, 500, true))
	elif _saved:
		body.add_child(Ui.label("Tersimpan untuk ruangan berikutnya.", 32, Ui.GREEN, 600, true))
	SetupScreen.fill_talents(body, talent, _save_talent)
	if progress.is_empty():
		return
	body.add_child(Ui.label("Penguasaan talent", 42, Ui.INK, 700))
	for i in RintisGame.TALENTS.size():
		var n: int = progress.mastery[i]
		var badge := "Ahli" if n >= 20 else "Terampil" if n >= 5 else "Pemula"
		var goal := "%d laga" % n if n >= 20 else "%d/%d laga" % [n, 20 if n >= 5 else 5]
		body.add_child(Ui.label("%s · %s · %s · %d menang" % [RintisGame.TALENTS[i], badge, goal, progress.talentWins[i]], 32, Ui.INK, 600, true))


func _skins(level: int) -> void:
	body.add_child(Ui.label("Hanya mengubah tampilan, peluang angkanya tetap sama. Berlaku untuk lemparan pemain di perangkat ini saat main lokal. Main online masih memakai kayu klasik.", 31, Ui.INK_SOFT, 500, true))
	for id: String in Models.SKINS:
		var need: int = Models.SKINS[id][1]
		var used := account.skin == id
		var row := Ui.row(24)
		row.add_child(Ui.skin_preview(id))
		var info := Ui.col(12)
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.size_flags_vertical = SIZE_SHRINK_CENTER
		info.add_child(Ui.label(Models.SKINS[id][0], 40, Ui.INK, 700))
		var pick := Ui.button("Dipakai" if used else "Pakai" if level >= need else "Level %d" % need, func() -> void:
			account.set_skin(id)
			clear()
			_skins(level), "primary" if used else "white", "check" if used else "" if level >= need else "lock", 34)
		pick.disabled = used or level < need
		# Keadaan dipakai dan syarat level harus tetap terbaca.
		for part in ["font_disabled_color", "icon_disabled_color"]:
			pick.add_theme_color_override(part, Ui.INK)
		info.add_child(pick)
		row.add_child(info)
		var panel := Ui.panel(Ui.SAND, 32, 18)
		panel.add_child(row)
		body.add_child(panel)


func _save_talent(id: int) -> void:
	if not account.signed_in():
		account.guest_talent = id
		_guest()
		return
	clear()
	body.add_child(Ui.label("Menyimpan pilihan…", 32, Ui.INK))
	var result := await account.fetch("/api/me", {"talent": id})
	if not is_inside_tree():
		return
	if result.status == 200:
		_saved = true
		_load()
	else:
		clear()
		body.add_child(Ui.label(result.get("error", "Talent belum tersimpan."), 32, Ui.INK, 500, true))
		body.add_child(Ui.button("Kembali", _load))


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
	var detail: String = Board.MAP_NAMES[map_id]
	if me.get("talent") != null:
		detail += " · " + RintisGame.talent_name(me.talent)
	c.add_child(Ui.label(detail, 29, Ui.INK, 600, true))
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
