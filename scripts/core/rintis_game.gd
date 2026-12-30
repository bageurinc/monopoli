class_name RintisGame
extends RefCounted
## Mesin aturan Petak Rintis. Tidak bergantung pada tampilan. Server mode online
## memakai padanannya, cloudflare/rules.js; setiap perubahan aturan di sini harus
## diikuti di sana, dan tests/parity.gd memastikan keduanya sama persis.
## Semua perubahan lewat apply(aksi); manusia dan bot memakai jalur yang sama.
##
## Klasik: lelang, tawar-menawar, dan membangun setelah punya 2 kota sekluster.
## Cepat: tanpa lelang petak kosong dan tawar-menawar. Kota lawan bisa diambil alih, boleh
## membangun di kota mana pun, karakter punya kemampuan, dan menguasai 3 warna
## atau satu sisi papan langsung menang. Sesekali datang tantangan yang menimpa
## semua pemain (Board.CHALLENGES).

enum Phase { ROLL, BUY, AUCTION, DEBT, MANAGE, TRADE, OVER, TAKEOVER }

const START_CASH := 1000
## Mode Cepat dimulai dengan uang lebih banyak supaya kota cepat terjual dan
## ambil alih terjangkau dalam sekitar 20 putaran.
const QUICK_START_CASH := 1500
## Pemain yang jalan belakangan mendapat modal lebih, karena jalan duluan
## terbukti menguntungkan di simulasi (lihat tests/simulate.gd).
const SEAT_BONUS := 50
const AUCTION_STEP := 10
const LOAN := 200
const LOAN_DUE := 220
const INSTALLMENT := 110
const AID := 100
const REWARD := 150
const MISSIONS := {"cities": 5, "buildings": 3, "cash": 2000, "safe": 3, "transport": 3}
const FINANCES := {"loan": 0, "borrowed": false, "aid": false, "rescue": false, "sale_round": 0}
const MAX_SERVER_TURNS := 3
## Peluang (persen) salah satu dadu pecah saat dikocok sehingga hanya 1 dadu yang keluar.
const BROKEN_DIE_ODDS := 15
## Harga ambil alih, kelipatan dari nilai kota beserta bangunannya.
const TAKEOVER_FACTOR := 2
const WIN_CLUSTERS := 3
## Tantangan paling cepat datang di putaran ini, dengan jeda minimal antar tantangan.
const CHALLENGE_FROM := 3
const CHALLENGE_GAP := 2

var board := Board.of(Board.CLASSIC)
var map_id: String:
	get: return board.map_id
var mode: String:
	get: return board.mode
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
## Kota yang baru disinggahi dan bisa ditawarkan untuk diambil alih, -1 bila tidak ada.
var takeover := -1
var missions := true
var frequency := 2  ## Indeks di Board.FREQUENCIES.
var closed_cluster := -1  ## Kelompok warna bebas sewa saat gunung meletus.
## Nomor tantangan di Board.CHALLENGES yang berlaku di putaran ini, -1 bila tidak ada.
var challenge := -1
var last_challenge := 0  ## putaran datangnya tantangan terakhir
var payments: Array[Dictionary] = []
var rolls: Array[Dictionary] = []
var winner := -1
var end_reason := ""
## Kejadian untuk dianimasikan tampilan; diambil dengan take_events().
var events: Array[Dictionary] = []


## setup: [{name, bot, token, char, talent}], urutan main diacak dengan sumber acak yang sama.
func start(setup: Array, p_round_limit := 0, p_seed := "", p_mode := Board.CLASSIC, p_map := Board.MODERN, p_frequency := 2, p_missions := true) -> void:
	assert(p_map in Board.MAP_NAMES)
	board = Board.of(p_mode, p_map)
	rng = FairRandom.new(p_seed)
	round_limit = p_round_limit
	frequency = p_frequency
	missions = p_missions
	players.clear()
	for idx in rng.shuffled(setup.size()):
		players.append({
			"name": setup[idx].name, "bot": setup[idx].bot, "token": setup[idx].get("token", idx),
			"char": setup[idx].get("char", idx),
			"talent": setup[idx].get("talent", 0), "uses": 0,
			"cash": (QUICK_START_CASH if quick() else START_CASH) + SEAT_BONUS * players.size(), "pos": 0, "server": -1, "hand": [], "out": false,
		})
	# Transportasi hanya ada di Klasik.
	var choices := MISSIONS.keys()
	if quick():
		choices.erase("transport")
	var order := FairRandom.new(rng.seed_hex + ":misi").shuffled(choices.size())
	for p in players.size():
		players[p].merge(FINANCES)
		if missions:
			players[p].quest = {"id": choices[order[p]], "done": false}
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


func quick() -> bool:
	return mode == Board.QUICK


## Uang setiap melewati Mulai, sebelum kemampuan karakter.
func start_bonus() -> int:
	return Board.QUICK_START_BONUS if quick() else Board.START_BONUS


## Persentase kemampuan karakter pemain p, 100 bila tidak berlaku.
func perk(p: int, what: String) -> int:
	return Characters.percent(players[p].char, what) if quick() else 100


## Persentase dari tantangan putaran ini untuk "rent" atau "build", 100 bila tidak ada.
func challenge_percent(what: String) -> int:
	return Board.CHALLENGES[challenge].get(what, 100) if challenge >= 0 else 100


func alive() -> Array[int]:
	var out: Array[int] = []
	for i in players.size():
		if not players[i].out:
			out.append(i)
	return out


# --- Aksi ------------------------------------------------------------------

## Menjalankan aksi milik actor(). Mengembalikan false bila tidak sah.
func apply(a: Dictionary) -> bool:
	if phase == Phase.OVER or not _act(a):
		return false
	_check_missions()
	if phase == Phase.DEBT and rescue_limit(actor()) < payments[0].amount:
		_process_payments()
	return true


func _act(a: Dictionary) -> bool:
	match a.get("do", ""):
		"roll": return _roll()
		"pay_server": return _leave_server(false)
		"use_pass": return _leave_server(true)
		"use_card":
			if not a.get("tile") is int or not a.get("card") is String:
				return false
			return _use_card(a.card, a.tile)
		"buy": return _buy()
		"decline": return _decline()
		"bid": return _bid(a.amount)
		"pass_bid": return _pass_bid()
		"build": return _build(a.tile)
		"sell_level": return _sell_level(a.tile)
		"pawn": return _pawn(a.tile)
		"redeem": return _redeem(a.tile)
		"settle": return _settle()
		"borrow", "repay", "aid": return _bank(a.do)
		"auction":
			if not a.get("tile") is int or not can_auction(actor(), a.tile):
				return false
			_start_auction(a.tile, actor())
			return true
		"offer": return _offer(a.tile, a.amount)
		"accept": return _answer_offer(true)
		"reject": return _answer_offer(false)
		"takeover": return _take_over()
		"skip_takeover": return _skip_takeover()
		"end_turn": return _end_turn()
	return false


func mission_progress(p: int) -> int:
	var pl := players[p]
	var q: Dictionary = pl.get("quest", {})
	if q.is_empty():
		return 0
	if q.done:
		return MISSIONS[q.id]
	match q.id:
		"cash": return maxi(0, pl.cash - pl.loan)
		"safe": return q.get("streak", 0)
	var count := 0
	for i in Board.SIZE:
		if not holds(p, i):
			continue
		match q.id:
			"cities": count += int(board.tiles[i].kind == Board.Kind.CITY)
			"buildings": count += int(tiles[i].level >= 3)
			"transport": count += int(board.tiles[i].kind == Board.Kind.NET)
	return count


func _check_missions() -> void:
	if not missions:
		return
	for p in alive():
		var q: Dictionary = players[p].get("quest", {})
		if not q.is_empty() and not q.done and mission_progress(p) >= MISSIONS[q.id]:
			q.done = true
			_log("%s menyelesaikan misi rahasia!" % players[p].name)
			_cash(-1, p, REWARD)


func _bank(action: String) -> bool:
	var p := actor()
	if not can_manage(p):
		return false
	var pl := players[p]
	match action:
		"aid":
			if phase != Phase.DEBT or pl.aid or pl.cash >= payments[0].amount:
				return false
			pl.aid = true
			_log("%s menerima bantuan darurat" % pl.name)
			_cash(-1, p, AID)
		"borrow":
			if pl.borrowed:
				return false
			pl.borrowed = true
			pl.loan = LOAN_DUE
			_log("%s meminjam dari bank" % pl.name)
			_cash(-1, p, LOAN)
		"repay":
			if phase == Phase.DEBT or pl.loan <= 0 or pl.cash < pl.loan:
				return false
			_pay_loan(p, pl.loan)
	return true


func _pay_loan(p: int, amount: int) -> void:
	players[p].loan -= amount
	_cash(p, -1, amount)
	_log("%s membayar pinjaman %s" % [players[p].name, currency(amount)])


func _rescue_card(p: int) -> void:
	var pl := players[p]
	if round_no < 3 or pl.rescue:
		return
	var order := ranking().filter(func(i: int) -> bool: return not players[i].out)
	if order.back() != p or net_worth(order[0]) - net_worth(p) < 200 or rng.next_int(4) != 0:
		return
	pl.rescue = true
	_emit({"t": "card", "p": p, "deck": "rescue", "text": "Dana pemulihan untuk mengejar ketertinggalan. Terima %s." % currency(REWARD)})
	_cash(-1, p, REWARD)


func can_use_card(card: String, i: int) -> bool:
	var pl := players[current]
	if phase != Phase.ROLL or pl.server >= 0 or card not in pl.hand or i < 0 or i >= Board.SIZE:
		return false
	if card == "travel":
		return board.tiles[i].kind == Board.Kind.CITY and i != pl.pos
	return card in ["free", "half"] and build_block_reason(current, i, card) == ""


func _use_card(card: String, i: int) -> bool:
	if not can_use_card(card, i):
		return false
	players[current].hand.erase(card)
	_emit({"t": "used", "p": current, "card": card})
	if card == "travel":
		can_reroll = false
		_move_by(current, posmod(i - players[current].pos, Board.SIZE))
		_land()
		return true
	return _build(i, card)


func _protect(p: int, card: String) -> bool:
	var hand: Array = players[p].hand
	if card == "shield" and card not in hand and "insurance" in hand:
		hand[hand.find("insurance")] = "shield"
	elif card in hand:
		hand.erase(card)
	else:
		return false
	_emit({"t": "used", "p": p, "card": card})
	return true


func can_build(p: int, i: int) -> bool:
	return build_block_reason(p, i) == ""


## Alasan tidak bisa membangun, "" bila boleh.
func build_block_reason(p: int, i: int, card := "") -> String:
	var t := tiles[i]
	if board.tiles[i].kind != Board.Kind.CITY or t.owner != p:
		return "Bukan kerajaan milikmu" if board.royal else "Bukan kota milikmu"
	if t.pawned:
		return "Kerajaan sedang digadai" if board.royal else "Kota sedang digadai"
	if t.level >= Board.MAX_LEVEL:
		return board.levels[Board.MAX_LEVEL] + " sudah berdiri"
	if not quick() and cluster_count(p, board.tiles[i].cluster) < 2:
		return "Butuh 2 kerajaan sewarna" if board.royal else "Butuh 2 kota sewarna"
	if p != current or phase not in [Phase.ROLL, Phase.MANAGE]:
		return "Tunggu giliranmu"
	if challenge >= 0 and Board.CHALLENGES[challenge].has("no_build"):
		return "Izin dipersulit putaran ini"
	if i in built_this_turn or (quick() and not built_this_turn.is_empty()):
		return "Maksimal 1 bangunan per giliran" if quick() else "Maksimal 1 tingkat per giliran"
	if players[p].cash < build_cost(p, i, card):
		return "Uang belum cukup"
	return ""


func build_cost(p: int, i: int, card := "") -> int:
	if card == "free":
		return 0
	var cost := Board.percent(Board.percent(board.build_cost(i), perk(p, "build")), challenge_percent("build"))
	return Board.percent(cost, 50) if card == "half" else cost


func can_offer(p: int, i: int) -> bool:
	var t := tiles[i]
	return (not quick() and phase in [Phase.ROLL, Phase.MANAGE] and p == current and not trade_used
		and t.owner >= 0 and t.owner != p and t.level == 0 and players[p].cash >= 10)


func _roll() -> bool:
	if phase != Phase.ROLL:
		return false
	var pl := players[current]
	var broken: bool = pl.server < 0 and rng.next_int(100) < BROKEN_DIE_ODDS
	var d1 := rng.die()
	var d2 := 0 if broken else rng.die()
	rolls.append({"p": current, "d1": d1, "d2": d2, "round": round_no})
	_emit({"t": "roll", "p": current, "d1": d1, "d2": d2})
	var is_double := d2 > 0 and d1 == d2
	can_reroll = false
	if pl.server >= 0:
		pl.server += 1
		if not is_double and pl.server < MAX_SERVER_TURNS:
			_log("%s masih di %s" % [pl.name, board.tiles[Board.SERVER_POS].name.to_lower()])
			phase = Phase.MANAGE
			return true
		pl.server = -1
		_log("%s keluar dari %s" % [pl.name, board.tiles[Board.SERVER_POS].name.to_lower()])
	elif is_double:
		doubles += 1
		if doubles == 3:
			_log("Tiga kali dadu kembar, %s masuk %s" % [pl.name, board.tiles[Board.SERVER_POS].name.to_lower()])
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
		if "pass" not in pl.hand:
			return false
		pl.hand.erase("pass")
	else:
		if pl.cash < Board.SERVER_FEE:
			return false
		_cash(current, -1, Board.SERVER_FEE)
	pl.server = -1
	_log("%s keluar dari %s" % [pl.name, board.tiles[Board.SERVER_POS].name.to_lower()])
	return true


func _buy() -> bool:
	var i: int = players[current].pos
	if phase != Phase.BUY or players[current].cash < board.price(i):
		return false
	_cash(current, -1, board.price(i))
	_give_tile(i, current)
	_continue()
	return true


func _decline() -> bool:
	if phase != Phase.BUY:
		return false
	if quick():
		_continue()
		return true
	_start_auction(players[current].pos)
	return true


func can_auction(p: int, i: int) -> bool:
	return (can_manage(p) and i >= 0 and i < Board.SIZE and holds(p, i)
		and tiles[i].level == 0 and players[p].sale_round != round_no)


func _start_auction(i: int, seller := -1) -> void:
	var order: Array[int] = []
	var first := current if seller < 0 else seller
	for k in players.size():
		var p := (first + 1 + k) % players.size()
		if p != seller and not players[p].out:
			order.append(p)
	auction = {"tile": i, "bid": 0, "leader": -1, "active": order, "turn": order[0]}
	if seller >= 0:
		players[seller].sale_round = round_no
		auction.seller = seller
		auction.back = phase
		auction.bid = board.pawn_value(i)
	phase = Phase.AUCTION
	_emit({"t": "auction", "tile": auction.tile})
	_skip_broke_bidders()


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
	var back: int = auction.get("back", -1)
	if auction.leader >= 0:
		_cash(auction.leader, auction.get("seller", -1), auction.bid)
		_give_tile(auction.tile, auction.leader)
	else:
		_log("Lelang %s sepi peminat" % board.tiles[auction.tile].name)
	auction = {}
	if back < 0:
		_continue()
	elif phase != Phase.OVER:
		phase = back as Phase


func _build(i: int, card := "") -> bool:
	if build_block_reason(current, i, card) != "":
		return false
	var cost := build_cost(current, i, card)
	_cash(current, -1, cost)
	_talent(current, 2, cost)
	tiles[i].level += 1
	built_this_turn.append(i)
	_emit({"t": "build", "p": current, "tile": i, "level": tiles[i].level})
	_log("%s membangun %s di %s" % [players[current].name, board.levels[tiles[i].level], board.tiles[i].name])
	return true


func can_manage(p: int) -> bool:
	return p == actor() and phase in [Phase.ROLL, Phase.BUY, Phase.MANAGE, Phase.DEBT]


func _sell_level(i: int) -> bool:
	var p := actor()
	if not can_manage(p) or tiles[i].owner != p or tiles[i].level < 1:
		return false
	tiles[i].level -= 1
	_cash(-1, p, board.build_cost(i) / 2)
	_emit({"t": "build", "p": p, "tile": i, "level": tiles[i].level})
	return true


func _pawn(i: int) -> bool:
	var p := actor()
	if not can_manage(p) or tiles[i].owner != p or tiles[i].level > 0 or tiles[i].pawned:
		return false
	tiles[i].pawned = true
	_cash(-1, p, board.pawn_value(i))
	_emit({"t": "own", "tile": i})
	return true


func _redeem(i: int) -> bool:
	var p := actor()
	if not can_manage(p) or phase == Phase.DEBT or tiles[i].owner != p or not tiles[i].pawned:
		return false
	if players[p].cash < board.redeem_cost(i):
		return false
	tiles[i].pawned = false
	_cash(p, -1, board.redeem_cost(i))
	_emit({"t": "own", "tile": i})
	_check_quick_win(p)
	return true


func _settle() -> bool:
	if phase != Phase.DEBT or players[payments[0].from].cash < payments[0].amount:
		return false
	_process_payments()
	return true


## Harga untuk mengambil alih kota i: dua kali nilai kota dan bangunannya.
func takeover_cost(p: int, i: int) -> int:
	return Board.percent(TAKEOVER_FACTOR * (board.price(i) + tiles[i].level * board.build_cost(i)), perk(p, "takeover"))


func can_take_over(p: int, i: int) -> bool:
	var t := tiles[i]
	return (quick() and board.tiles[i].kind == Board.Kind.CITY and t.owner >= 0 and t.owner != p
		and not t.pawned and t.level < Board.MAX_LEVEL and players[p].cash >= takeover_cost(p, i))


func _take_over() -> bool:
	if phase != Phase.TAKEOVER:
		return false
	var i := takeover
	var from: int = tiles[i].owner
	takeover = -1
	_cash(current, from, takeover_cost(current, i))
	tiles[i].owner = current
	_emit({"t": "takeover", "p": current, "from": from, "tile": i})
	_log("%s mengambil alih %s dari %s" % [players[current].name, board.tiles[i].name, players[from].name])
	_check_quick_win(current)
	_continue()
	return true


func _skip_takeover() -> bool:
	if phase != Phase.TAKEOVER:
		return false
	takeover = -1
	_continue()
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
	var q: Dictionary = players[current].get("quest", {})
	if q.get("id") == "safe" and not q.done and not players[current].out:
		q.streak = 0 if q.get("paid", false) else q.get("streak", 0) + 1
		q.erase("paid")
		_check_missions()
	doubles = 0
	can_reroll = false
	trade_used = false
	takeover = -1
	built_this_turn.clear()
	var n := current
	var new_round := false
	while true:
		n += 1
		if n >= players.size():
			n = 0
			if round_limit > 0 and round_no >= round_limit:
				_finish_by_wealth()
				return
			round_no += 1
			new_round = true
		if not players[n].out:
			break
	current = n
	phase = Phase.ROLL
	if new_round:
		_new_round()
	_rescue_card(current)
	_emit({"t": "turn", "p": current})


## Tantangan lama berakhir, dan mungkin datang yang baru. Hanya terjadi di awal
## putaran supaya urutan main tidak berpengaruh, dan tidak di putaran terakhir
## karena tidak ada waktu lagi untuk memperbaiki.
func _new_round() -> void:
	if challenge >= 0 and round_no - last_challenge < Board.CHALLENGES[challenge].get("duration", 1):
		return
	challenge = -1
	closed_cluster = -1
	if frequency == 0 or round_no < CHALLENGE_FROM or round_no == round_limit:
		return
	if frequency != 3 and (round_no - last_challenge < CHALLENGE_GAP or rng.next_int(2) == 0):
		return
	if frequency == 1 and rng.next_int(2) == 0:
		return
	last_challenge = round_no
	challenge = _next_card("tantangan", Board.CHALLENGES.size())
	var def := board.challenge_info(challenge)
	if def.has("region"):
		closed_cluster = rng.next_int(8 if quick() else 6)
	_emit({"t": "challenge", "id": challenge})
	_log("Tantangan: %s" % def.name)
	for p in alive():
		if def.has("bonus"):
			_cash(-1, p, def.bonus)
		if def.has("levy"):
			_cash(p, -1, Board.percent(players[p].cash, def.levy))
		if def.has("ruin"):
			_ruin(p, def.ruin, def.get("damage", 1))


## Satu bangunan pemain p rusak, dan bantuan darurat mengganti
## separuh biaya bangunnya. Ikon Kota tahan bencana.
func _ruin(p: int, which: String, damage: int) -> void:
	var hit: Array[int] = []
	var top := 1
	for i in Board.SIZE:
		var level: int = tiles[i].level
		if tiles[i].owner != p or level < 1 or level >= Board.MAX_LEVEL:
			continue
		if which == "tinggi" and level > top:
			hit.clear()
			top = level
		if which != "tinggi" or level == top:
			hit.append(i)
	if hit.is_empty():
		return
	if _protect(p, "shield"):
		return
	var i := hit[rng.next_int(hit.size())]
	damage = mini(damage, tiles[i].level)
	tiles[i].level -= damage
	_emit({"t": "build", "p": p, "tile": i, "level": tiles[i].level})
	_cash(-1, p, damage * (board.build_cost(i) / 2))
	_log("Bangunan %s di %s rusak" % [players[p].name, board.tiles[i].name])


func _continue() -> void:
	if phase == Phase.OVER:
		return
	if players[current].out:
		_next_turn()
	elif takeover >= 0 and can_take_over(current, takeover):
		phase = Phase.TAKEOVER
	elif can_reroll:
		phase = Phase.ROLL
	else:
		phase = Phase.MANAGE


## Setiap pasangan terdiri dari cabang tunggal dan bertahap.
const TALENTS := ["Proteksi", "Tabungan", "Kontraktor"]


static func talent_name(id: int) -> String:
	return TALENTS[id >> 1] + (" II" if id % 2 else " I")


func _talent(p: int, branch: int, amount: int) -> void:
	var pl := players[p]
	var id: int = pl.get("talent", -1)
	if id < 0 or id >> 1 != branch or amount <= 0 or pl.uses >= 1 + id % 2:
		return
	var reward := mini(amount, 6 if id % 2 else 10)
	pl.uses += 1
	_cash(-1, p, reward)
	_log("%s · %s +%s" % [pl.name, talent_name(id), currency(reward)])


func _move_by(p: int, steps: int) -> void:
	var from: int = players[p].pos
	players[p].pos = posmod(from + steps, Board.SIZE)
	_emit({"t": "move", "p": p, "from": from, "steps": steps})
	if steps > 0 and from + steps >= Board.SIZE:
		var bonus := Board.percent(start_bonus(), perk(p, "start"))
		_cash(-1, p, bonus)
		_talent(p, 1, bonus)
		_log("%s melewati Mulai, dapat %s" % [players[p].name, currency(bonus)])
		if players[p].loan > 0:
			_pay_loan(p, mini(players[p].loan, INSTALLMENT))


func _send_to_server(p: int) -> void:
	players[p].pos = Board.SERVER_POS
	players[p].server = 0
	can_reroll = false
	_emit({"t": "server", "p": p})


func _land() -> void:
	var i: int = players[current].pos
	var def := board.tiles[i]
	match def.kind:
		Board.Kind.CITY, Board.Kind.NET:
			var o: int = tiles[i].owner
			if o < 0:
				phase = Phase.BUY
				return
			if o != current and not tiles[i].pawned:
				var due := toll(current, i)
				if due > 0 and not _protect(current, "rent"):
					if players[current].get("quest", {}).get("id") == "safe":
						players[current].quest.paid = true
					_talent(current, 0, due)
					_owe(current, o, due, "Sewa %s" % def.name)
				takeover = i if quick() else -1
		Board.Kind.FEE:
			if perk(current, "fee") > 0 and not _protect(current, "tax"):
				_owe(current, -1, def.fee, def.name)
			else:
				_log("%s bebas %s" % [players[current].name, def.name])
		Board.Kind.HACKED when perk(current, "fee") == 0:
			_log("%s lolos dari %s" % [players[current].name, board.tiles[Board.SERVER_POS].name.to_lower()])
		Board.Kind.HACKED:
			_log("%s masuk %s" % [players[current].name, board.tiles[Board.SERVER_POS].name.to_lower()])
			_send_to_server(current)
		Board.Kind.CARD:
			if _draw_card(def.deck):
				return
	_process_payments()


## Kartu teratas dari tumpukan berisi count kartu, dikocok ulang bila habis.
func _next_card(deck: String, count: int) -> int:
	var d: Dictionary = decks.get_or_add(deck, {"order": [], "next": 0})
	if d.next >= d.order.size():
		d.order = rng.shuffled(count)
		d.next = 0
	d.next += 1
	return d.order[d.next - 1]


## true bila kartu memindahkan pemain dan petak baru sudah diproses.
func _draw_card(deck: String) -> bool:
	var index := _next_card(deck, Board.DECKS[deck].size())
	var card: Dictionary = Board.DECKS[deck][index]
	var text: String = Board.ROYAL_CARDS[deck][index] if board.royal else card.text
	var exchange := ""
	if frequency == 0 and card.get("keep") in ["shield", "insurance"]:
		exchange = "Bencana dimatikan"
	elif card.has("keep") and players[current].hand.size() >= Board.HAND_LIMIT:
		exchange = "Inventori penuh"
	if exchange != "":
		text = "%s. %s ditukar dengan %s." % [exchange, card_name(card.keep), currency(50)]
	_emit({"t": "card", "p": current, "deck": deck, "text": text})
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
	elif card.has("loss"):
		_cash(current, -1, Board.percent(players[current].cash, card.loss))
	elif card.has("reroll"):
		can_reroll = true
	elif card.has("per_level") or card.has("income"):
		var levels := 0
		for t in tiles:
			if t.owner == current:
				levels += t.level
		if card.has("income"):
			_cash(-1, current, levels * card.income)
		elif levels > 0:
			_owe(current, -1, levels * card.per_level, "Perawatan")
	elif card.has("keep"):
		if exchange != "":
			_cash(-1, current, 50)
		else:
			players[current].hand.append(card.keep)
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

func card_name(card: String) -> String:
	return "Bebas Kurungan" if board.royal and card == "pass" else Board.HAND_NAMES[card]


func rent(i: int) -> int:
	var t := tiles[i]
	var def := board.tiles[i]
	if t.owner < 0 or t.pawned:
		return 0
	if def.kind == Board.Kind.NET:
		var n := 0
		for k in Board.SIZE:
			if board.tiles[k].kind == Board.Kind.NET and tiles[k].owner == t.owner:
				n += 1
		return Board.percent(Board.NET_RENT[n], challenge_percent("rent"))
	if def.cluster == closed_cluster:
		return 0
	var r := board.city_rent(i, t.level)
	# Kluster lengkap: sewa lahan kosong dua kali lipat.
	if t.level == 0 and cluster_count(t.owner, def.cluster) == 3:
		r *= 2
	return Board.percent(Board.percent(r, challenge_percent("rent")), perk(t.owner, "rent_in"))


## Sewa yang benar-benar dibayar pemain p, setelah kemampuan karakternya.
func toll(p: int, i: int) -> int:
	return Board.percent(rent(i), perk(p, "rent_out"))


func cluster_count(p: int, cluster: int) -> int:
	var n := 0
	for i in board.cluster_tiles(cluster):
		if tiles[i].owner == p:
			n += 1
	return n


# --- Menang cepat ----------------------------------------------------------

## Kota yang tergadai tidak dihitung.
func holds(p: int, i: int) -> bool:
	return tiles[i].owner == p and not tiles[i].pawned


func full_clusters(p: int) -> Array[int]:
	var out: Array[int] = []
	for c in Board.CLUSTERS.size():
		var list := board.cluster_tiles(c)
		if not list.is_empty() and list.all(func(i: int) -> bool: return holds(p, i)):
			out.append(c)
	return out


## Kota yang membuat pemain p langsung menang bila didapatkannya.
func winning_tiles(p: int) -> Array[int]:
	var out: Array[int] = []
	if not quick() or players[p].out:
		return out
	var full := full_clusters(p).size()
	for i in Board.SIZE:
		if board.tiles[i].kind != Board.Kind.CITY or holds(p, i):
			continue
		var missing := func(list: Array[int]) -> bool:
			return list.all(func(k: int) -> bool: return k == i or holds(p, k))
		var side: Array[int] = []
		for s in Board.SIDES.size():
			if i >= Board.SIDES[s].x and i <= Board.SIDES[s].y:
				side = board.side_cities(s)
		if (full == WIN_CLUSTERS - 1 and missing.call(board.cluster_tiles(board.tiles[i].cluster))) or missing.call(side):
			out.append(i)
	return out


func _check_quick_win(p: int) -> void:
	if not quick() or phase == Phase.OVER:
		return
	if full_clusters(p).size() >= WIN_CLUSTERS:
		_finish(p, "Menguasai %d warna" % WIN_CLUSTERS)
		return
	for s in Board.SIDES.size():
		if board.side_cities(s).all(func(i: int) -> bool: return holds(p, i)):
			_finish(p, "Menguasai satu wilayah" if board.royal else "Menguasai satu sisi papan")
			return


func net_worth(p: int) -> int:
	if players[p].out:
		return 0
	var w: int = players[p].cash - players[p].loan
	for i in Board.SIZE:
		if tiles[i].owner == p:
			w += board.pawn_value(i) if tiles[i].pawned else board.price(i)
			w += tiles[i].level * board.build_cost(i)
	return w


## Uang tunai maksimal bila semua aset dijual/digadai.
func raisable(p: int) -> int:
	var w: int = players[p].cash
	for i in Board.SIZE:
		if tiles[i].owner == p:
			w += tiles[i].level * (board.build_cost(i) / 2)
			if not tiles[i].pawned:
				w += board.pawn_value(i)
	return w


## Batas atas saat kekurangan uang, termasuk satu lelang jika ada calon pembeli.
func rescue_limit(p: int) -> int:
	var pl := players[p]
	var total := raisable(p) + (0 if pl.borrowed else LOAN) + (0 if pl.aid else AID)
	if pl.sale_round == round_no:
		return total
	var best := 0
	for other in alive():
		if other != p:
			best = maxi(best, players[other].cash)
	var extra := 0
	for i in Board.SIZE:
		if holds(p, i) and best >= board.pawn_value(i) + AUCTION_STEP:
			extra = maxi(extra, best - board.pawn_value(i))
	return total + extra


func _owe(from: int, to: int, amount: int, why: String) -> void:
	payments.append({"from": from, "to": to, "amount": amount, "why": why})


func _process_payments() -> void:
	while not payments.is_empty():
		var pay := payments[0]
		if players[pay.from].cash >= pay.amount:
			payments.pop_front()
			_cash(pay.from, pay.to, pay.amount)
			_log("%s: %s bayar %s" % [pay.why, players[pay.from].name, currency(pay.amount)])
		elif rescue_limit(pay.from) < pay.amount:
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
			_cash(-1, p, tiles[i].level * (board.build_cost(i) / 2))
			tiles[i].level = 0
		tiles[i].owner = creditor
		if creditor < 0:
			tiles[i].pawned = false
		_emit({"t": "own", "tile": i})
	if creditor >= 0:
		players[creditor].hand.append_array(players[p].hand.slice(0, Board.HAND_LIMIT - players[creditor].hand.size()))
	_cash(p, creditor, players[p].cash)
	players[p].hand.clear()
	players[p].out = true
	payments = payments.filter(func(x: Dictionary) -> bool: return x.from != p and x.to != p)
	_emit({"t": "bankrupt", "p": p})
	_log("%s bangkrut" % players[p].name)
	var left := alive()
	if left.size() == 1:
		_finish(left[0], "Pemain terakhir yang bertahan")
	elif creditor >= 0:
		_check_quick_win(creditor)


func _finish_by_wealth() -> void:
	var order := ranking()
	_finish(order[0], "Kekayaan terbesar setelah %d putaran" % round_limit)


## Urutan pemain dari yang terkaya; seri ditentukan uang tunai.
func ranking() -> Array[int]:
	var order: Array[int] = []
	for i in players.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		if players[a].out != players[b].out:
			return not players[a].out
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
	_log("%s memiliki %s" % [players[p].name, board.tiles[i].name])
	_check_quick_win(p)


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


func currency(v: int) -> String:
	return money(v, board.unit)


static func money(v: int, unit := "jt") -> String:
	var s := str(absi(v))
	if s.length() > 3:
		s = s.left(-3) + "." + s.right(3)
	return ("-" if v < 0 else "") + s + " " + unit


# --- Simpan & muat ---------------------------------------------------------

const _SAVED: Array[String] = ["players", "tiles", "decks", "phase", "current", "round_no",
	"round_limit", "doubles", "can_reroll", "built_this_turn", "trade_used", "auction",
	"trade", "takeover", "missions", "frequency", "closed_cluster", "challenge", "last_challenge", "payments", "rolls", "winner", "end_reason"]


func to_dict() -> Dictionary:
	var d := {"v": 2, "map_id": map_id, "mode": mode, "seed": rng.seed_hex, "counter": rng.counter}
	for key in _SAVED:
		d[key] = get(key)
	return d.duplicate(true)


## Simpanan versi 0.4 hanya mengenal aturan Klasik.
static func _upgrade(d: Dictionary) -> void:
	d.merge({"mode": Board.CLASSIC, "takeover": -1})
	for pl in d.players:
		pl.char = pl.token
	d.v = 2


static func from_dict(d: Dictionary) -> RintisGame:
	if d.get("v", 0) == 1:
		_upgrade(d)
	if d.get("v", 0) != 2:
		return null
	# Simpanan sebelum versi 0.8 belum mengenal tantangan.
	if d.get("mode") not in Board.MODES or d.get("map_id", Board.MODERN) not in Board.MAP_NAMES:
		return null
	d.merge({"map_id": Board.MODERN, "challenge": -1, "last_challenge": 0, "missions": false, "frequency": 2, "closed_cluster": -1})
	for pl in d.players:
		pl.merge(FINANCES)
		if not pl.has("hand"):
			pl.hand = []
			for key in ["passes", "shields"]:
				var count: int = pl.get(key, 0)
				var keep := mini(count, Board.HAND_LIMIT - pl.hand.size())
				pl.cash += (count - keep) * 50
				for n in keep:
					pl.hand.append("pass" if key == "passes" else "shield")
				pl.erase(key)
	var g := RintisGame.new()
	g.board = Board.of(d.mode, d.map_id)
	g.rng = FairRandom.new(d.seed) if d.seed != "" else FairRandom.hidden(d.commitment)
	g.rng.counter = d.counter
	for key in _SAVED:
		var cur: Variant = g.get(key)
		if cur is Array:
			(cur as Array).assign(d[key])
		else:
			g.set(key, d[key])
	return g
