extends SceneTree
## Jalankan: godot --headless --path . -s tests/run_tests.gd

var failed := 0
var passed := 0


func _init() -> void:
	for m in get_method_list():
		if m.name.begins_with("test_"):
			var before := failed
			call(m.name)
			print(("ok    " if failed == before else "GAGAL ") + m.name)
	print("%d pemeriksaan lolos, %d gagal" % [passed, failed])
	quit(1 if failed else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("  x " + what)


func eq(a: Variant, b: Variant, what: String) -> void:
	check(a == b, "%s: dapat %s, harusnya %s" % [what, a, b])


func new_game(n := 3, limit := 0, s := "uji", mode := Board.CLASSIC, map_id := Board.MODERN) -> RintisGame:
	var g := RintisGame.new()
	var setup := []
	for i in n:
		setup.append({"name": "P%d" % i, "bot": true})
	g.start(setup, limit, s, mode, map_id)
	return g


func land_on(g: RintisGame, i: int) -> void:
	g.players[g.current].pos = i
	g._land()


func test_board() -> void:
	for mode in Board.MODES:
		var board := Board.of(mode)
		var clusters := 8 if mode == Board.QUICK else 6
		eq(board.tiles.size(), Board.SIZE, "jumlah petak")
		for c in clusters:
			eq(board.cluster_tiles(c).size(), 3, "kota per warna")
		eq(board.tiles.filter(func(t: Dictionary) -> bool: return t.kind == Board.Kind.CITY).size(), clusters * 3, "jumlah kota")
		eq(board.tiles[Board.SERVER_POS].kind, Board.Kind.SERVER, "posisi Penjara")
		eq([board.tiles[7].name, board.tiles[16].name, board.tiles[30].name], ["Yogyakarta", "Warung Kopi", "Jakarta"], "tujuan kartu")
		for i in Board.SIZE:
			if board.tiles[i].kind == Board.Kind.CITY:
				for l in Board.MAX_LEVEL:
					check(board.city_rent(i, l + 1) > board.city_rent(i, l), "sewa naik tiap tingkat")
				check(board.redeem_cost(i) > board.pawn_value(i), "tebus lebih mahal dari gadai")


func test_dice_fair_and_reproducible() -> void:
	var a := FairRandom.new("abc")
	var b := FairRandom.new("abc")
	var count := [0, 0, 0, 0, 0, 0]
	var same := true
	for i in 60000:
		var v := a.die()
		same = same and v == b.die()
		count[v - 1] += 1
	check(same, "seed sama menghasilkan dadu sama")
	var chi := 0.0
	for c: int in count:
		chi += pow(c - 10000, 2) / 10000.0
	check(chi < 20.5, "chi-kuadrat dadu %.2f (batas 20.5, p=0.001)" % chi)
	eq(a.commitment(), "abc".sha256_text(), "komitmen")


func test_buy_and_rent() -> void:
	var g := new_game()
	land_on(g, 1)
	eq(g.phase, RintisGame.Phase.BUY, "fase beli")
	check(g.apply({"do": "buy"}), "beli")
	eq(g.players[0].cash, RintisGame.START_CASH - 60, "uang setelah beli")
	check(g.apply({"do": "end_turn"}), "akhiri giliran")
	land_on(g, 1)
	eq(g.players[1].cash, RintisGame.START_CASH + RintisGame.SEAT_BONUS - g.rent(1), "bayar sewa")
	eq(g.players[0].cash, RintisGame.START_CASH - 60 + g.rent(1), "terima sewa")


func test_build_rules() -> void:
	var g := new_game()
	g.tiles[1].owner = 0
	check(not g.apply({"do": "build", "tile": 1}), "satu kota belum boleh bangun")
	g.tiles[3].owner = 0
	check(g.apply({"do": "build", "tile": 1}), "mayoritas boleh bangun")
	check(not g.apply({"do": "build", "tile": 1}), "satu tingkat per giliran")
	check(not g.apply({"do": "pawn", "tile": 1}), "kota berbangunan tidak bisa digadai")
	check(g.apply({"do": "sell_level", "tile": 1}), "jual tingkat")
	eq(g.players[0].cash, RintisGame.START_CASH - g.board.build_cost(1) + g.board.build_cost(1) / 2, "harga jual setengah")
	var bare := g.rent(3)
	g.tiles[4].owner = 0
	eq(g.rent(3), bare * 2, "semua kota sewarna dua kali lipat")
	g.tiles[3].pawned = true
	eq(g.rent(3), 0, "kota digadai tanpa sewa")


func test_auction() -> void:
	var g := new_game()
	land_on(g, 31)
	check(g.apply({"do": "decline"}), "tolak")
	eq(g.actor(), 1, "penawar pertama setelah pemain aktif")
	check(not g.apply({"do": "bid", "amount": 5}), "tawaran terlalu kecil")
	check(g.apply({"do": "bid", "amount": 50}), "tawar 50")
	check(g.apply({"do": "pass_bid"}), "P2 mundur")
	check(g.apply({"do": "bid", "amount": 60}), "tawar 60")
	check(g.apply({"do": "pass_bid"}), "P1 mundur")
	eq(g.tiles[31].owner, 0, "pemenang lelang")
	eq(g.players[0].cash, RintisGame.START_CASH - 60, "bayar lelang")
	eq(g.phase, RintisGame.Phase.MANAGE, "kembali ke giliran")


func test_auction_no_bids() -> void:
	var g := new_game()
	land_on(g, 31)
	g.apply({"do": "decline"})
	for i in 3:
		check(g.apply({"do": "pass_bid"}), "mundur")
	eq(g.tiles[31].owner, -1, "tetap kosong")
	eq(g.phase, RintisGame.Phase.MANAGE, "lanjut")


func test_debt_and_bankruptcy() -> void:
	var g := new_game()
	g.tiles[31].owner = 1
	g.tiles[31].level = 4
	g.tiles[1].owner = 0
	g.players[0].cash = g.rent(31) - 10
	land_on(g, 31)
	eq(g.phase, RintisGame.Phase.DEBT, "berutang")
	check(not g.apply({"do": "settle"}), "belum cukup")
	check(g.apply({"do": "pawn", "tile": 1}), "gadai")
	check(g.apply({"do": "settle"}), "lunas")
	eq(g.phase, RintisGame.Phase.MANAGE, "lanjut setelah lunas")
	g.players[0].cash = 5
	land_on(g, 31)
	check(g.players[0].out, "bangkrut")
	eq(g.tiles[1].owner, 1, "aset ke penagih")
	eq(g.current, 1, "giliran berikutnya")


func test_last_player_wins() -> void:
	var g := new_game(2)
	g.players[0].cash = 5
	land_on(g, 11)
	eq(g.phase, RintisGame.Phase.OVER, "selesai")
	eq(g.winner, 1, "pemenang")


func test_trade() -> void:
	var g := new_game()
	g.tiles[1].owner = 1
	check(g.apply({"do": "offer", "tile": 1, "amount": 120}), "tawar")
	eq(g.actor(), 1, "pemilik menjawab")
	check(g.apply({"do": "accept"}), "terima")
	eq(g.tiles[1].owner, 0, "pindah pemilik")
	eq(g.players[1].cash, RintisGame.START_CASH + RintisGame.SEAT_BONUS + 120, "uang pindah")
	eq(g.phase, RintisGame.Phase.ROLL, "kembali ke fase awal")
	g.tiles[3].owner = 1
	check(not g.apply({"do": "offer", "tile": 3, "amount": 10}), "satu tawaran per giliran")


## Permainan cepat dengan karakter tertentu untuk tiap pemain, urut giliran.
func quick_game(chars: Array[int]) -> RintisGame:
	var g := new_game(chars.size(), 0, "uji", Board.QUICK)
	for p in chars.size():
		g.players[p].char = chars[p]
	return g


func test_quick_has_no_auction_or_offer() -> void:
	var g := quick_game([0, 1])
	land_on(g, 1)
	check(g.apply({"do": "decline"}), "lewati")
	eq(g.phase, RintisGame.Phase.MANAGE, "tanpa lelang")
	g.tiles[1].owner = 1
	check(not g.apply({"do": "offer", "tile": 1, "amount": 100}), "tanpa tawaran")


func test_quick_build_anywhere() -> void:
	var g := quick_game([0, 1])
	g.tiles[31].owner = 0
	check(g.apply({"do": "build", "tile": 31}), "satu kota sudah boleh bangun")
	eq(g.players[0].cash, RintisGame.QUICK_START_CASH - Board.percent(g.board.build_cost(31), Characters.LIST[0].value), "Mandor membangun lebih murah")


func test_takeover() -> void:
	var g := quick_game([1, 1, 5])
	g.tiles[1].owner = 1
	g.tiles[1].level = 2
	land_on(g, 1)
	eq(g.phase, RintisGame.Phase.TAKEOVER, "ditawari ambil alih")
	var cost := 2 * (60 + 2 * g.board.build_cost(1))
	eq(g.takeover_cost(0, 1), cost, "dua kali harga kota dan bangunan")
	check(g.takeover_cost(2, 1) < cost, "Makelar lebih murah")
	var before: int = g.players[0].cash
	check(not g.apply({"do": "roll"}), "harus memutuskan dulu")
	check(g.apply({"do": "takeover"}), "ambil alih")
	eq([g.tiles[1].owner, g.tiles[1].level], [0, 2], "kota dan bangunannya pindah")
	eq(g.players[0].cash, before - cost, "bayar")
	eq(g.phase, RintisGame.Phase.MANAGE, "lanjut")
	g.tiles[1].owner = 1
	land_on(g, 1)
	check(g.apply({"do": "skip_takeover"}), "lewati")
	eq(g.phase, RintisGame.Phase.MANAGE, "lanjut tanpa ambil alih")
	g.tiles[1].level = Board.MAX_LEVEL
	land_on(g, 1)
	eq(g.phase, RintisGame.Phase.MANAGE, "Ikon Kota tidak bisa diambil alih")
	g.tiles[1].level = 0
	g.players[0].cash = 130
	land_on(g, 1)
	eq(g.phase, RintisGame.Phase.TAKEOVER, "uang pas masih boleh")
	g.phase = RintisGame.Phase.MANAGE
	g.players[0].cash = 110
	land_on(g, 1)
	eq(g.phase, RintisGame.Phase.MANAGE, "uang kurang tidak ditawari")


func test_win_three_clusters() -> void:
	var g := quick_game([0, 1])
	for c in [0, 2]:
		for i in g.board.cluster_tiles(c):
			g.tiles[i].owner = 0
	for i in [29, 30]:
		g.tiles[i].owner = 0
	eq(g.winning_tiles(0), [31] as Array[int], "satu kota lagi")
	g.tiles[1].pawned = true
	eq(g.winning_tiles(0), [] as Array[int], "kota tergadai tidak dihitung")
	g.tiles[1].pawned = false
	land_on(g, 31)
	check(g.apply({"do": "buy"}), "beli")
	eq([g.phase, g.winner], [RintisGame.Phase.OVER, 0], "menang 3 warna")


func test_win_side() -> void:
	var g := quick_game([0, 1])
	for i in [1, 2, 3, 4]:
		g.tiles[i].owner = 0
	g.tiles[5].owner = 1
	eq(g.winning_tiles(0), [5] as Array[int], "satu kota lagi")
	land_on(g, 5)
	check(g.apply({"do": "takeover"}), "ambil alih")
	eq([g.phase, g.winner], [RintisGame.Phase.OVER, 0], "menang satu sisi")


## Memulai putaran berikutnya dengan tantangan tertentu.
func strike(g: RintisGame, challenge_name: String) -> void:
	var id := Board.CHALLENGES.find_custom(func(c: Dictionary) -> bool: return c.name == challenge_name)
	while true:
		g.round_no = 5
		g.last_challenge = 0
		g.decks.tantangan = {"order": [id], "next": 0}
		g._new_round()
		if g.challenge >= 0:
			return


func test_challenge_ruin_hits_everyone_once() -> void:
	for name in ["Banjir", "Gempa Bumi"]:
		var g := quick_game([0, 1, 2])
		for i in [1, 2, 3]:
			g.tiles[i].owner = 0
			g.tiles[i].level = i
		g.tiles[31].owner = 1
		g.tiles[31].level = Board.MAX_LEVEL
		g.tiles[30].owner = 1
		g.tiles[30].level = 1
		g.tiles[29].owner = 2
		var cash := g.players.map(func(p: Dictionary) -> int: return p.cash)
		var worth := g.net_worth(0)
		strike(g, name)
		eq(g.tiles[1].level + g.tiles[2].level + g.tiles[3].level, 5, "satu tingkat hilang")
		if name == "Gempa Bumi":
			eq(g.tiles[3].level, 2, "yang tertinggi kena")
		eq([g.tiles[30].level, g.tiles[31].level], [0, Board.MAX_LEVEL], "Ikon Kota tahan bencana")
		eq(g.players[1].cash, cash[1] + g.board.build_cost(30) / 2, "bantuan separuh biaya")
		check(g.net_worth(0) < worth, "tetap rugi")
		eq(g.players[2].cash, cash[2], "tanpa bangunan tidak kena")
		eq(g.phase, RintisGame.Phase.ROLL, "giliran tetap dimulai")


func test_challenge_changes_prices_for_one_round() -> void:
	var g := quick_game([1, 0])
	g.tiles[31].owner = 0
	g.tiles[31].level = 1
	var rent := g.rent(31)
	var cost := g.build_cost(0, 31)
	strike(g, "Mati Lampu")
	check(g.rent(31) < rent * 0.55, "sewa separuh")
	strike(g, "Musim Mudik")
	check(g.rent(31) > rent * 1.45, "sewa naik")
	strike(g, "Harga Semen Naik")
	eq([g.rent(31), g.build_cost(0, 31)], [rent, Board.percent(cost, 150)], "biaya bangun naik")
	strike(g, "Izin Dipersulit")
	check(not g.apply({"do": "build", "tile": 31}), "tidak bisa membangun")
	g.phase = RintisGame.Phase.MANAGE
	g.apply({"do": "end_turn"})
	check(g.challenge >= 0, "pemain berikutnya juga kena")
	g.phase = RintisGame.Phase.MANAGE
	g.apply({"do": "end_turn"})
	eq([g.challenge, g.current], [-1, 0], "berakhir setelah satu putaran")
	check(g.apply({"do": "build", "tile": 31}), "bisa membangun lagi")
	eq(g.rent(31) > rent, true, "sewa normal")


func test_challenge_levy_is_proportional() -> void:
	var g := quick_game([1, 0, 2])
	for p in 3:
		g.players[p].cash = [1000, 100, 0][p]
	strike(g, "Iuran Dadakan")
	eq(g.players.map(func(p: Dictionary) -> int: return p.cash), [900, 90, 0], "10% uang tunai")


func test_challenge_schedule() -> void:
	var seen := {}
	for s in 60:
		var mode: String = Board.MODES[s % 2]
		var g := new_game(3, 20, "tantangan%d" % s, mode)
		var last := 0
		while g.phase != RintisGame.Phase.OVER:
			var before := g.round_no
			g.apply(Bot.choose(g))
			for e in g.take_events():
				if e.t != "challenge":
					continue
				seen[e.id] = true
				check(mode == Board.QUICK, "Klasik tanpa tantangan")
				check(g.round_no == before + 1 and g.round_no >= 3 and g.round_no < 20 and g.round_no - last >= 2, "jadwal")
				last = g.round_no
	eq(seen.size(), Board.CHALLENGES.size(), "semua tantangan muncul")


func test_save_without_challenges() -> void:
	var d := quick_game([0, 1]).to_dict()
	d.erase("challenge")
	d.erase("last_challenge")
	var g := RintisGame.from_dict(d)
	eq([g.challenge, g.last_challenge], [-1, 0], "simpanan versi 0.7")


func test_classic_ignores_quick_rules() -> void:
	var g := new_game(2)
	for c in 3:
		for i in g.board.cluster_tiles(c):
			g._give_tile(i, 0)
	check(g.phase != RintisGame.Phase.OVER, "Klasik tidak kenal menang cepat")
	g.players[1].char = 4
	eq(g.perk(1, "fee"), 100, "Klasik tanpa kemampuan")
	g.tiles[1].owner = 1
	land_on(g, 1)
	eq(g.phase, RintisGame.Phase.MANAGE, "Klasik tanpa ambil alih")


func test_character_perks() -> void:
	var g := quick_game([3, 1, 2, 4])
	g._move_by(0, Board.SIZE)
	eq(g.players[0].cash - RintisGame.QUICK_START_CASH, Board.percent(Board.QUICK_START_BONUS, Characters.LIST[3].value), "Pelaut")
	g.tiles[31].owner = 1
	g.tiles[31].level = 3
	var base := g.board.city_rent(31, 3)
	check(g.toll(0, 31) > base, "Juragan menerima lebih")
	check(g.toll(2, 31) < g.toll(0, 31), "Kurir membayar kurang")
	g.current = 3
	var cash: int = g.players[3].cash
	land_on(g, 12)
	eq(g.players[3].cash, cash, "Pengacara bebas pajak")
	land_on(g, 22)
	eq([g.players[3].pos, g.players[3].server], [22, -1], "Pengacara lolos dari petak Masuk Penjara")


func test_old_save_becomes_classic() -> void:
	var d := new_game(2).to_dict()
	d.v = 1
	d.erase("mode")
	d.erase("takeover")
	for pl in d.players:
		pl.erase("char")
	var g := RintisGame.from_dict(d)
	eq(g.mode, Board.CLASSIC, "mode")
	eq(g.players[0].char, g.players[0].token, "karakter")


func test_server_room() -> void:
	var g := new_game()
	land_on(g, 22)
	eq(g.players[0].pos, Board.SERVER_POS, "pindah ke Penjara")
	eq(g.phase, RintisGame.Phase.MANAGE, "giliran selesai")
	g.current = 0
	g.phase = RintisGame.Phase.ROLL
	check(g.apply({"do": "pay_server"}), "bayar keluar")
	eq(g.players[0].server, -1, "bebas")
	check(not g.apply({"do": "use_pass"}), "tidak punya Kartu Bebas Penjara")


func test_cards_all_resolve() -> void:
	for deck: String in Board.DECKS:
		for k: int in Board.DECKS[deck].size():
			var g := new_game()
			g.decks[deck].order[0] = k
			land_on(g, 2 if deck == "gotong" else 9)
			check(g.phase != RintisGame.Phase.OVER and g.payments.is_empty(), "kartu %s %d selesai" % [deck, k])


func test_bots_finish_and_save_roundtrip() -> void:
	for n in [2, 3, 4]:
		for s in 50:
			var g := new_game(n, 40, "main%d" % s, Board.MODES[s % 2])
			var steps := 0
			while g.phase != RintisGame.Phase.OVER and steps < 20000:
				if steps % 97 == 0:
					var json := JSON.stringify(JSON.from_native(g.to_dict()))
					g = RintisGame.from_dict(JSON.to_native(JSON.parse_string(json)))
				var a := Bot.choose(g)
				if not g.apply(a):
					check(false, "aksi bot tidak sah: %s fase %d" % [a, g.phase])
					return
				g.take_events()
				for pl in g.players:
					if pl.cash < 0:
						check(false, "uang negatif")
						return
				steps += 1
			check(g.phase == RintisGame.Phase.OVER, "permainan selesai")


func test_save_does_not_change_outcome() -> void:
	var a := new_game(4, 25, "sama")
	var b := new_game(4, 25, "sama")
	while a.phase != RintisGame.Phase.OVER:
		a.apply(Bot.choose(a))
	while b.phase != RintisGame.Phase.OVER:
		b = RintisGame.from_dict(JSON.to_native(JSON.parse_string(JSON.stringify(JSON.from_native(b.to_dict())))))
		b.apply(Bot.choose(b))
	eq(b.winner, a.winner, "pemenang sama")
	eq(b.rolls, a.rolls, "lemparan sama")


## Layar menghitung uang dari kejadian "cash", jadi jumlahnya harus selalu cocok,
## termasuk saat pemain yang punya bangunan bangkrut.
func test_cash_events_match_cash() -> void:
	var wrong := 0
	var bankrupt := 0
	for n in 40:
		var g := RintisGame.new()
		g.start(range(4).map(func(i: int) -> Dictionary: return {"name": "P%d" % i, "bot": true, "token": i, "char": i}), 0, "kas%d" % n, Board.MODES[n % 2])
		var shown := g.players.map(func(p: Dictionary) -> int: return p.cash)
		for s in 1500:
			for e in g.take_events():
				if e.t == "cash":
					if e.from >= 0:
						shown[e.from] -= e.amount
					if e.to >= 0:
						shown[e.to] += e.amount
				elif e.t == "bankrupt":
					bankrupt += 1
			if shown != g.players.map(func(p: Dictionary) -> int: return p.cash):
				wrong += 1
				break
			if g.phase == RintisGame.Phase.OVER:
				break
			g.apply(Bot.choose(g))
	check(bankrupt > 10, "ada pemain yang bangkrut")
	eq(wrong, 0, "permainan yang uangnya tidak cocok dengan kejadian")


func test_broken_die() -> void:
	var broken := 0
	var jail_broken := 0
	for n in 200:
		var g := new_game(2, 0, "pecah%d" % n)
		g.apply({"do": "roll"})
		var r: Dictionary = g.rolls[0]
		if r.d2 == 0:
			broken += 1
			check(r.d1 >= 1 and r.d1 <= 6, "dadu tunggal tetap 1..6")
			check(not g.can_reroll, "dadu pecah tidak bisa kembar")
		var j := new_game(2, 0, "penjara%d" % n)
		j.players[0].server = 0
		j.apply({"do": "roll"})
		if j.rolls[0].d2 == 0:
			jail_broken += 1
	check(broken > 10 and broken < 60, "dadu pecah terjadi sekitar 15%% (dapat %d/200)" % broken)
	eq(jail_broken, 0, "di penjara tidak pernah dadu pecah")


func test_maps() -> void:
	for mode in Board.MODES:
		var g := new_game(2, 0, "peta", mode, Board.KINGDOM)
		var loaded := RintisGame.from_dict(g.to_dict())
		eq(loaded.map_id, Board.KINGDOM, "peta tersimpan")
		eq(loaded.board.tiles[1].name, "Aceh", "kerajaan tetap setelah muat")
		eq(loaded.currency(300), "300 emas", "mata uang kerajaan")
		var modern := Board.of(mode)
		for i in Board.SIZE:
			eq(g.board.tiles[i].kind, modern.tiles[i].kind, "fungsi petak %d" % i)
			eq(g.board.price(i), modern.price(i), "harga petak %d" % i)
		var old := new_game(2, 0, "lama", mode).to_dict()
		old.erase("map_id")
		eq(RintisGame.from_dict(old).board, modern, "simpanan lama tetap modern")
		old.map_id = "asing"
		eq(RintisGame.from_dict(old), null, "peta tidak dikenal ditolak")


func test_royal_regions() -> void:
	for side in 4:
		var g := new_game(2, 0, "wilayah", Board.QUICK, Board.KINGDOM)
		var cities := g.board.side_cities(side)
		eq(cities.size(), [5, 7, 5, 7][side], "jumlah kerajaan")
		for i in cities:
			g.tiles[i].owner = 0
		g.tiles[cities[0]].pawned = true
		g._check_quick_win(0)
		check(g.phase != RintisGame.Phase.OVER, "wilayah tergadai belum menang")
		g.tiles[cities[0]].pawned = false
		g._check_quick_win(0)
		eq(g.end_reason, "Menguasai satu wilayah", "wilayah lengkap")
