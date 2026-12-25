class_name RanksSheet
extends AccountSheet
## Peringkat pemain online bulan ini dan sepanjang masa.

const PERIODS := {"bulan": "Bulan ini", "semua": "Sepanjang masa"}

var _period := "bulan"
var _asked := 0


func _init(p_account: Account) -> void:
	super(p_account, "Peringkat", "trophy", Ui.MANGO, Ui.INK)


func _ready() -> void:
	super()
	_load()


func _load() -> void:
	_asked += 1
	var asked := _asked
	var d: Dictionary = await load_data("/api/ranks?period=" + _period, _load)
	if d.is_empty() or asked != _asked:
		return
	var h := Ui.row(18)
	for p: String in PERIODS:
		h.add_child(Ui.button(PERIODS[p], func() -> void:
			if p != _period:
				_period = p
				_load(), "dark" if p == _period else "plain", "", 36))
	body.add_child(h)
	if d.rows.is_empty():
		body.add_child(Ui.label("Belum ada yang mendapat poin%s. Jadilah yang pertama." % (" bulan ini" if _period == "bulan" else ""), 34, Ui.INK, 600, true))
	var shown := false
	for r: Dictionary in d.rows:
		shown = shown or r.me
		body.add_child(_rank_row(r, r.me))
	if not shown and d.me is Dictionary and d.me.points > 0:
		body.add_child(_rank_row(d.me, true))
	body.add_child(Ui.label("Poin didapat dari permainan online melawan pemain lain yang juga masuk dengan Google: 10 untuk tiap lawan yang kamu kalahkan, 3 untuk tiap lawan yang mengalahkanmu. Bot dan tamu tidak dihitung. Melawan orang yang sama, 5 permainan per hari yang mendapat poin.", 29, Ui.INK_SOFT, 500, true))


static func _rank_row(r: Dictionary, me: bool) -> Control:
	var p := Ui.panel(Ui.MANGO if me else Ui.SAND, 28, 16)
	var h := Ui.row(20)
	p.add_child(h)
	var place := Ui.centered(Ui.label(str(r.place), 44, Ui.INK, 700))
	place.custom_minimum_size.x = 84
	place.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(place)
	var c := Ui.col(-4)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.add_child(Ui.label(r.name + (" (kamu)" if me else ""), 38, Ui.INK, 700, true))
	c.add_child(Ui.label("%d menang dari %d" % [r.wins, r.games], 28, Ui.INK if me else Ui.INK_SOFT, 500))
	h.add_child(c)
	var n := Ui.label("%d poin" % r.points, 38, Ui.INK, 700)
	n.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(n)
	return p
