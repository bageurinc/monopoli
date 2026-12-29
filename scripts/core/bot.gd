class_name Bot
extends RefCounted
## Bot memakai informasi dan aksi yang sama dengan pemain manusia.
## Bot tidak membaca sumber acak dan tidak mendapat bonus apa pun.


static func choose(g: RintisGame) -> Dictionary:
	var p := g.actor()
	match g.phase:
		RintisGame.Phase.ROLL: return _before_roll(g, p)
		RintisGame.Phase.BUY: return _buy(g, p)
		RintisGame.Phase.AUCTION: return _auction(g, p)
		RintisGame.Phase.DEBT: return _debt(g, p)
		RintisGame.Phase.TRADE: return _answer(g, p)
		RintisGame.Phase.TAKEOVER: return {"do": "takeover" if _wants_takeover(g, p) else "skip_takeover"}
		RintisGame.Phase.MANAGE:
			var a := _invest(g, p)
			return a if not a.is_empty() else {"do": "end_turn"}
	return {}


## Dana cadangan menyesuaikan sewa lawan yang paling mahal.
static func _reserve(g: RintisGame, p: int) -> int:
	var worst := 0
	for i in Board.SIZE:
		if g.tiles[i].owner >= 0 and g.tiles[i].owner != p:
			worst = maxi(worst, g.toll(p, i))
	return 80 + int(worst * 0.5)


static func _before_roll(g: RintisGame, p: int) -> Dictionary:
	var pl := g.players[p]
	if pl.server >= 0:
		var free := 0
		for i in Board.SIZE:
			if g.board.is_ownable(i) and g.tiles[i].owner < 0:
				free += 1
		# Di awal permainan lebih baik cepat keluar untuk membeli kota.
		if free >= 6:
			if "pass" in pl.hand:
				return {"do": "use_pass"}
			if pl.cash >= 250:
				return {"do": "pay_server"}
	else:
		for card in ["free", "half", "travel"]:
			if card not in pl.hand:
				continue
			for i in range(Board.SIZE - 1, 0, -1):
				if not g.can_use_card(card, i):
					continue
				if card == "travel" and (g.tiles[i].owner >= 0 or g.board.price(i) > pl.cash):
					continue
				return {"do": "use_card", "card": card, "tile": i}
	var a := _invest(g, p)
	return a if not a.is_empty() else {"do": "roll"}


static func _invest(g: RintisGame, p: int) -> Dictionary:
	var cash: int = g.players[p].cash
	var spare := cash - _reserve(g, p)
	if g.quick():
		# Menyisakan uang untuk membeli dan mengambil alih kota berikutnya.
		spare -= 200
	var best := -1
	var best_score := 0.0
	for i in Board.SIZE:
		if g.can_build(p, i) and g.build_cost(p, i) <= spare:
			var gain := g.board.city_rent(i, g.tiles[i].level + 1) - g.rent(i)
			var score := float(gain) / g.build_cost(p, i)
			if score > best_score:
				best_score = score
				best = i
	if best >= 0:
		return {"do": "build", "tile": best}
	for i in g.winning_tiles(p):
		if g.tiles[i].owner == p and cash >= g.board.redeem_cost(i):
			return {"do": "redeem", "tile": i}
	for i in Board.SIZE:
		if g.tiles[i].owner == p and g.tiles[i].pawned and g.board.redeem_cost(i) <= spare - 100:
			return {"do": "redeem", "tile": i}
	# Menawar satu kota yang memberi mayoritas kluster, paling sering tiap 3 putaran.
	if g.round_no >= 4 and g.round_no % 3 == 0:
		for i in Board.SIZE:
			if not g.can_offer(p, i) or g.board.tiles[i].kind != Board.Kind.CITY:
				continue
			var c: int = g.board.tiles[i].cluster
			if g.cluster_count(p, c) == 1 and g.cluster_count(g.tiles[i].owner, c) == 1:
				var amount := g.board.price(i) * 2
				if amount <= spare:
					return {"do": "offer", "tile": i, "amount": amount}
	return {}


## Kota yang bisa membuat lawan menang sekarang juga, termasuk kota pendukungnya.
static func _threatens(g: RintisGame, o: int, i: int) -> bool:
	var need := g.winning_tiles(o)
	if need.is_empty():
		return false
	if i in need:
		return true
	for k in need:
		if g.board.tiles[k].cluster == g.board.tiles[i].cluster:
			return true
	return g.cluster_count(o, g.board.tiles[i].cluster) == 3


static func _wants_takeover(g: RintisGame, p: int) -> bool:
	var i := g.takeover
	if i in g.winning_tiles(p):
		return true
	var left: int = g.players[p].cash - g.takeover_cost(p, i)
	if _threatens(g, g.tiles[i].owner, i):
		return left >= 0
	return left >= 60 and _progress(g, p, i) > 0


## Seberapa dekat kota i membawa pemain p ke satu warna atau satu sisi penuh.
static func _progress(g: RintisGame, p: int, i: int) -> int:
	var side := 0
	for s in Board.SIDES.size():
		if i >= Board.SIDES[s].x and i <= Board.SIDES[s].y:
			for k in g.board.side_cities(s):
				side += int(g.holds(p, k))
	return maxi(g.cluster_count(p, g.board.tiles[i].cluster), side - 1)


static func value_of(g: RintisGame, p: int, i: int) -> float:
	var v := float(g.board.price(i))
	if g.board.tiles[i].kind != Board.Kind.CITY:
		return v
	var c: int = g.board.tiles[i].cluster
	var mine := g.cluster_count(p, c)
	if mine >= 1:
		return v * 1.5
	for o in g.alive():
		if o != p and g.cluster_count(o, c) == 1:
			return v * 1.2
	return v


static func _buy(g: RintisGame, p: int) -> Dictionary:
	var i: int = g.players[p].pos
	var cash: int = g.players[p].cash
	if g.quick() and cash >= g.board.price(i):
		if i in g.winning_tiles(p) or g.alive().any(func(o: int) -> bool: return o != p and i in g.winning_tiles(o)):
			return {"do": "buy"}
	var keep := 0 if value_of(g, p, i) > g.board.price(i) else 60
	return {"do": "buy"} if cash - g.board.price(i) >= keep else {"do": "decline"}


static func _auction(g: RintisGame, p: int) -> Dictionary:
	var limit := mini(int(value_of(g, p, g.auction.tile)), g.players[p].cash - 60)
	var next := g.min_bid()
	if g.auction.leader == p or next > limit:
		return {"do": "pass_bid"}
	return {"do": "bid", "amount": mini(limit, maxi(next, g.auction.bid + 20))}


static func _debt(g: RintisGame, p: int) -> Dictionary:
	if g.players[p].cash >= g.payments[0].amount:
		return {"do": "settle"}
	var pl := g.players[p]
	if not pl.aid:
		return {"do": "aid"}
	if g.raisable(p) < g.payments[0].amount:
		if not pl.borrowed:
			return {"do": "borrow"}
		for i in Board.SIZE:
			if g.can_auction(p, i):
				return {"do": "auction", "tile": i}
	# Gadai dulu kota yang bukan bagian mayoritas, lalu sisanya, terakhir jual bangunan.
	for only_loose in [true, false]:
		for i in Board.SIZE:
			var t := g.tiles[i]
			if t.owner != p or t.pawned or t.level > 0:
				continue
			var c: int = g.board.tiles[i].get("cluster", -1)
			if only_loose and c >= 0 and g.cluster_count(p, c) >= 2:
				continue
			return {"do": "pawn", "tile": i}
	var pick := -1
	for i in Board.SIZE:
		if g.tiles[i].owner == p and g.tiles[i].level > 0:
			if pick < 0 or g.rent(i) < g.rent(pick):
				pick = i
	return {"do": "sell_level", "tile": pick}


static func _answer(g: RintisGame, p: int) -> Dictionary:
	var tr := g.trade
	var i: int = tr.tile
	var ask := g.board.price(i) * 1.4
	if g.board.tiles[i].kind == Board.Kind.CITY:
		var c: int = g.board.tiles[i].cluster
		if g.cluster_count(p, c) >= 2:
			ask = g.board.price(i) * 3.0
		elif g.cluster_count(tr.from, c) >= 1:
			ask = g.board.price(i) * 2.0
	return {"do": "accept"} if tr.amount >= ask else {"do": "reject"}
