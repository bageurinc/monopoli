class_name MenuScreen
extends Control

signal play_pressed
signal resume_pressed
signal online_pressed
signal rejoin_pressed
signal damdas_play_pressed
signal damdas_resume_pressed
signal game_tab_changed(tab: String)

const SLOGAN := "Ambil Risiko. Lempar. Kuasai!"
const DAMDAS_SLOGAN := "Susun Langkah. Lompat. Kuasai!"

var selected_game := "rintis"  ## "rintis" atau "damdas"
var has_save := false
var has_damdas_save := false
var room_code := ""  ## ruangan online yang bisa dimasuki lagi
var account: Account
var _m: MarginContainer
var _v: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var is_wide := Ui.wide(self)
	var m := MarginContainer.new()
	_m = m
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var safe := Ui.safe_margins(self)
	m.add_theme_constant_override("margin_top", (56 if is_wide else 110) + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 64 + int(safe.bottom))
	add_child(m)
	_v = Ui.col(24)
	m.add_child(_v)
	_rebuild()
	_fit()
	resized.connect(_fit)


func _rebuild() -> void:
	for c in _v.get_children():
		c.queue_free()
	var is_wide := Ui.wide(self)
	var is_damdas := selected_game == "damdas"
	var title := Ui.outlined("Damdas\n16 Batu" if is_damdas else "Petak\nRintis", 170 if is_wide else 210, Color.WHITE, Ui.BLUE if is_damdas else Ui.CORAL)
	title.add_theme_constant_override("line_spacing", -60)
	_v.add_child(title)
	var ribbon := Ui.card(40, 18)
	var rs := ribbon.get_theme_stylebox("panel") as StyleBoxFlat
	rs.bg_color = Ui.MANGO
	rs.content_margin_left = 44
	rs.content_margin_right = 44
	ribbon.size_flags_horizontal = SIZE_SHRINK_CENTER
	rs.set_corner_radius_all(14)
	ribbon.add_child(Ui.label(DAMDAS_SLOGAN if is_damdas else SLOGAN, 50, Ui.INK, 700))
	_v.add_child(ribbon)
	_v.add_child(Ui.spacer())

	# Pemilih permainan: Petak Rintis atau Damdas (tanpa nama berhak cipta).
	var picker := Ui.row(18)
	picker.add_child(Ui.button("Petak Rintis", func() -> void: _pick_game("rintis"), "dark" if not is_damdas else "plain", "dices", 38))
	picker.add_child(Ui.button("Damdas", func() -> void: _pick_game("damdas"), "dark" if is_damdas else "plain", "gamepad-2", 38))
	_v.add_child(picker)

	if is_damdas:
		if has_damdas_save:
			_v.add_child(Ui.button("Lanjutkan permainan", func() -> void: damdas_resume_pressed.emit(), "primary", "play", 46))
		_v.add_child(Ui.button("Main baru", func() -> void: damdas_play_pressed.emit(), "dark" if has_damdas_save else "primary", "gamepad-2", 46))
		_v.add_child(Ui.button("Cara main Damdas", func() -> void: add_child(damdas_rules_sheet()), "plain", "circle-help", 42))
		var dnote := Ui.card(36, 22)
		dnote.add_child(Ui.centered(Ui.label("Permainan papan tradisional 16 batu. Bisa lawan Bot atau 2 pemain.", 32, Ui.INK, 500, true)))
		_v.add_child(dnote)
		return

	if has_save:
		_v.add_child(Ui.button("Lanjutkan permainan", func() -> void: resume_pressed.emit(), "primary", "play", 46))
	if room_code != "":
		_v.add_child(Ui.button("Kembali ke ruangan %s" % room_code, func() -> void: rejoin_pressed.emit(), "primary", "users", 42))
	_v.add_child(Ui.button("Main baru", func() -> void: play_pressed.emit(), "dark" if has_save or room_code != "" else "primary", "dices", 46))
	_v.add_child(Ui.button("Main online", func() -> void: online_pressed.emit(), "warm", "users", 46))
	var h := Ui.row(24)
	h.add_child(Ui.button("Peringkat", func() -> void: add_child(RanksSheet.new(account)), "plain", "trophy", 42))
	h.add_child(Ui.button("Cara main", func() -> void: add_child(rules_sheet()), "plain", "circle-help", 42))
	_v.add_child(h)
	if Account.available():
		_v.add_child(_account_button())
	var note := Ui.card(36, 22)
	note.add_child(Ui.centered(Ui.label("Dadu adil untuk semua. Kemenangan tidak bisa dibeli.", 32, Ui.INK, 500, true)))
	_v.add_child(note)


func _pick_game(tab: String) -> void:
	if selected_game == tab:
		return
	selected_game = tab
	game_tab_changed.emit(tab)
	_rebuild()


func _account_button() -> Button:
	if account.signed_in():
		var b := Ui.button("", func() -> void: add_child(ProfileSheet.new(account)), "white", "user", 46)
		var show_name := func() -> void: b.text = "Profil %s" % account.display_name
		account.name_changed.connect(show_name)
		show_name.call()
		return b
	return Ui.button("Masuk dengan Google", account.sign_in, "white", "user", 46)


## Di layar lebar, menu berada di kiri dan papan bergeser ke kanan.
func _fit() -> void:
	var w := get_viewport_rect().size.x
	var is_wide := Ui.wide(self)
	_m.add_theme_constant_override("margin_left", 110 if is_wide else 72)
	_m.add_theme_constant_override("margin_right", int(w) - 110 - 860 if is_wide else 72)


static func rules_sheet() -> Sheet:
	var s := Sheet.new("Cara main", "circle-help")
	var rules := [
		["trophy", "Tujuan", "Jadi pemain terkaya saat putaran habis, atau pemain terakhir yang bertahan. Di Mode Cepat ada jalan pintasnya."],
		["trophy", "Mode Cepat: menang langsung", "Kuasai 3 warna, atau semua kota di satu sisi papan. Kota yang digadai tidak dihitung."],
		["flag", "Mode Cepat: ambil alih", "Setelah membayar sewa, kota lawan boleh direbut dengan membayar dua kali nilai kota dan bangunannya. Kota yang sudah punya Ikon Kota aman."],
		["users", "Mode Cepat: karakter", "Tiap karakter punya satu kemampuan kecil. Semuanya gratis dan terbuka sejak awal. Di Klasik karakter hanya penampilan."],
		["zap", "Mode Cepat: tantangan", "Mulai putaran 3 bisa datang banjir, gempa, izin dipersulit, dan lainnya. Selalu menimpa semua pemain sekaligus di awal putaran."],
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


static func damdas_rules_sheet() -> Sheet:
	var s := Sheet.new("Cara main Damdas", "circle-help")
	var rules := [
		["trophy", "Tujuan", "Habiskan semua 16 bidak lawan, atau buat lawan tidak memiliki langkah sama sekali."],
		["gamepad-2", "Papan 16 Batu", "Terdiri dari kotak 5x5 dan dua area segitiga (gunung) di utara dan selatan. Baris tengah kosong di awal permainan."],
		["arrow-up", "Melangkah", "Bidak biasa bergerak satu titik mengikuti garis ke depan, serong depan, atau menyamping (tidak boleh mundur)."],
		["zap", "Makan beruntun", "Lompati satu bidak lawan pada garis lurus ke titik kosong di belakangnya. Jika masih bisa melompat lagi, kamu bisa makan beruntun dalam satu giliran."],
		["crown", "Raja (Masuk Gunung)", "Bidak yang berhasil masuk ke area gunung lawan naik pangkat menjadi Raja bermahkota emas dan bebas bergerak ke segala arah, termasuk mundur."],
		["flag", "Aturan Ndam", "Jika ada kesempatan makan tetapi tidak diambil (atau berhenti di tengah makan beruntun), bidakmu ditandai merah. Di awal giliran berikutnya, lawan boleh mengambil bidak itu sebelum melangkah."],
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
