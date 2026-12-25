extends SceneTree
## Jalankan: godot --headless --path . -s tests/damdas_tests.gd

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


func new_game() -> DamdasGame:
	var g := DamdasGame.new()
	g.start([{"name": "Merah", "bot": false}, {"name": "Biru", "bot": true}])
	return g


func node_at(c: int, r: int) -> int:
	return DamdasGame.POINTS.find(Vector2i(c, r))


func test_graph_and_initial_setup() -> void:
	var g := new_game()
	eq(DamdasGame.POINTS.size(), 37, "total 37 titik")
	eq(g.piece_count(0), 16, "Pemain 0 mulai dengan 16 bidak")
	eq(g.piece_count(1), 16, "Pemain 1 mulai dengan 16 bidak")
	# Baris tengah (r=4) harus kosong semua.
	for c in 5:
		eq(g.board[node_at(c, 4)], 0, "baris tengah (%d,4) kosong" % c)
	# Simetri graf: jika b tetangga a, maka a tetangga b.
	for a in DamdasGame.NODE_COUNT:
		check(not DamdasGame.ADJ[a].is_empty(), "titik %d terhubung" % a)
		for b: int in DamdasGame.ADJ[a]:
			check(a in DamdasGame.ADJ[b], "koneksi %d-%d simetris" % [a, b])
	# Cek koneksi gunung ke gerbang (2,2) dan (2,6).
	var north_gate := node_at(2, 2)
	check(node_at(1, 1) in DamdasGame.ADJ[north_gate], "gerbang utara ke (1,1)")
	check(node_at(2, 1) in DamdasGame.ADJ[north_gate], "gerbang utara ke (2,1)")
	check(node_at(3, 1) in DamdasGame.ADJ[north_gate], "gerbang utara ke (3,1)")
	var south_gate := node_at(2, 6)
	check(node_at(1, 7) in DamdasGame.ADJ[south_gate], "gerbang selatan ke (1,7)")
	check(node_at(2, 7) in DamdasGame.ADJ[south_gate], "gerbang selatan ke (2,7)")
	check(node_at(3, 7) in DamdasGame.ADJ[south_gate], "gerbang selatan ke (3,7)")


func test_normal_move_and_no_backward() -> void:
	var g := new_game()
	g.board.fill(0)
	var mid := node_at(2, 4)
	g.board[mid] = 1  # bidak biasa P0
	g.board[node_at(0, 0)] = -1  # bidak P1 jauh
	var steps := g.steps_from(mid)
	check(node_at(2, 3) in steps, "P0 boleh maju")
	check(node_at(1, 3) in steps, "P0 boleh serong maju")
	check(node_at(1, 4) in steps, "P0 boleh menyamping")
	check(node_at(2, 5) not in steps, "bidak biasa P0 tidak boleh mundur")
	check(node_at(1, 5) not in steps, "bidak biasa P0 tidak boleh serong mundur")
	# Jika jadi Raja, boleh mundur.
	g.board[mid] = 2
	steps = g.steps_from(mid)
	check(node_at(2, 5) in steps, "Raja P0 boleh mundur")
	check(node_at(1, 5) in steps, "Raja P0 boleh serong mundur")


func test_king_promotion_in_enemy_mountain() -> void:
	var g := new_game()
	g.board.fill(0)
	var gate := node_at(2, 2)
	var mountain := node_at(2, 1)
	g.board[gate] = 1
	g.board[node_at(0, 0)] = -1
	check(g.apply({"do": "move", "from": gate, "to": mountain}), "masuk gunung lawan")
	eq(g.board[mountain], 2, "naik pangkat jadi Raja")


func test_multi_jump_capture() -> void:
	var g := new_game()
	g.board.fill(0)
	var p0 := node_at(2, 6)
	var e1 := node_at(2, 5)
	var mid := node_at(2, 4)
	var e2 := node_at(2, 3)
	var dst := node_at(2, 2)
	var e3 := node_at(0, 0)
	g.board[p0] = 1
	g.board[e1] = -1
	g.board[e2] = -1
	g.board[e3] = -1
	check(g.apply({"do": "jump", "from": p0, "to": mid}), "lompatan pertama")
	eq(g.board[e1], 0, "bidak lawan 1 dimakan")
	eq(g.chain_pos, mid, "masuk mode makan beruntun")
	eq(g.current, 0, "masih giliran P0")
	check(g.apply({"do": "jump", "from": mid, "to": dst}), "lompatan kedua")
	eq(g.board[e2], 0, "bidak lawan 2 dimakan")
	eq(g.chain_pos, -1, "rantai makan selesai")
	eq(g.current, 1, "pindah giliran ke P1")


func test_ndam_rule() -> void:
	var g := new_game()
	g.board.fill(0)
	var a := node_at(2, 5)
	var enemy := node_at(2, 4)
	var side := node_at(1, 5)
	g.board[a] = 1
	g.board[enemy] = -1
	g.board[node_at(0, 0)] = -1
	# P0 punya lompatan (2,5)->(2,3), tapi memilih geser ke (1,5) -> kena ndam!
	check(g.apply({"do": "move", "from": a, "to": side}), "langkah biasa padahal bisa makan")
	eq(g.current, 1, "giliran P1")
	check(side in g.ndam_targets, "bidak pelanggar masuk daftar ndam")
	# P1 mengambil ndam sebelum melangkah.
	check(g.apply({"do": "ndam", "at": side}), "P1 mengeksekusi ndam")
	eq(g.board[side], 0, "bidak pelanggar terangkat")
	check(g.over and g.winner == 1, "P1 menang karena bidak P0 habis setelah ndam")


func test_ndam_expires_if_not_taken() -> void:
	var g := new_game()
	g.board.fill(0)
	var a := node_at(2, 5)
	var enemy := node_at(2, 4)
	var side := node_at(1, 5)
	g.board[a] = 1
	g.board[node_at(4, 6)] = 1
	g.board[enemy] = -1
	g.board[node_at(0, 0)] = -1
	g.apply({"do": "move", "from": a, "to": side})
	check(side in g.ndam_targets, "ndam tersedia")
	# P1 memilih langsung melangkah bidak lain tanpa ndam -> kesempatan ndam terhadap P0 hangus.
	check(g.apply({"do": "move", "from": node_at(0, 0), "to": node_at(2, 0)}), "P1 langsung melangkah")
	check(side not in g.ndam_targets, "ndam terhadap P0 hangus setelah dilewatkan")
	eq(g.board[side], 1, "bidak P0 tetap aman")


func test_save_roundtrip() -> void:
	var g := new_game()
	g.apply({"do": "move", "from": node_at(2, 5), "to": node_at(2, 4)})
	var raw := JSON.stringify(g.to_dict())
	var loaded := DamdasGame.from_dict(JSON.parse_string(raw))
	eq(loaded.board, g.board, "papan sama setelah simpan/muat")
	eq(loaded.current, g.current, "giliran sama")
	eq(loaded.turn_count, g.turn_count, "jumlah langkah sama")


func test_bots_play_valid_game_to_completion() -> void:
	var g := DamdasGame.new()
	g.start([{"name": "Bot A", "bot": true}, {"name": "Bot B", "bot": true}])
	var steps := 0
	while not g.over and steps < 250:
		var a := DamdasBot.choose(g)
		if not g.apply(a):
			check(false, "aksi bot tidak sah: %s" % [a])
			return
		g.take_events()
		steps += 1
	check(g.over, "permainan bot selesai dalam <= 250 langkah (langkah: %d)" % steps)
