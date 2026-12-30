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
	g.players[1].talent = 2  # Tabungan tidak mengubah sewa.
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
	g.players[0].cash = g.rent(31) - 20  # Masih kurang 10 setelah Proteksi.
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


## Tiap kriteria harus bisa dijalankan, cukup untuk membayar, dan tanpa langkah sia-sia.
func test_auto_sell() -> void:
	var g := new_game(2)
	for i in [1, 3, 5]:
		g.tiles[i].owner = 0
	g.tiles[1].level = 2
	g.players[0].cash = 10
	g.players[0].aid = true
	g.payments = [{"from": 0, "to": 1, "amount": 20, "why": "uji"}] as Array[Dictionary]
	g.phase = RintisGame.Phase.DEBT
	eq(AutoSell.plan(g, 0, "build")[0].do, "pawn", "bangunan dijaga")
	eq(AutoSell.plan(g, 0, "land")[0], {"do": "sell_level", "tile": 1}, "lahan dijaga")
	for rule: String in AutoSell.RULES:
		eq(AutoSell.plan(g, 0, rule).size(), 1, "satu langkah cukup " + rule)
	g.payments[0].amount = g.raisable(0) + 1
	eq(AutoSell.plan(g, 0, "build"), [] as Array[Dictionary], "semua aset pun kurang")
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for n in 300:
		g = new_game(3, 0, "jual%d" % n, Board.MODES[n % 2])
		for i in Board.SIZE:
			if g.board.is_ownable(i) and r.randf() < 0.4:
				g.tiles[i].owner = 0
				g.tiles[i].pawned = r.randf() < 0.2
				if g.board.tiles[i].kind == Board.Kind.CITY and not g.tiles[i].pawned:
					g.tiles[i].level = r.randi_range(0, 4)
		g.missions = false
		g.players[0].cash = r.randi_range(0, 50)
		var room: int = g.raisable(0) - g.players[0].cash
		if room < 1:
			continue
		g.payments = [{"from": 0, "to": 1, "amount": g.players[0].cash + r.randi_range(1, room), "why": "uji"}] as Array[Dictionary]
		g.phase = RintisGame.Phase.DEBT
		var before := JSON.stringify(g.to_dict())
		var due: int = g.payments[0].amount
		for rule: String in AutoSell.RULES:
			var steps := AutoSell.plan(g, 0, rule)
			if JSON.stringify(g.to_dict()) != before:
				check(false, "rencana mengubah permainan")
			var copy: RintisGame = RintisGame.from_dict(g.to_dict())
			var ok: bool = not steps.is_empty() and steps.all(func(a: Dictionary) -> bool: return copy.apply(a))
			ok = ok and copy.players[0].cash >= due and copy.players[0].cash - AutoSell.worth(g, steps[-1]) < due
			check(ok and copy.apply({"do": "settle"}), "rencana %s %d" % [rule, n])


func test_last_player_wins() -> void:
	var g := new_game(2)
	g.players[0].cash = 5
	g.players[0].aid = true
	g.players[0].borrowed = true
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


func test_disaster_cards() -> void:
	for mode in Board.MODES:
		for deck: String in Board.DECKS:
			var g := new_game(2, 0, "aman", mode)
			var index: int = Board.DECKS[deck].find_custom(func(c: Dictionary) -> bool: return c.get("keep") == "shield")
			check(index >= 0, "ada Kartu Bebas Bencana di " + deck)
			g.decks[deck].order[0] = index
			g._draw_card(deck)
			g = RintisGame.from_dict(g.to_dict())
			g.tiles[1].owner = 0
			g.tiles[1].level = Board.MAX_LEVEL
			strike(g, "Banjir")
			eq(g.players[0].hand.count("shield"), 1, "kartu tersimpan saat aman")
			g.tiles[1].level = 2
			var cash: int = g.players[0].cash
			strike(g, "Gempa Bumi")
			eq([g.tiles[1].level, g.players[0].cash], [2, cash], "terlindungi tanpa bantuan tunai")
			strike(g, "Banjir")
			eq(g.tiles[1].level, 1, "perlindungan sekali pakai")


func test_challenge_schedule() -> void:
	var seen := {Board.CLASSIC: {}, Board.QUICK: {}}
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
				seen[mode][e.id] = true
				check(g.round_no == before + 1 and g.round_no >= 3 and g.round_no < 20 and g.round_no - last >= 2, "jadwal")
				last = g.round_no
	for mode in Board.MODES:
		eq(seen[mode].size(), Board.CHALLENGES.size(), "semua tantangan muncul di " + mode)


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


func test_mission_deal_and_progress() -> void:
	for mode in Board.MODES:
		for map_id: String in Board.MAP_NAMES:
			var g := new_game(4, 20, "misi", mode, map_id)
			var loaded := RintisGame.from_dict(g.to_dict())
			var ids := {}
			for p in g.alive():
				var id: String = g.players[p].quest.id
				ids[id] = true
				check(not g.quick() or id != "transport", "transportasi hanya Klasik")
				eq(loaded.players[p].quest, g.players[p].quest, "misi tersimpan")
			eq(ids.size(), 4, "setiap pemain dapat misi berbeda")
	for id: String in ["cities", "buildings", "transport", "cash"]:
		var g := new_game(2)
		var pl := g.players[0]
		pl.quest = {"id": id, "done": false}
		match id:
			"cash": pl.cash = 2000
			"cities":
				for i in [1, 3, 4, 7, 8]:
					g.tiles[i].owner = 0
				g.tiles[8].pawned = true
				eq(g.mission_progress(0), 4, "gadai tidak dihitung")
				g.tiles[8].pawned = false
			"buildings":
				for i in [1, 3, 4]:
					g.tiles[i].owner = 0
					g.tiles[i].level = 3
			"transport":
				for i in [5, 19, 27]:
					g.tiles[i].owner = 0
		var before: int = pl.cash
		g._check_missions()
		g._check_missions()
		eq([pl.quest.done, pl.cash], [true, before + RintisGame.REWARD], "satu hadiah " + id)
	var off := RintisGame.new()
	off.start([{"name": "A", "bot": false}, {"name": "B", "bot": false}], 0, "opsi", Board.QUICK, Board.MODERN, 2, false)
	check(not off.players[0].has("quest"), "opsi misi mati")
	var old := off.to_dict()
	old.erase("missions")
	for key: String in RintisGame.FINANCES:
		old.players[0].erase(key)
	var loaded := RintisGame.from_dict(old)
	check(not loaded.missions and loaded.players[0].loan == 0, "simpanan sebelum ada misi dan bank")


func test_no_rent_mission() -> void:
	var g := new_game(2, 3)
	g.frequency = 0
	g.players[0].quest = {"id": "safe", "done": false, "streak": 2}
	g.tiles[1].owner = 1
	land_on(g, 1)
	g.apply({"do": "end_turn"})
	eq(g.mission_progress(0), 0, "membayar sewa memutus rentetan")
	g.players[1].quest = {"id": "safe", "done": false}
	g.players[1].hand = ["rent"]
	g.tiles[3].owner = 0
	land_on(g, 3)
	g.apply({"do": "end_turn"})
	eq(g.mission_progress(1), 1, "bebas sewa tidak memutus rentetan")
	g.players[1].cash = 900
	g.players[0].cash = 1000
	for k in 4:
		g.phase = RintisGame.Phase.MANAGE
		check(g.apply({"do": "end_turn"}), "akhir giliran")
	eq([g.players[1].quest.done, g.players[1].cash, g.winner], [true, 1050, 1], "hadiah putaran terakhir dihitung sebelum peringkat")


func test_bank_and_aid() -> void:
	var g := new_game(2)
	var pl := g.players[0]
	pl.quest = {"id": "cash", "done": false}
	pl.cash = 1900
	check(not g.apply({"do": "aid"}), "bantuan hanya saat kurang bayar")
	check(g.apply({"do": "borrow"}), "pinjam dari bank")
	check(not g.apply({"do": "borrow"}), "tidak boleh pinjam dua kali")
	eq([pl.cash, pl.loan, g.net_worth(0), pl.quest.done], [2100, 220, 1880, false], "utang dan bunga dikurangi")
	g = RintisGame.from_dict(g.to_dict())
	pl = g.players[0]
	g._move_by(0, Board.SIZE)
	eq([pl.cash, pl.loan], [2190, 110], "angsuran pertama")
	g._move_by(0, Board.SIZE)
	eq([pl.cash, pl.loan], [2280, 0], "angsuran terakhir")
	check(not g.apply({"do": "borrow"}) and not g.apply({"do": "repay"}), "limit tetap setelah lunas")
	g = new_game(2)
	g.players[0].cash = 0
	land_on(g, 11)
	eq(g.phase, RintisGame.Phase.DEBT, "kesempatan sebelum bangkrut")
	check(g.apply({"do": "aid"}) and g.apply({"do": "settle"}), "bantuan menutup pajak")
	land_on(g, 11)
	check(not g.apply({"do": "aid"}), "bantuan sekali")
	check(g.apply({"do": "borrow"}) and g.apply({"do": "settle"}), "pinjaman menyelamatkan")
	g.players[0].cash = 220
	check(g.apply({"do": "repay"}), "lunasi lebih awal")
	eq([g.players[0].cash, g.players[0].loan], [0, 0], "pelunasan termasuk bunga")
	g.players[0].loan = 220
	g.players[1].out = true
	eq(g.ranking()[0], 0, "pemain aktif tetap di atas pemain bangkrut")


func test_owner_auction() -> void:
	for mode in Board.MODES:
		var g := new_game(3, 20, "jual", mode)
		var sale := {"do": "auction", "tile": 1}
		check(not g.apply(sale), "bukan milik sendiri")
		g.tiles[1].owner = 0
		g.tiles[1].pawned = true
		check(not g.apply(sale), "tidak boleh lelang gadai")
		g.tiles[1].pawned = false
		g.tiles[1].level = 1
		check(not g.apply(sale), "jual bangunan dulu")
		g.tiles[1].level = 0
		var before: int = g.players[0].cash
		var buyer: int = g.players[1].cash
		check(g.apply(sale), "lelang sendiri")
		check(0 not in g.auction.active and g.min_bid() == g.board.pawn_value(1) + 10, "batas lelang")
		check(not g.apply({"do": "borrow"}), "dilarang pinjam saat menawar")
		g = RintisGame.from_dict(g.to_dict())
		check(g.apply({"do": "bid", "amount": 90}) and g.apply({"do": "pass_bid"}), "tutup lelang")
		eq([g.players[0].cash, g.players[1].cash, g.tiles[1].owner, g.phase], [before + 90, buyer - 90, 1, RintisGame.Phase.ROLL], "hasil dan giliran lelang")
		g.tiles[3].owner = 0
		check(not g.apply({"do": "auction", "tile": 3}), "maksimal sekali per putaran")
	for sold in [true, false]:
		var g := new_game(2)
		g.players[1].cash = 0
		g.players[1].aid = true
		g.players[1].borrowed = true
		g.tiles[1].owner = 1
		g._owe(1, -1, 100, "Uji")
		g._process_payments()
		check(g.apply({"do": "auction", "tile": 1}), "lelang untuk melunasi tagihan pemain lain")
		if sold:
			check(g.apply({"do": "bid", "amount": 110}), "jual ke lawan")
			eq([g.phase, g.actor()], [RintisGame.Phase.DEBT, 1], "kembali ke penanggung utang")
			check(g.apply({"do": "settle"}), "bayar setelah lelang")
			eq(g.players[1].cash, 10, "sisa setelah bayar")
		else:
			g.apply({"do": "pass_bid"})
			eq(g.phase, RintisGame.Phase.OVER, "gagal lelang tanpa jalan keluar tidak macet")


func test_recovery_card() -> void:
	var g := new_game(3)
	g.players[0].cash = 50
	g.round_no = 2
	g._rescue_card(0)
	check(not g.players[0].rescue, "belum putaran tiga")
	g.round_no = 3
	for n in 50:
		g._rescue_card(1)
		g._rescue_card(0)
	check(not g.players[1].rescue, "hanya pemain terbawah")
	eq([g.players[0].rescue, g.players[0].cash], [true, 200], "kartu pemulihan hanya sekali")


func test_inventory_rules() -> void:
	var g := new_game()
	var pl := g.players[0]
	pl.hand = ["half", "free", "travel"]
	var cash: int = pl.cash
	var first: int = Board.DECKS.inovasi.find_custom(func(c: Dictionary) -> bool: return c.has("keep"))
	g.decks.inovasi.order[0] = first
	g._draw_card("inovasi")
	eq([pl.hand.size(), pl.cash], [3, cash + 50], "inventori penuh")
	g.tiles[1].owner = 0
	g.tiles[3].owner = 0
	var cost := Board.percent(g.build_cost(0, 1), 50)
	for invalid in [{"card": "travel", "tile": 2}, {"card": "travel", "tile": 99}, {"card": "free", "tile": 7}, {"card": "rent", "tile": 1}, {"card": "travel"}]:
		invalid["do"] = "use_card"
		check(not g.apply(invalid), "tolak target yang tidak sah")
	eq(pl.hand, ["half", "free", "travel"], "aksi ditolak tidak membuang kartu")
	pl.cash = cost
	check(g.apply({"do": "use_card", "card": "half", "tile": 1}), "pakai subsidi")
	eq([g.tiles[1].level, pl.cash], [1, 0], "biaya subsidi")
	check(g.apply({"do": "use_card", "card": "free", "tile": 3}), "renovasi tanpa uang")
	eq([g.tiles[3].level, pl.cash], [1, 0], "renovasi gratis")
	pl.pos = 31
	check(g.apply({"do": "use_card", "card": "travel", "tile": 7}), "pilih tujuan")
	eq([pl.pos, pl.cash, pl.hand, g.phase], [7, g.start_bonus(), [], RintisGame.Phase.BUY], "tiket melewati Mulai")
	pl.hand = ["travel"]
	check(not g.apply({"do": "use_card", "card": "travel", "tile": 8}), "hanya sebelum dadu")


func test_auto_cards() -> void:
	var g := new_game()
	var pl := g.players[0]
	var cash: int = pl.cash
	pl.hand = ["tax", "rent", "insurance"]
	g.tiles[1].owner = 1
	g.tiles[1].pawned = true
	land_on(g, 1)
	eq(pl.hand.size(), 3, "sewa nol tidak menghabiskan kartu")
	g.tiles[1].pawned = false
	land_on(g, 1)
	land_on(g, 11)
	eq([pl.hand, pl.cash], [["insurance"], cash], "bebas sewa dan pajak")
	g.tiles[3].owner = 0
	g.tiles[3].level = 3
	strike(g, "Kebakaran")
	eq([pl.hand, g.tiles[3].level], [["shield"], 3], "asuransi melindungi satu kejadian penuh")
	strike(g, "Angin Puting Beliung")
	eq([pl.hand, g.tiles[3].level], [[], 3], "perlindungan kedua")
	strike(g, "Kebakaran")
	eq([g.tiles[3].level, pl.cash], [1, cash + g.board.build_cost(3)], "bantuan dua tingkat")
	strike(g, "Kebakaran")
	eq(g.tiles[3].level, 0, "kerusakan tidak di bawah nol")
	var old := g.to_dict()
	old.players[0].erase("hand")
	old.players[0].passes = 2
	old.players[0].shields = 2
	old.erase("frequency")
	g = RintisGame.from_dict(old)
	eq([g.frequency, g.players[0].hand, g.players[0].cash], [2, ["pass", "pass", "shield"], pl.cash + 50], "migrasi kartu lama")


func test_frequency_and_new_events() -> void:
	var counts := []
	for f in Board.FREQUENCIES.size():
		var g := new_game(3, 400)
		g.frequency = f
		var count := 0
		for n in range(1, 401):
			g.round_no = n
			g._new_round()
			if g.last_challenge == n:
				count += 1
				check(n >= 3 and n < 400, "batas putaran peristiwa")
		counts.append(count)
	eq(counts[0], 0, "mati")
	check(counts[1] > 0 and counts[1] < counts[2] and counts[2] < counts[3], "urutan frekuensi")
	var g := new_game(2)
	g.frequency = 0
	g.decks.gotong.order[0] = Board.DECKS.gotong.find_custom(func(c: Dictionary) -> bool: return c.get("keep") == "shield")
	g._draw_card("gotong")
	eq([g.players[0].hand, g.players[0].cash], [[], RintisGame.START_CASH + 50], "tanpa kartu bencana saat mati")
	g.frequency = 3
	strike(g, "Gunung Meletus")
	var i := g.board.cluster_tiles(g.closed_cluster)[0]
	g.tiles[i].owner = 0
	eq(g.rent(i), 0, "wilayah terdampak")
	g = RintisGame.from_dict(g.to_dict())
	eq([g.frequency, g.rent(i)], [3, 0], "status wilayah dan frekuensi tersimpan")
	strike(g, "Ledakan Ekonomi")
	eq(g.rent(i), g.board.city_rent(i, 0) * 2, "sewa pulih dan berlipat")
	strike(g, "Krisis Ekonomi")
	eq(g.rent(i), Board.percent(g.board.city_rent(i, 0), 50), "sewa krisis")
	strike(g, "Program Pembangunan")
	eq(g.build_cost(0, i), Board.percent(g.board.build_cost(i), 50), "pembangunan murah")
	var cash: int = g.players[1].cash
	strike(g, "Festival Nasional")
	eq(g.players[1].cash, cash + 100, "bonus festival")
	strike(g, "Pandemi")
	g.round_no += 1
	g._new_round()
	eq(g.challenge_percent("rent"), 75, "pandemi putaran kedua")
	g.round_no += 1
	g.round_limit = g.round_no
	g._new_round()
	eq(g.challenge, -1, "pandemi selesai")


func test_cards_all_resolve() -> void:
	for deck: String in Board.DECKS:
		eq(Board.DECKS[deck].size(), 30, "jumlah kartu " + deck)
		eq(Board.ROYAL_CARDS[deck].size(), 30, "jumlah kartu kerajaan " + deck)
		for mode in Board.MODES:
			for map_id: String in Board.MAP_NAMES:
				for k: int in Board.DECKS[deck].size():
					var g := new_game(3, 0, "uji", mode, map_id)
					g.decks[deck].order[0] = k
					var tile := g.board.tiles.find_custom(func(t: Dictionary) -> bool: return t.get("deck") == deck)
					land_on(g, tile)
					check(g.phase != RintisGame.Phase.OVER and g.payments.is_empty(), "kartu %s %d selesai" % [deck, k])
					var card: Dictionary = Board.DECKS[deck][k]
					if card.has("keep"):
						eq(g.players[0].hand, [card.keep], "kartu masuk inventori")
					if card.has("reroll"):
						eq(g.phase, RintisGame.Phase.ROLL, "lemparan tambahan")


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


func test_talent_limits() -> void:
	for id in 6:
		var g := new_game()
		var pl := g.players[0]
		eq(pl.talent, 0, "Proteksi bawaan")
		pl.talent = id
		var before: int = pl.cash
		var branch := id >> 1
		g._talent(0, (branch + 1) % 3, 100)
		g._talent(0, branch, 0)
		eq(pl.uses, 0, "tanpa transaksi yang sesuai")
		g._talent(0, branch, 99)
		var restored := RintisGame.from_dict(g.to_dict())
		for i in 3:
			restored._talent(0, branch, 99)
		eq(restored.players[0].cash - before, 12 if id % 2 else 10, "batas hadiah setelah muat")
		eq(restored.players[0].uses, 1 + id % 2, "batas pemakaian")
	var rent := new_game()
	rent.tiles[1].owner = 1
	var owner_cash: int = rent.players[1].cash
	var tenant_cash: int = rent.players[0].cash
	land_on(rent, 1)
	eq(rent.players[1].cash - owner_cash, rent.rent(1), "pemilik tetap menerima penuh")
	eq(rent.players[0].cash, tenant_cash, "Proteksi paling banyak sebesar sewa")


## Muka v harus benar-benar menghadap atas dan berlubang v titik.
func test_die_models() -> void:
	for skin: String in Models.SKINS:
		var die := Models.die(skin)
		for v in range(1, 7):
			var up := Models.die_basis(v)
			var pips := {}
			for s in range(1, die.get_surface_count()):
				var a := die.surface_get_arrays(s)
				for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
					var q := up * p
					# Hanya dasar lubang, karena titik muka 1 lebih lebar.
					if q.y > 0.38 and q.y < 0.45 and maxf(absf(q.x), absf(q.z)) < 0.3:
						pips[Vector2i(roundi(q.x / 0.22), roundi(q.z / 0.22))] = true
			eq(pips.size(), v, "titik dadu %s %d" % [skin, v])
		check(is_equal_approx(Models.dice_cup(skin).get_aabb().end.y, 1.72), "tinggi mulut gelas " + skin)


## Semua skin petak berukuran sama supaya teks, pita, dan bidak tetap pas.
func test_tile_models() -> void:
	for skin: String in Models.BOARD_SKINS:
		for map_id: String in Board.MAP_NAMES:
			var id := "petak %s %s" % [skin, map_id]
			var mesh := Models.tile(skin, map_id)
			var face := mesh.surface_find_by_name("muka")
			check(face >= 0, id + " tanpa bagian muka")
			if face < 0:
				continue
			var box := mesh.get_aabb()
			check(absf(box.position.y + 0.08) < 0.001 and absf(box.end.y - 0.12) < 0.001, id + " tinggi")
			check(absf(box.size.z - 2.12) < 0.001, id + " panjang")
			var limit := 2.12 if map_id == Board.MODERN else 2.41
			check(box.size.x > 2.1 and box.size.x < limit + 0.001, id + " lebar")
			var low := INF
			for p: Vector3 in mesh.surface_get_arrays(face)[Mesh.ARRAY_VERTEX]:
				low = minf(low, p.y)
			check(absf(low - 0.08) < 0.001, id + " tinggi muka")


## Garis luar pulau harus sama dengan yang dipakai air dan perahu.
func test_island_model() -> void:
	var box := Models.scenery("pulau_modern").get_aabb()
	check(absf(box.end.x - World.ISLAND.x) < 0.001 and absf(box.end.z - World.ISLAND.y) < 0.001, "ukuran pulau")
	check(absf(box.end.y) < 0.001, "tinggi bibir pulau")


## Aturan di docs/model-sculta.md yang bisa diperiksa mesin.
func test_sculta_files() -> void:
	const DIR := "res://assets/models/"
	for file in DirAccess.get_files_at(DIR):
		var id := file.get_basename()
		if file.ends_with(".glb"):
			check(FileAccess.file_exists(DIR + id + ".sculta"), file + " tanpa skrip")
		if not file.ends_with(".sculta"):
			continue
		if not ResourceLoader.exists(DIR + id + ".glb"):
			check(false, id + " belum dibuat atau diimpor")
			continue
		check(FileAccess.get_file_as_string(DIR + file).contains("--out %s.glb %s" % [id, file]), file + " tanpa perintah pembuat")
		var root := (load(DIR + id + ".glb") as PackedScene).instantiate()
		var parts := root.find_children("*", "MeshInstance3D", true, false)
		eq(parts.size(), 1, id + " harus satu bagian")
		var mesh: ArrayMesh = parts[0].mesh
		var faces := mesh.get_faces().size() / 3
		check(faces <= 10000, "%s terlalu berat: %d segitiga" % [id, faces])
		check(mesh.get_surface_count() <= 5, id + " lebih dari 5 warna")
		root.free()


func test_skin_saved() -> void:
	var a := Account.new()
	a.restore({"id": "x", "name": "Ani"})
	eq(a.skin, "kayu", "simpanan lama tanpa skin")
	a.skin = "batik"
	var b := Account.new()
	b.restore(JSON.parse_string(JSON.stringify(a.to_dict())))
	eq([b.id, b.display_name, b.skin], ["x", "Ani", "batik"], "akun setelah muat")
	b.restore({"id": "x", "skin": "hilang"})
	eq(b.skin, "kayu", "skin tak dikenal")
	a.free()
	b.free()
