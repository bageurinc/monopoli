class_name RintisGame
extends RefCounted
## Mesin aturan Petak Rintis. Tidak bergantung pada tampilan. Server mode online
## memakai padanannya, cloudflare/rules.js; setiap perubahan aturan di sini harus
## diikuti di sana, dan tests/parity.gd memastikan keduanya sama persis.
## Semua perubahan lewat apply(aksi); manusia dan bot memakai jalur yang sama.

enum Phase { ROLL, BUY, AUCTION, DEBT, MANAGE, TRADE, OVER }

const START_CASH := 1000
## Pemain yang jalan belakangan mendapat modal lebih, karena jalan duluan
## terbukti menguntungkan di simulasi (lihat tests/simulate.gd).
const SEAT_BONUS := 50
const AUCTION_STEP := 10
const MAX_SERVER_TURNS := 3

var rng: FairRandom
var players: Array[Dictionary] = []
var tiles: Array[Dictionary] = []
var decks := {}
var phase: Phase = Phase.ROLL
var current := 0
var round_no := 1
var round_limit := 0  ## 0 = tanpa batas
var doubles := 0
var can_reroll := false
var built_this_turn: Array[int] = []
var trade_used := false
var auction := {}
var trade := {}
var payments: Array[Dictionary] = []
var rolls: Array[Dictionary] = []
var winner := -1
var end_reason := ""
## Kejadian untuk dianimasikan tampilan; diambil dengan take_events().
var events: Array[Dictionary] = []


## setup: [{name, bot}], urutan main diacak dengan sumber acak yang sama.
func start(setup: Array, p_round_limit := 0, p_seed := "") -> void:
	rng = FairRandom.new(p_seed)
	round_limit = p_round_limit
	players.clear()
	for idx in rng.shuffled(setup.size()):
		players.append({
			"name": setup[idx].name, "bot": setup[idx].bot, "token": setup[idx].get("token", idx),
			"cash": START_CASH + SEAT_BONUS * players.size(), "pos": 0, "server": -1, "passes": 0, "out": false,
		})
	tiles.clear()
	for i in Board.SIZE:
		tiles.append({"owner": -1, "level": 0, "pawned": false})
	for deck: String in Board.DECKS:
		decks[deck] = {"order": rng.shuffled(Board.DECKS[deck].size()), "next": 0}
	_emit({"t": "turn", "p": 0})


func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out


## Pemain yang harus memutuskan sekarang.
func actor() -> int:
	match phase:
		Phase.DEBT: return payments[0].from
		Phase.AUCTION: return auction.turn
		Phase.TRADE: return trade.to
	return current


func alive() -> Array[int]:
	var out: Array[int] = []
	for i in players.size():
		if not players[i].out:
			out.append(i)
	return out


# --- Aksi ------------------------------------------------------------------

## Menjalankan aksi milik actor(). Mengembalikan false bila tidak sah.
func apply(a: Dictionary) -> bool:
	match a.get("do", ""):
		"roll": return _roll()
		"pay_server": return _leave_server(false)
		"use_pass": return _leave_server(true)
		"buy": return _buy()
		"decline": return _start_auction()
		"bid": return _bid(a.amount)
		"pass_bid": return _pass_bid()
		"build": return _build(a.tile)
		"sell_level": return _sell_level(a.tile)
		"pawn": return _pawn(a.tile)
		"redeem": return _redeem(a.tile)
		"settle": return _settle()
		"offer": return _offer(a.tile, a.amount)
		"accept": return _answer_offer(true)
		"reject": return _answer_offer(false)
		"end_turn": return _end_turn()
	return false


func can_build(p: int, i: int) -> bool:
	return build_block_reason(p, i) == ""


## Alasan tidak bisa membangun, "" bila boleh.
func build_block_reason(p: int, i: int) -> String:
	var t := tiles[i]
	if Board.TILES[i].kind != Board.Kind.CITY or t.owner != p:
		return "Bukan kota milikmu"
	if t.pawned:
		return "Kota sedang digadai"
	if t.level >= Board.MAX_LEVEL:
		return "Sudah Unicorn"
	if cluster_count(p, Board.TILES[i].cluster) < 2:
		return "Butuh 2 kota di kluster ini"
	if p != current or phase not in [Phase.ROLL, Phase.MANAGE]:
		return "Tunggu giliranmu"
	if i in built_this_turn:
		return "Maksimal 1 tingkat per giliran"
	if players[p].cash < Board.build_cost(i):
		return "Uang belum cukup"
	return ""


func can_offer(p: int, i: int) -> bool:
	var t := tiles[i]
	return (phase in [Phase.ROLL, Phase.MANAGE] and p == current and not trade_used
		and t.owner >= 0 and t.owner != p and t.level == 0 and players[p].cash >= 10)


func _roll() -> bool:
	if phase != Phase.ROLL:
		return false
	var d1 := rng.die()
	var d2 := rng.die()
	var pl := players[current]
	rolls.append({"p": current, "d1": d1, "d2": d2, "round": round_no})
	_emit({"t": "roll", "p": current, "d1": d1, "d2": d2})
	var is_double := d1 == d2
	can_reroll = false
	if pl.server >= 0:
		pl.server += 1
		if not is_double and pl.server < MAX_SERVER_TURNS:
			_log("%s masih memulihkan server" % pl.name)
			phase = Phase.MANAGE
			return true
		pl.server = -1
		_log("%s keluar dari Ruang Server" % pl.name)
	elif is_double:
		doubles += 1
		if doubles == 3:
			_log("Tiga kali dadu kembar, server %s kelebihan beban" % pl.name)
			_send_to_server(current)
			phase = Phase.MANAGE
			return true
		can_reroll = true
	_move_by(current, d1 + d2)
	_land()
	return true


func _leave_server(with_pass: bool) -> bool:
	var pl := players[current]
	if phase != Phase.ROLL or pl.server < 0:
		return false
	if with_pass:
		if pl.passes < 1:
			return false
		pl.passes -= 1
	else:
		if pl.cash < Board.SERVER_FEE:
			return false
		_cash(current, -1, Board.SERVER_FEE)
	pl.server = -1
	_log("%s keluar dari Ruang Server" % pl.name)
	return true


func _buy() -> bool:
	var i: int = players[current].pos
	if phase != Phase.BUY or players[current].cash < Board.price(i):
		return false
	_cash(current, -1, Board.price(i))
	_give_tile(i, current)
	_continue()
	return true


func _start_auction() -> bool:
	if phase != Phase.BUY:
		return false
	var order: Array[int] = []
	for k in players.size():
		var p := (current + 1 + k) % players.size()
		if not players[p].out:
			order.append(p)
	auction = {"tile": players[current].pos, "bid": 0, "leader": -1, "active": order, "turn": order[0]}
	phase = Phase.AUCTION
	_emit({"t": "auction", "tile": auction.tile})
	_skip_broke_bidders()
	return true


func min_bid() -> int:
	return auction.bid + AUCTION_STEP


func _bid(amount: int) -> bool:
	if phase != Phase.AUCTION or amount < min_bid() or amount > players[auction.turn].cash:
		return false
	auction.bid = amount
	auction.leader = auction.turn
	_emit({"t": "bid", "p": auction.turn, "amount": amount})
	_advance_auction(false)
	return true


func _pass_bid() -> bool:
	if phase != Phase.AUCTION:
		return false
	_emit({"t": "bid", "p": auction.turn, "amount": 0})
	_advance_auction(true)
	return true


func _advance_auction(remove: bool) -> void:
	var active: Array = auction.active
	var idx := active.find(auction.turn)
	if remove:
		active.remove_at(idx)
	else:
		idx += 1
	if not active.is_empty():
		auction.turn = active[idx % active.size()]
	_skip_broke_bidders()


## Mengeluarkan penawar yang uangnya tidak cukup, lalu menutup lelang bila selesai.
func _skip_broke_bidders() -> void:
	var active: Array = auction.active
	while not active.is_empty():
		if active.size() == 1 and auction.leader == active[0]:
			break
		if auction.turn != auction.leader and players[auction.turn].cash < min_bid():
			var idx := active.find(auction.turn)
			active.remove_at(idx)
			if not active.is_empty():
				auction.turn = active[idx % active.size()]
			continue
		return
	if auction.leader >= 0:
		_cash(auction.leader, -1, auction.bid)
		_give_tile(auction.tile, auction.leader)
	else:
		_log("Lelang %s sepi peminat" % Board.TILES[auction.tile].name)
	auction = {}
	_continue()


func _build(i: int) -> bool:
	if not can_build(current, i):
		return false
	_cash(current, -1, Board.build_cost(i))
	tiles[i].level += 1
	built_this_turn.append(i)
	_emit({"t": "build", "p": current, "tile": i, "level": tiles[i].level})
	_log("%s membangun %s di %s" % [players[current].name, Board.LEVEL_NAMES[tiles[i].level], Board.TILES[i].name])
	return true


func can_manage(p: int) -> bool:
	return p == actor() and phase in [Phase.ROLL, Phase.BUY, Phase.MANAGE, Phase.DEBT]


func _sell_level(i: int) -> bool:
	var p := actor()
	if not can_manage(p) or tiles[i].owner != p or tiles[i].level < 1:
		return false
	tiles[i].level -= 1
	_cash(-1, p, Board.build_cost(i) / 2)
	_emit({"t": "build", "p": p, "tile": i, "level": tiles[i].level})
	return true


func _pawn(i: int) -> bool:
	var p := actor()
	if not can_manage(p) or tiles[i].owner != p or tiles[i].level > 0 or tiles[i].pawned:
		return false
	tiles[i].pawned = true
	_cash(-1, p, Board.pawn_value(i))
	_emit({"t": "own", "tile": i})
	return true


func _redeem(i: int) -> bool:
	var p := actor()
	if not can_manage(p) or phase == Phase.DEBT or tiles[i].owner != p or not tiles[i].pawned:
		return false
	if players[p].cash < Board.redeem_cost(i):
		return false
	tiles[i].pawned = false
	_cash(p, -1, Board.redeem_cost(i))
	_emit({"t": "own", "tile": i})
	return true


func _settle() -> bool:
	if phase != Phase.DEBT or players[payments[0].from].cash < payments[0].amount:
		return false
	_process_payments()
	return true


func _offer(i: int, amount: int) -> bool:
	if not can_offer(current, i) or amount < 1 or amount > players[current].cash:
		return false
	trade_used = true
	trade = {"from": current, "to": tiles[i].owner, "tile": i, "amount": amount, "back": phase}
	phase = Phase.TRADE
	_emit({"t": "offer", "p": current, "tile": i, "amount": amount})
	return true


func _answer_offer(yes: bool) -> bool:
	if phase != Phase.TRADE:
		return false
	var tr := trade
	trade = {}
	phase = tr.back
	if yes:
		_cash(tr.from, tr.to, tr.amount)
		_give_tile(tr.tile, tr.from)
	else:
		_log("%s menolak tawaran" % players[tr.to].name)
	_emit({"t": "answer", "yes": yes, "p": tr.to})
	return true


func _end_turn() -> bool:
	if phase != Phase.MANAGE:
		return false
	_next_turn()
	return true


# --- Alur giliran ----------------------------------------------------------

func _next_turn() -> void:
	doubles = 0
	can_reroll = false
	trade_used = false
	built_this_turn.clear()
	var n := current
	while true:
		n += 1
		if n >= players.size():
			n = 0
			if round_limit > 0 and round_no >= round_limit:
				_finish_by_wealth()
				return
			round_no += 1
		if not players[n].out:
			break
	current = n
	phase = Phase.ROLL
	_emit({"t": "turn", "p": current})


func _continue() -> void:
	if phase == Phase.OVER:
		return
	if players[current].out:
		_next_turn()
	elif can_reroll:
		phase = Phase.ROLL
	else:
		phase = Phase.MANAGE


func _move_by(p: int, steps: int) -> void:
	var from: int = players[p].pos
	players[p].pos = posmod(from + steps, Board.SIZE)
	_emit({"t": "move", "p": p, "from": from, "steps": steps})
	if steps > 0 and from + steps >= Board.SIZE:
		_cash(-1, p, Board.START_BONUS)
		_log("%s melewati Mulai, dapat %s" % [players[p].name, money(Board.START_BONUS)])


func _send_to_server(p: int) -> void:
	players[p].pos = Board.SERVER_POS
	players[p].server = 0
	can_reroll = false
	_emit({"t": "server", "p": p})


func _land() -> void:
	var i: int = players[current].pos
	var def := Board.TILES[i]
	match def.kind:
		Board.Kind.CITY, Board.Kind.NET:
			var o: int = tiles[i].owner
			if o < 0:
				phase = Phase.BUY
				return
			if o != current and not tiles[i].pawned:
				_owe(current, o, rent(i), "Sewa %s" % def.name)
		Board.Kind.FEE:
			_owe(current, -1, def.fee, def.name)
		Board.Kind.HACKED:
			_log("%s kena retas" % players[current].name)
			_send_to_server(current)
		Board.Kind.CARD:
			if _draw_card(def.deck):
				return
	_process_payments()


## true bila kartu memindahkan pemain dan petak baru sudah diproses.
func _draw_card(deck: String) -> bool:
	var d: Dictionary = decks[deck]
	if d.next >= d.order.size():
		d.order = rng.shuffled(d.order.size())
		d.next = 0
	var card: Dictionary = Board.DECKS[deck][d.order[d.next]]
	d.next += 1
	_emit({"t": "card", "p": current, "deck": deck, "text": card.text})
	if card.has("cash"):
		if card.cash > 0:
			_cash(-1, current, card.cash)
		else:
			_owe(current, -1, -card.cash, "Kartu")
	elif card.has("each"):
		for p in alive():
			if p == current:
				continue
			if card.each > 0:
				_owe(p, current, card.each, "Patungan")
			else:
				_owe(current, p, -card.each, "Traktiran")
	elif card.has("per_level"):
		var levels := 0
		for t in tiles:
			if t.owner == current:
				levels += t.level
		if levels > 0:
			_owe(current, -1, levels * card.per_level, "Perawatan")
	elif card.has("pass"):
		players[current].passes += 1
	elif card.has("server"):
		_send_to_server(current)
	else:
		var steps: int = card.get("move", 0)
		if card.has("goto"):
			steps = posmod(card.goto - players[current].pos, Board.SIZE)
		_move_by(current, steps)
		_land()
		return true
	return false


# --- Uang ------------------------------------------------------------------

func rent(i: int) -> int:
	var t := tiles[i]
	var def := Board.TILES[i]
	if t.owner < 0 or t.pawned:
		return 0
	if def.kind == Board.Kind.NET:
		var n := 0
		for k in Board.SIZE:
			if Board.TILES[k].kind == Board.Kind.NET and tiles[k].owner == t.owner:
				n += 1
		return Board.NET_RENT[n]
	var r := Board.city_rent(i, t.level)
	# Kluster lengkap: sewa lahan kosong dua kali lipat.
	if t.level == 0 and cluster_count(t.owner, def.cluster) == 3:
		r *= 2
	return r


func cluster_count(p: int, cluster: int) -> int:
	var n := 0
	for i in Board.cluster_tiles(cluster):
		if tiles[i].owner == p:
			n += 1
	return n


func net_worth(p: int) -> int:
	if players[p].out:
		return 0
	var w: int = players[p].cash
	for i in Board.SIZE:
		if tiles[i].owner == p:
			w += Board.pawn_value(i) if tiles[i].pawned else Board.price(i)
			w += tiles[i].level * Board.build_cost(i)
	return w


## Uang tunai maksimal bila semua aset dijual/digadai.
func raisable(p: int) -> int:
	var w: int = players[p].cash
	for i in Board.SIZE:
		if tiles[i].owner == p:
			w += tiles[i].level * (Board.build_cost(i) / 2)
			if not tiles[i].pawned:
				w += Board.pawn_value(i)
	return w


func _owe(from: int, to: int, amount: int, why: String) -> void:
	payments.append({"from": from, "to": to, "amount": amount, "why": why})


func _process_payments() -> void:
	while not payments.is_empty():
		var pay := payments[0]
		if players[pay.from].cash >= pay.amount:
			payments.pop_front()
			_cash(pay.from, pay.to, pay.amount)
			_log("%s: %s bayar %s" % [pay.why, players[pay.from].name, money(pay.amount)])
		elif raisable(pay.from) < pay.amount:
			payments.pop_front()
			_bankrupt(pay.from, pay.to)
			if phase == Phase.OVER:
				return
		else:
			if phase != Phase.DEBT:
				_emit({"t": "debt", "p": pay.from, "amount": pay.amount})
			phase = Phase.DEBT
			return
	_continue()


func _bankrupt(p: int, creditor: int) -> void:
	for i in Board.SIZE:
		if tiles[i].owner != p:
			continue
		if tiles[i].level > 0:
			players[p].cash += tiles[i].level * (Board.build_cost(i) / 2)
			tiles[i].level = 0
		tiles[i].owner = creditor
		if creditor < 0:
			tiles[i].pawned = false
		_emit({"t": "own", "tile": i})
	if creditor >= 0:
		players[creditor].passes += players[p].passes
	_cash(p, creditor, players[p].cash)
	players[p].passes = 0
	players[p].out = true
	payments = payments.filter(func(x: Dictionary) -> bool: return x.from != p and x.to != p)
	_emit({"t": "bankrupt", "p": p})
	_log("%s bangkrut" % players[p].name)
	var left := alive()
	if left.size() == 1:
		_finish(left[0], "Pemain terakhir yang bertahan")


func _finish_by_wealth() -> void:
	var order := ranking()
	_finish(order[0], "Kekayaan terbesar setelah %d putaran" % round_limit)


## Urutan pemain dari yang terkaya; seri ditentukan uang tunai.
func ranking() -> Array[int]:
	var order: Array[int] = []
	for i in players.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var wa := net_worth(a)
		var wb := net_worth(b)
		if wa != wb:
			return wa > wb
		if players[a].cash != players[b].cash:
			return players[a].cash > players[b].cash
		return a < b)
	return order


func _finish(p: int, reason: String) -> void:
	winner = p
	end_reason = reason
	payments.clear()
	phase = Phase.OVER
	_emit({"t": "over", "p": p})


func _give_tile(i: int, p: int) -> void:
	tiles[i].owner = p
	_emit({"t": "own", "tile": i})
	_log("%s memiliki %s" % [players[p].name, Board.TILES[i].name])


func _cash(from: int, to: int, amount: int) -> void:
	if amount <= 0:
		return
	if from >= 0:
		players[from].cash -= amount
	if to >= 0:
		players[to].cash += amount
	_emit({"t": "cash", "from": from, "to": to, "amount": amount})


func _log(text: String) -> void:
	_emit({"t": "log", "text": text})


func _emit(e: Dictionary) -> void:
	events.append(e)


static func money(v: int) -> String:
	var s := str(absi(v))
	if s.length() > 3:
		s = s.left(-3) + "." + s.right(3)
	return ("-" if v < 0 else "") + s + " jt"


# --- Simpan & muat ---------------------------------------------------------

const _SAVED: Array[String] = ["players", "tiles", "decks", "phase", "current", "round_no",
	"round_limit", "doubles", "can_reroll", "built_this_turn", "trade_used", "auction",
	"trade", "payments", "rolls", "winner", "end_reason"]


func to_dict() -> Dictionary:
	var d := {"v": 1, "seed": rng.seed_hex, "counter": rng.counter}
	for key in _SAVED:
		d[key] = get(key)
	return d.duplicate(true)


static func from_dict(d: Dictionary) -> RintisGame:
	if d.get("v", 0) != 1:
		return null
	var g := RintisGame.new()
	g.rng = FairRandom.new(d.seed) if d.seed != "" else FairRandom.hidden(d.commitment)
	g.rng.counter = d.counter
	for key in _SAVED:
		var cur: Variant = g.get(key)
		if cur is Array:
			(cur as Array).assign(d[key])
		else:
			g.set(key, d[key])
	return g
