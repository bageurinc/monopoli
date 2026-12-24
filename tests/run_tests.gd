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


func new_game(n := 3, limit := 0, s := "uji") -> RintisGame:
	var g := RintisGame.new()
	var setup := []
	for i in n:
		setup.append({"name": "P%d" % i, "bot": true})
	g.start(setup, limit, s)
	return g


func land_on(g: RintisGame, i: int) -> void:
	g.players[g.current].pos = i
	g._land()


func test_board() -> void:
	eq(Board.TILES.size(), Board.SIZE, "jumlah petak")
	for c in Board.CLUSTERS.size():
		eq(Board.cluster_tiles(c).size(), 3, "kota per kluster")
	eq(Board.TILES[Board.SERVER_POS].kind, Board.Kind.SERVER, "posisi Ruang Server")
	for i in Board.SIZE:
		if Board.TILES[i].kind == Board.Kind.CITY:
			for l in Board.MAX_LEVEL:
				check(Board.city_rent(i, l + 1) > Board.city_rent(i, l), "sewa naik tiap tingkat")
			check(Board.redeem_cost(i) > Board.pawn_value(i), "tebus lebih mahal dari gadai")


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
	eq(g.players[0].cash, RintisGame.START_CASH - Board.build_cost(1) + Board.build_cost(1) / 2, "harga jual setengah")
	var bare := g.rent(3)
	g.tiles[4].owner = 0
	eq(g.rent(3), bare * 2, "kluster lengkap dua kali lipat")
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


func test_server_room() -> void:
	var g := new_game()
	land_on(g, 22)
	eq(g.players[0].pos, Board.SERVER_POS, "pindah ke Ruang Server")
	eq(g.phase, RintisGame.Phase.MANAGE, "giliran selesai")
	g.current = 0
	g.phase = RintisGame.Phase.ROLL
	check(g.apply({"do": "pay_server"}), "bayar keluar")
	eq(g.players[0].server, -1, "bebas")
	check(not g.apply({"do": "use_pass"}), "tidak punya Kartu Cadangan")


func test_cards_all_resolve() -> void:
	for deck: String in Board.DECKS:
		for k: int in Board.DECKS[deck].size():
			var g := new_game()
			g.decks[deck].order[0] = k
			land_on(g, 2 if deck == "gotong" else 9)
			check(g.phase != RintisGame.Phase.OVER and g.payments.is_empty(), "kartu %s %d selesai" % [deck, k])


func test_bots_finish_and_save_roundtrip() -> void:
	for n in [2, 3, 4]:
		for s in 25:
			var g := new_game(n, 40, "main%d" % s)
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
