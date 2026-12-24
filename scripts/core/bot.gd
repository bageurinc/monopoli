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
		RintisGame.Phase.MANAGE:
			var a := _invest(g, p)
			return a if not a.is_empty() else {"do": "end_turn"}
	return {}


## Dana cadangan menyesuaikan sewa lawan yang paling mahal.
static func _reserve(g: RintisGame, p: int) -> int:
	var worst := 0
	for i in Board.SIZE:
		if g.tiles[i].owner >= 0 and g.tiles[i].owner != p:
			worst = maxi(worst, g.rent(i))
	return 80 + int(worst * 0.5)


static func _before_roll(g: RintisGame, p: int) -> Dictionary:
	var pl := g.players[p]
	if pl.server >= 0:
		var free := 0
		for i in Board.SIZE:
			if Board.is_ownable(i) and g.tiles[i].owner < 0:
				free += 1
		# Di awal permainan lebih baik cepat keluar untuk membeli kota.
		if free >= 6:
			if pl.passes > 0:
				return {"do": "use_pass"}
			if pl.cash >= 250:
				return {"do": "pay_server"}
	var a := _invest(g, p)
	return a if not a.is_empty() else {"do": "roll"}


static func _invest(g: RintisGame, p: int) -> Dictionary:
	var cash: int = g.players[p].cash
	var spare := cash - _reserve(g, p)
	var best := -1
	var best_score := 0.0
	for i in Board.SIZE:
		if g.can_build(p, i) and Board.build_cost(i) <= spare:
			var gain := Board.city_rent(i, g.tiles[i].level + 1) - g.rent(i)
			var score := float(gain) / Board.build_cost(i)
			if score > best_score:
				best_score = score
				best = i
	if best >= 0:
		return {"do": "build", "tile": best}
	for i in Board.SIZE:
		if g.tiles[i].owner == p and g.tiles[i].pawned and Board.redeem_cost(i) <= spare - 100:
			return {"do": "redeem", "tile": i}
	# Menawar satu kota yang memberi mayoritas kluster, paling sering tiap 3 putaran.
	if g.round_no >= 4 and g.round_no % 3 == 0:
		for i in Board.SIZE:
			if not g.can_offer(p, i) or Board.TILES[i].kind != Board.Kind.CITY:
				continue
			var c: int = Board.TILES[i].cluster
			if g.cluster_count(p, c) == 1 and g.cluster_count(g.tiles[i].owner, c) == 1:
				var amount := Board.price(i) * 2
				if amount <= spare:
					return {"do": "offer", "tile": i, "amount": amount}
	return {}


static func value_of(g: RintisGame, p: int, i: int) -> float:
	var v := float(Board.price(i))
	if Board.TILES[i].kind != Board.Kind.CITY:
		return v
	var c: int = Board.TILES[i].cluster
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
	var keep := 0 if value_of(g, p, i) > Board.price(i) else 60
	return {"do": "buy"} if cash - Board.price(i) >= keep else {"do": "decline"}


static func _auction(g: RintisGame, p: int) -> Dictionary:
	var limit := mini(int(value_of(g, p, g.auction.tile)), g.players[p].cash - 60)
	var next := g.min_bid()
	if g.auction.leader == p or next > limit:
		return {"do": "pass_bid"}
	return {"do": "bid", "amount": mini(limit, maxi(next, g.auction.bid + 20))}


static func _debt(g: RintisGame, p: int) -> Dictionary:
	if g.players[p].cash >= g.payments[0].amount:
		return {"do": "settle"}
	# Gadai dulu kota yang bukan bagian mayoritas, lalu sisanya, terakhir jual bangunan.
	for only_loose in [true, false]:
		for i in Board.SIZE:
			var t := g.tiles[i]
			if t.owner != p or t.pawned or t.level > 0:
				continue
			var c: int = Board.TILES[i].get("cluster", -1)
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
	var ask := Board.price(i) * 1.4
	if Board.TILES[i].kind == Board.Kind.CITY:
		var c: int = Board.TILES[i].cluster
		if g.cluster_count(p, c) >= 2:
			ask = Board.price(i) * 3.0
		elif g.cluster_count(tr.from, c) >= 1:
			ask = Board.price(i) * 2.0
	return {"do": "accept"} if tr.amount >= ask else {"do": "reject"}
