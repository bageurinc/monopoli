class_name MenuScreen
extends Control

signal play_pressed
signal resume_pressed

var has_save := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(Ui.kawung())
	var sea := ColorRect.new()
	sea.color = Color("0a3239")
	sea.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sea.anchor_top = 0.5
	add_child(sea)
	var art := TextureRect.new()
	art.texture = preload("res://assets/art/skyline.svg")
	art.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	art.set_anchors_and_offsets_preset(PRESET_CENTER)
	art.anchor_left = 0.0
	art.anchor_right = 1.0
	art.anchor_top = 0.5
	art.anchor_bottom = 0.5
	art.offset_top = -520
	art.offset_bottom = 240
	art.offset_left = 0
	art.offset_right = 0
	add_child(art)

	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var safe := Ui.safe_margins(self)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 72)
	m.add_theme_constant_override("margin_top", 120 + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 72 + int(safe.bottom))
	add_child(m)
	var v := Ui.col(24)
	m.add_child(v)
	var title := Ui.centered(Ui.label("Petak Rintis", 148, Ui.CREAM, 800))
	v.add_child(title)
	v.add_child(Ui.centered(Ui.label("Generasi Teknologi Indonesia", 44, Ui.MANGO, 700)))
	v.add_child(Ui.spacer())
	if has_save:
		v.add_child(Ui.button("Lanjutkan permainan", func() -> void: resume_pressed.emit(), "primary", "play", 44))
	v.add_child(Ui.button("Main baru", func() -> void: play_pressed.emit(), "dark" if has_save else "primary", "dices", 44))
	v.add_child(Ui.button("Cara main", func() -> void: add_child(rules_sheet()), "dark", "circle-help", 44))
	var note := Ui.centered(Ui.label("Semua pemain memakai aturan dan peluang dadu yang sama. Tidak ada yang bisa membeli kemenangan.", 32, Color(Ui.CREAM, 0.8), 500, true))
	v.add_child(note)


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
		var b := Ui.badge(r[0], 84, Ui.TEAL, Ui.MANGO)
		b.size_flags_vertical = SIZE_SHRINK_BEGIN
		h.add_child(b)
		var c := Ui.col(4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_child(Ui.label(r[1], 38, Ui.INK, 800))
		c.add_child(Ui.label(r[2], 33, Ui.INK_SOFT, 500, true))
		h.add_child(c)
		s.body.add_child(h)
	return s
