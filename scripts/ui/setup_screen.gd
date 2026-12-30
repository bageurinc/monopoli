class_name SetupScreen
extends Control

signal start_pressed(setup: Array, round_limit: int, game_mode: String, map_id: String, frequency: int, missions: bool)
signal back_pressed
signal preview_requested(mode_id: String, map_id: String, pick: Callable)

var map_id := Board.MODERN

const BOT_NAMES: Array[String] = ["Bot Sari", "Bot Bima", "Bot Laras", "Bot Raka"]
const LIMITS := {
	Board.QUICK: {12: "Singkat", 20: "Sedang", 0: "Sampai tuntas"},
	Board.CLASSIC: {15: "Singkat", 25: "Sedang", 0: "Sampai tuntas"},
}
const MODE_TEXT := {
	Board.QUICK: ["Cepat", "zap", "Rebut kota lawan. Kuasai 3 warna atau satu sisi papan untuk langsung menang."],
	Board.CLASSIC: ["Klasik", "scroll-text", "Lelang, tawar-menawar, dan gadai. Pemain terkaya yang menang."],
}

var mode: Array[String] = ["human", "bot", "bot", "off"]
var names: Array[String] = ["Pemain 1", "Pemain 2", "Pemain 3", "Pemain 4"]
var talents: Array[int] = [0, 0, 0, 0]
var chars: Array[int] = [0, 1, 2, 3]
var game_mode := Board.QUICK
var limit := 20
var frequency := 2
var missions := true
var _list: VBoxContainer
var _footer := Ui.row(18)
var _m: MarginContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.12, 0.07, 0.4)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var m := MarginContainer.new()
	_m = m
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var safe := Ui.safe_margins(self)
	m.add_theme_constant_override("margin_top", 36 + int(safe.top))
	m.add_theme_constant_override("margin_bottom", 36 + int(safe.bottom))
	add_child(m)
	var sheet := Ui.card(56, 36)
	sheet.size_flags_vertical = SIZE_SHRINK_CENTER
	m.add_child(sheet)
	_list = Ui.fitted(sheet, _footer, 18)
	_rebuild()
	_fit()
	resized.connect(_fit)


func _fit() -> void:
	var side := maxi(36, int((get_viewport_rect().size.x - 1060) / 2))
	_m.add_theme_constant_override("margin_left", side)
	_m.add_theme_constant_override("margin_right", side)


func _choose_map() -> void:
	preview_requested.emit(game_mode, map_id, func(id: String) -> void:
		map_id = id
		_rebuild())


static func description(mode_id: String, map_name: String) -> String:
	if mode_id == Board.QUICK and map_name == Board.KINGDOM:
		return "Kuasai 3 warna atau semua kerajaan di antara dua gerbang. Kerajaan yang digadai tidak dihitung."
	return MODE_TEXT[mode_id][2]


func _rebuild() -> void:
	for c in _list.get_children() + _footer.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	_list.add_child(Ui.label("Siapa yang main?", 72, Ui.INK, 800))
	_list.add_child(Ui.button("Pilih peta • " + Board.MAP_NAMES[map_id], _choose_map, "dark", "map"))
	_list.add_child(Ui.label("Teman bergantian memakai perangkat ini. Ketuk ikon untuk mengganti karakter.", 34, Ui.INK_SOFT, 500, true))
	for i in 4:
		_list.add_child(_player_row(i))
	_list.add_child(Ui.label("Mode dan lama permainan", 44, Ui.INK, 800))
	_list.add_child(mode_row(game_mode, func(x: String) -> void:
		limit = same_limit(game_mode, x, limit)
		game_mode = x
		_rebuild()))
	_list.add_child(Ui.label(description(game_mode, map_id), 31, Ui.INK_SOFT, 500, true))
	var h := Ui.row(18)
	for l: int in LIMITS[game_mode]:
		var text: String = LIMITS[game_mode][l] + ("\n%d putaran" % l if l else "\ntanpa batas")
		var b := Ui.button(text, func() -> void:
			limit = l
			_rebuild(), "dark" if limit == l else "plain", "", 32)
		b.size_flags_stretch_ratio = 1.0 if l else 1.25
		h.add_child(b)
	_list.add_child(h)
	_list.add_child(frequency_row(frequency, func(x: int) -> void:
		frequency = x
		_rebuild()))
	_list.add_child(mission_toggle(missions, func() -> void:
		missions = not missions
		_rebuild()))
	var ready_count := mode.filter(func(x: String) -> bool: return x != "off").size()
	var back := Ui.button("Kembali", func() -> void: back_pressed.emit(), "plain")
	back.size_flags_stretch_ratio = 0.5
	_footer.add_child(back)
	var go := Ui.button("Mulai main" if ready_count > 1 else "Minimal 2 pemain", _start, "primary", "play", 44)
	go.disabled = ready_count < 2
	_footer.add_child(go)


static func mission_toggle(enabled: bool, toggle: Callable) -> Button:
	return Ui.button("Misi rahasia • " + ("Aktif" if enabled else "Mati"), toggle, "dark" if enabled else "plain", "scroll-text", 34)


static func frequency_row(now: int, pick: Callable) -> Control:
	var v := Ui.col(12)
	v.add_child(Ui.label("Frekuensi bencana dan peristiwa", 38, Ui.INK, 700))
	var h := Ui.row(12)
	for i in Board.FREQUENCIES.size():
		h.add_child(Ui.button(Board.FREQUENCIES[i], pick.bind(i), "dark" if now == i else "plain", "", 32))
	v.add_child(h)
	v.add_child(Ui.label(["Semua peristiwa global dimatikan.", "Peluang 25% dengan jeda satu putaran.", "Peluang 50% dengan jeda satu putaran.", "Setiap putaran mulai putaran ke-3, kecuali putaran terakhir."][now], 30, Ui.INK_SOFT, 500, true))
	return v


static func mode_row(now: String, pick: Callable) -> Control:
	var h := Ui.row(18)
	for x in Board.MODES:
		h.add_child(Ui.button(MODE_TEXT[x][0], pick.bind(x), "dark" if x == now else "plain", MODE_TEXT[x][1], 40))
	return h


## Pilihan lama permainan yang setara di mode lain.
static func same_limit(from: String, to: String, l: int) -> int:
	return LIMITS[to].keys()[LIMITS[from].keys().find(l)]


## Lembar pilihan karakter. taken: karakter yang sudah dipakai pemain lain.
static func character_sheet(now: int, taken: Array[int], color: Color, with_perk: bool, pick: Callable, royal := false) -> Sheet:
	var s := Sheet.new("Pilih karakter", "users", Ui.PURPLE, Color.WHITE)
	s.body.add_child(Ui.label("Semua karakter gratis dan terbuka sejak awal." + ("" if with_perk else " Di mode Klasik kemampuannya tidak dipakai."), 32, Ui.INK_SOFT, 500, true))
	for id in Characters.LIST.size():
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size.y = 136
		b.disabled = id in taken
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, Ui.box(Ui.SAND, 28, 0, 6, Ui.ORANGE if id == now else Ui.SAND))
		var r := Ui.character_row(id, color, true, royal)
		r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 22)
		r.modulate.a = 0.4 if id in taken else 1.0
		b.add_child(r)
		b.pressed.connect(func() -> void:
			s.close()
			pick.call(id))
		s.body.add_child(b)
	return s


static func talent_sheet(now: int, pick: Callable) -> Sheet:
	var s := Sheet.new("Pohon talent", "zap", Ui.MANGO)
	fill_talents(s.body, now, func(id: int) -> void:
		s.close()
		pick.call(id))
	return s


static func fill_talents(target: VBoxContainer, now: int, pick: Callable) -> void:
	target.add_child(Ui.label("Pilih satu sebelum mulai. Semua jalur terbuka sejak level 1. Bantuan bank otomatis, paling banyak senilai transaksi. Angka dalam juta atau emas.", 32, Ui.INK_SOFT, 500, true))
	var triggers := ["Saat terkena sewa tanpa kartu pelindung", "Saat melewati Mulai", "Setelah membangun dengan biaya"]
	for branch in RintisGame.TALENTS.size():
		var box := Ui.panel(Ui.SAND, 28, 22)
		var col := Ui.col(12)
		box.add_child(col)
		col.add_child(Ui.label(RintisGame.TALENTS[branch], 40, Ui.INK, 700))
		col.add_child(Ui.label(triggers[branch], 31, Ui.INK_SOFT, 500, true))
		var row := Ui.row(12)
		for variant in 2:
			var id := branch * 2 + variant
			var label := "I · 1 × 10" if variant == 0 else "II · 2 × 6"
			row.add_child(Ui.button(label, pick.bind(id), "primary" if now == id else "white", "", 32))
		col.add_child(row)
		target.add_child(box)


func _pick_talent(i: int) -> void:
	add_child(talent_sheet(talents[i], func(id: int) -> void:
		talents[i] = id
		_rebuild()))


func _pick_character(i: int) -> void:
	var taken: Array[int] = []
	for k in 4:
		if k != i and mode[k] == "human":
			taken.append(chars[k])
	add_child(character_sheet(chars[i], taken, Ui.PLAYER_COLORS[i], game_mode == Board.QUICK, func(id: int) -> void:
		# Bot atau kursi kosong mengalah dan mengambil karakter yang ditinggalkan.
		var other := chars.find(id)
		if other >= 0:
			chars[other] = chars[i]
		chars[i] = id
		_rebuild(), map_id == Board.KINGDOM))


func _player_row(i: int) -> Control:
	var off := mode[i] == "off"
	var p := Ui.panel(Color(Ui.SAND, 0.5) if off else Ui.SAND, 36, 16)
	var h := Ui.row(24)
	p.add_child(h)
	var face := Ui.round_button(Ui.char_icon(chars[i], map_id == Board.KINGDOM), Color(Ui.PLAYER_COLORS[i], 0.35 if off else 1.0), 112, _pick_character.bind(i))
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	face.disabled = off
	h.add_child(face)
	var info := Ui.col(4)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(info)
	if mode[i] == "human":
		var e := Ui.line_edit(names[i])
		e.text_changed.connect(func(t: String) -> void: names[i] = t)
		info.add_child(e)
	else:
		var l := Ui.label("Kosong" if off else BOT_NAMES[i], 40, Ui.INK_SOFT if off else Ui.INK, 800)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		info.add_child(l)
	if not off:
		var perk: String = ": " + Characters.appearance(chars[i], map_id == Board.KINGDOM).text if game_mode == Board.QUICK else ""
		info.add_child(Ui.label(Characters.appearance(chars[i], map_id == Board.KINGDOM).name + perk, 27, Ui.INK_SOFT, 500, true))
		var talent_button := Ui.button(RintisGame.talent_name(talents[i]), _pick_talent.bind(i), "white", "zap", 29)
		talent_button.custom_minimum_size.y = 76
		info.add_child(talent_button)
	var next: String = {"human": "bot", "bot": "off", "off": "human"}[mode[i]]
	var b := Ui.button({"human": "Orang", "bot": "Bot", "off": "Tambah"}[mode[i]], func() -> void:
		mode[i] = next
		_rebuild(), "dark" if mode[i] == "human" else "primary" if off else "warm", {"human": "user", "bot": "bot", "off": "plus"}[mode[i]], 34)
	b.size_flags_horizontal = SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(230, 100)
	h.add_child(b)
	return p


func _start() -> void:
	var setup := []
	# Token pemain mengikuti nomor barisnya supaya warna sesuai pilihan.
	for i in 4:
		if mode[i] != "off":
			var n := BOT_NAMES[i] if mode[i] == "bot" else names[i].strip_edges()
			setup.append({"name": n if n != "" else "Pemain %d" % (i + 1), "bot": mode[i] == "bot", "token": i, "char": chars[i], "talent": talents[i]})
	start_pressed.emit(setup, limit, game_mode, map_id, frequency, missions)
