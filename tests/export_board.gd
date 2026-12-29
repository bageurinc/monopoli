extends SceneTree
## Menulis papan dan kartu dari scripts/core/board.gd ke cloudflare/board.json,
## supaya server memakai data yang sama. Jalankan setiap kali board.gd berubah:
## godot --headless --path . -s tests/export_board.gd


func _init() -> void:
	var boards := {}
	for mode in Board.MODES:
		boards[mode] = _tiles(Board.of(mode))
	var data := {
		"kind": Board.Kind, "server_pos": Board.SERVER_POS, "start_bonus": Board.START_BONUS, "quick_start_bonus": Board.QUICK_START_BONUS,
		"server_fee": Board.SERVER_FEE, "max_level": Board.MAX_LEVEL, "level_names": Board.LEVEL_NAMES,
		"net_rent": Board.NET_RENT, "clusters": Board.CLUSTERS.size(),
		"sides": Board.SIDES.map(func(s: Vector2i) -> Array: return [s.x, s.y]),
		"takeover_factor": RintisGame.TAKEOVER_FACTOR, "win_clusters": RintisGame.WIN_CLUSTERS,
		"characters": Characters.LIST.map(func(c: Dictionary) -> Dictionary: return {"perk": c.perk, "value": c.value}),
		"royal": {"names": Board.ROYAL_TILES, "levels": Board.ROYAL_LEVELS, "cards": Board.ROYAL_CARDS, "challenges": Board.ROYAL_CHALLENGES},
		"missions": RintisGame.MISSIONS, "finances": RintisGame.FINANCES,
		"loan": RintisGame.LOAN, "loan_due": RintisGame.LOAN_DUE, "installment": RintisGame.INSTALLMENT,
		"aid": RintisGame.AID, "reward": RintisGame.REWARD,
		"hand_names": Board.HAND_NAMES, "hand_limit": Board.HAND_LIMIT, "frequencies": Board.FREQUENCIES,
		"boards": boards, "decks": Board.DECKS, "challenges": Board.CHALLENGES,
		"challenge_from": RintisGame.CHALLENGE_FROM, "challenge_gap": RintisGame.CHALLENGE_GAP,
	}
	var f := FileAccess.open("res://cloudflare/board.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t", false) + "\n")
	quit()


func _tiles(board: Board) -> Array:
	var out := []
	for i in Board.SIZE:
		var t := board.tiles[i].duplicate()
		t.erase("icon")
		if board.is_ownable(i):
			t.build = board.build_cost(i)
			t.pawn = board.pawn_value(i)
			t.redeem = board.redeem_cost(i)
		if t.kind == Board.Kind.CITY:
			t.rent = range(Board.MAX_LEVEL + 1).map(func(l: int) -> int: return board.city_rent(i, l))
		out.append(t)
	return out
