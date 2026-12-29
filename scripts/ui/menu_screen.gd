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
	var v := Ui.col(16 if is_wide else 24)
	m.add_child(v)
	var title := Ui.outlined("Petak Rintis" if is_wide else "Petak\nRintis", 126 if is_wide else 158, Color.WHITE, Ui.CORAL)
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
	if has_save:
		v.add_child(Ui.button("Lanjutkan permainan", func() -> void: resume_pressed.emit(), "primary", "play", 46))
	if room_code != "":
		v.add_child(Ui.button("Kembali ke ruangan %s" % room_code, func() -> void: rejoin_pressed.emit(), "primary", "users", 42))
	v.add_child(Ui.button("Main baru", func() -> void: play_pressed.emit(), "dark", "dices", 46))
	v.add_child(Ui.button("Main online", func() -> void: online_pressed.emit(), "warm", "users", 46))
	var h := Ui.row(24)
	h.add_child(Ui.button("Peringkat", func() -> void: add_child(RanksSheet.new(account)), "plain", "trophy", 42))
	h.add_child(Ui.button("Cara main", func() -> void: add_child(rules_sheet()), "plain", "circle-help", 42))
	v.add_child(h)
	if Account.available():
		v.add_child(_account_button())
	var note := Ui.card(36, 22)
	note.add_child(Ui.centered(Ui.label("Dadu adil untuk semua. Kemenangan tidak bisa dibeli.", 32, Ui.INK, 500, true)))
	v.add_child(note)
	for item in v.get_children():
		if item is Button or item is HBoxContainer:
			item.custom_minimum_size.y = 116 if is_wide else 146
	_fit()
	resized.connect(_fit)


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
