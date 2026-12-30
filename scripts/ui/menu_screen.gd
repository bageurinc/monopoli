class_name MenuScreen
extends Control

signal play_pressed
signal resume_pressed
signal online_pressed
signal rejoin_pressed

const SLOGAN := "Ambil Risiko. Lempar. Kuasai!"

var has_save := false
var room_code := ""  ## ruangan online yang bisa dimasuki lagi
var account: Account
var _m: MarginContainer
var _header: MarginContainer
var _gap: Control
var _xp_failed := false
var _needs_login := false
var _level: Label
var _player: Label
var _xp: Label
var _bar: ProgressBar
var _avatar: Button
var _initial: Label
var _login: Button
var _note: Control
var _update: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var is_wide := Ui.wide(self)
	var m := MarginContainer.new()
	_m = m
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var safe := Ui.safe_margins(self)
	m.add_theme_constant_override("margin_top", (202 if is_wide else 210) + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 64 + int(safe.bottom))
	add_child(m)
	var v := Ui.col(16 if is_wide else 24)
	m.add_child(v)
	var title := Ui.outlined("Petak Rintis" if is_wide else "Petak\nRintis", 118 if is_wide else 142, Color.WHITE, Ui.CORAL)
	title.add_theme_constant_override("line_spacing", -44)
	title.add_theme_color_override("font_shadow_color", Color("993820"))
	title.add_theme_constant_override("shadow_offset_y", 13)
	title.add_theme_constant_override("shadow_outline_size", 32)
	v.add_child(title)
	var ribbon := Ui.card(40, 18)
	var rs := ribbon.get_theme_stylebox("panel") as StyleBoxFlat
	rs.bg_color = Ui.MANGO
	rs.content_margin_left = 44
	rs.content_margin_right = 44
	ribbon.size_flags_horizontal = SIZE_SHRINK_CENTER
	rs.set_corner_radius_all(56)
	rs.border_width_bottom = 10
	rs.border_color = Color("bb792d")
	ribbon.add_child(Ui.label(SLOGAN, 40, Ui.INK, 700))
	v.add_child(ribbon)
	v.add_child(Ui.spacer())
	_update = Ui.button("Pasang pembaruan", _install_update, "primary", "rotate-cw", 46)
	v.add_child(_update)
	if has_save:
		v.add_child(Ui.button("Lanjutkan permainan", func() -> void: resume_pressed.emit(), "primary", "play", 46))
	if room_code != "":
		v.add_child(Ui.button("Kembali ke ruangan %s" % room_code, func() -> void: rejoin_pressed.emit(), "primary", "users", 42))
	v.add_child(Ui.button("Main baru", func() -> void: play_pressed.emit(), "dark", "dices", 46))
	v.add_child(Ui.button("Main online", func() -> void: online_pressed.emit(), "warm", "users", 46))
	_login = Ui.button("Masuk dengan Google", account.sign_in, "white", "user", 46)
	v.add_child(_login)
	var h := Ui.row(24)
	h.add_child(Ui.button("Peringkat", func() -> void: add_child(RanksSheet.new(account)), "plain", "trophy", 42))
	h.add_child(Ui.button("Cara main", func() -> void: add_child(rules_sheet()), "plain", "circle-help", 42))
	v.add_child(h)
	var note := Ui.card(36, 22)
	note.add_child(Ui.centered(Ui.label("Dadu adil untuk semua. Kemenangan tidak bisa dibeli.", 32, Ui.INK, 500, true)))
	v.add_child(note)
	_note = note
	_show_login()
	_check_update()
	for item in v.get_children():
		if item is Button or item is HBoxContainer:
			item.custom_minimum_size.y = 116 if is_wide else 146
	_build_header(safe.top)
	_fit()
	resized.connect(_fit)
	account.name_changed.connect(_show_name)
	_show_name()
	if account.signed_in():
		_load_xp()


func _build_header(top: float) -> void:
	_header = MarginContainer.new()
	_header.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_header.add_theme_constant_override("margin_top", 38 + int(top))
	add_child(_header)
	var row := Ui.row(24)
	_header.add_child(row)
	var card := Ui.card(58, 16)
	card.size_flags_vertical = SIZE_SHRINK_CENTER
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(card)
	var content := Ui.row(20)
	card.add_child(content)
	var badge := Ui.panel(Ui.BLUE, 48, 0)
	badge.custom_minimum_size = Vector2(96, 96)
	content.add_child(badge)
	_level = Ui.centered(Ui.label("XP", 32, Color.WHITE, 800))
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(_level)
	var info := Ui.col(8)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.size_flags_vertical = SIZE_SHRINK_CENTER
	content.add_child(info)
	var line := Ui.row(12)
	info.add_child(line)
	_player = Ui.label("", 36, Ui.INK, 700)
	_player.size_flags_horizontal = SIZE_EXPAND_FILL
	_player.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(_player)
	_xp = Ui.label("Memuat XP…", 30, Ui.INK_SOFT, 600)
	_xp.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(_xp)
	_bar = ProfileSheet.xp_bar()
	info.add_child(_bar)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 36
	if not account.signed_in():
		_xp.text = "Masuk untuk dapat XP" if Account.available() else "XP tersedia di web"
	var hit := Button.new()
	hit.name = "Progress"
	hit.flat = true
	hit.focus_mode = FOCUS_NONE
	hit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	hit.pressed.connect(_open_progress)
	card.add_child(hit)
	_gap = Control.new()
	_gap.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_gap)
	_avatar = Ui.round_button("" if account.signed_in() else "user", Ui.PURPLE, 136, _open_account)
	_avatar.name = "Avatar"
	_avatar.tooltip_text = "Menu pemain"
	row.add_child(_avatar)
	_initial = Ui.centered(Ui.label("", 64, Color.WHITE, 800))
	_initial.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_initial.offset_bottom = -10
	_avatar.add_child(_initial)
	var menu := Ui.badge("menu", 54, Ui.MANGO)
	menu.position = Vector2(86, 84)
	_avatar.add_child(menu)


## Play menawarkan versi baru dan mengunduhnya di latar belakang. Game baru
## dimulai ulang saat pemain menekan tombolnya, jadi permainan tidak terputus.
func _check_update() -> void:
	_update.hide()
	if Engine.has_singleton("PetakUpdate"):
		var updater := Engine.get_singleton("PetakUpdate")
		updater.connect("update_ready", _update.show)
		_update.visible = updater.isReady()
		updater.check()


func _install_update() -> void:
	Engine.get_singleton("PetakUpdate").install()


## Tombol masuk menggantikan slogan bagi tamu atau saat sesi login habis.
func _show_login() -> void:
	_login.visible = Account.available() and (not account.signed_in() or _needs_login)
	_note.visible = not _login.visible


func _show_name() -> void:
	var player_name := account.display_name.strip_edges()
	if player_name.is_empty():
		player_name = "Pemain"
	_player.text = player_name if account.signed_in() else "Tamu"
	_initial.text = player_name.left(1).to_upper() if account.signed_in() else ""


func _load_xp() -> void:
	var uid := account.id
	var original_name := account.display_name
	var data := await account.fetch("/api/me")
	if not is_inside_tree() or account.id != uid:
		return
	if data.status != 200 or not data.has("progress"):
		_xp_failed = true
		_needs_login = data.status == 401
		_show_login()
		_xp.text = "Masuk lagi" if _needs_login else "Coba lagi"
		return
	if original_name == account.display_name and data.name not in ["", original_name]:
		account.set_display_name(data.name)
	var progress: Dictionary = data.progress
	_level.text = "Lv.%d" % progress.level
	_level.tooltip_text = "Level %d" % progress.level
	_bar.value = ProfileSheet.level_percent(progress)
	_xp.text = "%d / 100 XP" % int(_bar.value) if progress.next != null else "XP maksimum"


func _open_progress() -> void:
	if Account.available() and (not account.signed_in() or _needs_login):
		account.sign_in()
	elif _xp_failed:
		_xp_failed = false
		_needs_login = false
		_xp.text = "Memuat XP…"
		_load_xp()
	else:
		add_child(ProfileSheet.new(account))


func _open_account() -> void:
	var menu := Sheet.new("Menu pemain", "user", Ui.PURPLE, Color.WHITE)
	add_child(menu)
	if not account.signed_in() and Account.available():
		menu.body.add_child(Ui.button("Masuk dengan Google", account.sign_in, "dark", "user"))
	for page in ProfileSheet.PAGES:
		var item: Array = ProfileSheet.PAGES[page]
		menu.body.add_child(Ui.button(item[0], func() -> void:
			var view := ProfileSheet.new(account, page)
			menu.hide()
			view.closed.connect(menu.show)
			add_child(view), "plain", item[1]))
	menu.body.add_child(Ui.button("Peringkat", func() -> void:
		var ranks := RanksSheet.new(account)
		menu.hide()
		ranks.closed.connect(menu.show)
		add_child(ranks), "plain", "trophy"))


## Di layar lebar, menu berada di kiri dan papan bergeser ke kanan.
func _fit() -> void:
	var w := get_viewport_rect().size.x
	var is_wide := Ui.wide(self)
	var side := 80 if is_wide else 48
	_header.add_theme_constant_override("margin_left", side)
	_header.add_theme_constant_override("margin_right", side)
	_gap.custom_minimum_size.x = maxf(0, w - 2 * side - 1030)
	_m.add_theme_constant_override("margin_left", 110 if is_wide else 56)
	_m.add_theme_constant_override("margin_right", int(w) - 110 - 860 if is_wide else 56)


static func rules_sheet() -> Sheet:
	var s := Sheet.new("Cara main", "circle-help")
	var rules := [
		["map", "Pilihan peta", "Pilih peta sebelum mulai. Di lobi online hanya pemilik ruangan yang memilih. Untuk melihat papan saat bermain, ketuk ikon peta."],
		["crown", "Kerajaan Nusantara", "Emas menggantikan juta rupiah dengan nilai yang sama. Bangun Pasar, Pendopo, Benteng, lalu Istana. Di Mode Cepat, kuasai 3 warna atau semua kerajaan di antara dua gerbang. Petak yang digadai tidak dihitung."],
		["trophy", "Tujuan", "Jadi pemain terkaya saat putaran habis, atau pemain terakhir yang bertahan. Di Mode Cepat ada jalan pintasnya."],
		["trophy", "Mode Cepat: menang langsung", "Kuasai 3 warna, atau semua kota di satu sisi papan. Kota yang digadai tidak dihitung."],
		["flag", "Mode Cepat: ambil alih", "Setelah membayar sewa, kota lawan boleh direbut dengan membayar dua kali nilai kota dan bangunannya. Kota yang sudah punya Ikon Kota aman."],
		["users", "Mode Cepat: karakter", "Tiap karakter punya satu kemampuan kecil. Semuanya gratis dan terbuka sejak awal. Di Klasik karakter hanya penampilan."],
		["zap", "Tantangan di kedua mode", "Mulai putaran 3 bisa datang bencana, perubahan harga, atau bonus festival. Pilih frekuensi sebelum mulai. Di lobi online hanya pemilik ruangan yang bisa mengubahnya."],
		["gift", "Inventori kartu", "Ketuk Kartu untuk melihat hingga 3 kartu simpanan. Pilih tujuan perjalanan atau lokasi pembangunan sebelum lempar dadu. Perlindungan sewa, pajak, dan kerusakan aktif otomatis saat dibutuhkan."],
		["scroll-text", "Misi rahasia", "Ketuk Misi untuk melihat target pribadimu. Hadiahnya 150 jt atau 150 emas sekali saat tuntas. Kamu bisa mematikan misi sebelum bermain."],
		["banknote", "Pinjaman bank", "Pinjam 200 satu kali dan kembalikan 220. Saat melewati Mulai, bank memotong 110 dari bonus hingga lunas. Sisa utang mengurangi kekayaan."],
		["gavel", "Lelang aset", "Buka Bank, lalu pilih aset tanpa bangunan yang tidak digadai. Lelang sekali per putaran, mulai 10 di atas nilai gadai. Hasilnya masuk ke penjual."],
		["heart-pulse", "Bantuan dan pemulihan", "Saat tak cukup uang untuk membayar tagihan, ada bantuan 100 satu kali. Mulai putaran ke-3, pemain terakhir yang tertinggal minimal 200 punya peluang 25% mendapat Kartu Pemulihan senilai 150 sekali per permainan."],
		["dices", "Jalan", "Lempar dua dadu: ketuk untuk pelan, tahan lalu lepas untuk kencang. Angkanya tetap acak. Dadu kembar berarti jalan lagi, tetapi tiga kali kembar langsung ke Penjara. Lewat Mulai dapat 300 jt di Mode Cepat dan 200 jt di Klasik."],
		["banknote", "Kota", "Berhenti di kota kosong? Beli, atau lewati. Di Klasik, kota yang dilewati dilelang. Lawan yang berhenti di kotamu membayar sewa."],
		["house", "Bangun", "Mulai dari Warung, lalu Ruko, Gedung, dan Ikon Kota (bangunan khas kota itu). Mode Cepat: di kota mana pun, satu bangunan per giliran. Klasik: butuh 2 dari 3 kota sewarna, satu tingkat per kota tiap giliran."],
		["ship", "Klasik: transportasi", "Pelabuhan, Bandara, dan Stasiun makin mahal sewanya bila dimiliki bersama."],
		["handshake", "Klasik: tawar", "Ketuk kota lawan untuk menawar. Satu tawaran per giliran, dan pemilik bebas menolak."],
		["zoom-in", "Melihat papan", "Tombol peta menampilkan papan penuh. Cubit dengan dua jari untuk memperbesar, geser untuk berpindah. Kecepatan gerakan diatur di Menu."],
		["lock", "Penjara", "Keluar dengan membayar 50 jt, Kartu Bebas Penjara, atau dadu kembar. Setelah 3 giliran keluar gratis."],
		["shield-check", "Adil", "Urutan main diacak. Yang jalan belakangan mendapat modal 50 jt lebih banyak per urutan, karena jalan duluan sedikit menguntungkan."],
	]
	for r in rules:
		var h := Ui.row(24)
		var b := Ui.badge(r[0], 84, Ui.BLUE, Color.WHITE)
		b.size_flags_vertical = SIZE_SHRINK_BEGIN
		h.add_child(b)
		var c := Ui.col(4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_child(Ui.label(r[1], 38, Ui.INK, 800))
		c.add_child(Ui.label(r[2], 33, Ui.INK_SOFT, 500, true))
		h.add_child(c)
		s.body.add_child(h)
	return s
