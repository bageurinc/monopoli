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
	var v := Ui.col(24)
	m.add_child(v)
	var title := Ui.outlined("Petak\nRintis", 170 if is_wide else 210, Color.WHITE, Ui.CORAL)
	title.add_theme_constant_override("line_spacing", -60)
	v.add_child(title)
	var ribbon := Ui.card(40, 18)
	var rs := ribbon.get_theme_stylebox("panel") as StyleBoxFlat
	rs.bg_color = Ui.MANGO
	rs.content_margin_left = 44
	rs.content_margin_right = 44
	ribbon.size_flags_horizontal = SIZE_SHRINK_CENTER
	ribbon.add_child(Ui.label(SLOGAN, 50, Ui.INK, 700))
	v.add_child(ribbon)
	v.add_child(Ui.spacer())
	if has_save:
		v.add_child(Ui.button("Lanjutkan permainan", func() -> void: resume_pressed.emit(), "primary", "play", 46))
	if room_code != "":
		v.add_child(Ui.button("Kembali ke ruangan %s" % room_code, func() -> void: rejoin_pressed.emit(), "primary", "users", 42))
	v.add_child(Ui.button("Main baru", func() -> void: play_pressed.emit(), "dark" if has_save or room_code != "" else "primary", "dices", 46))
	v.add_child(Ui.button("Main online", func() -> void: online_pressed.emit(), "warm", "users", 46))
	v.add_child(Ui.button("Cara main", func() -> void: add_child(rules_sheet()), "plain", "circle-help", 46))
	if Account.available():
		v.add_child(_account_button())
	var note := Ui.card(36, 22)
	note.add_child(Ui.centered(Ui.label("Dadu adil untuk semua. Kemenangan tidak bisa dibeli.", 32, Ui.INK, 500, true)))
	v.add_child(note)
	_fit()
	resized.connect(_fit)


func _account_button() -> Button:
	if account.signed_in():
		return Ui.button("%s, keluar dari akun" % account.display_name, account.sign_out, "plain", "user", 40)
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
		["trophy", "Tujuan", "Jadi pemain terkaya saat putaran habis, atau pemain terakhir yang bertahan."],
		["dices", "Jalan", "Lempar dua dadu. Dadu kembar berarti jalan lagi, tetapi tiga kali kembar langsung ke Ruang Server. Lewat Mulai dapat 200 jt."],
		["banknote", "Kota", "Berhenti di kota kosong? Beli, atau lepas ke lelang. Lawan yang berhenti di kotamu membayar sewa."],
		["house", "Bangun", "Punya 2 dari 3 kota sewarna sudah boleh membangun: Garasi, Kantor, Kampus, lalu Unicorn. Maksimal satu tingkat per kota tiap giliran."],
		["cable", "Jaringan", "Kabel Laut, Satelit, dan Menara 5G makin mahal sewanya bila dimiliki bersama."],
		["handshake", "Tawar", "Ketuk kota lawan untuk menawar. Satu tawaran per giliran, dan pemilik bebas menolak."],
		["server", "Ruang Server", "Keluar dengan membayar 50 jt, Kartu Cadangan, atau dadu kembar. Setelah 3 giliran keluar gratis."],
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
