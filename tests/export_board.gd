extends SceneTree
## Menulis papan dan kartu dari scripts/core/board.gd ke cloudflare/board.json,
## supaya server memakai data yang sama. Jalankan setiap kali board.gd berubah:
## godot --headless --path . -s tests/export_board.gd


func _init() -> void:
	var tiles := []
	for i in Board.SIZE:
		var t: Dictionary = Board.TILES[i].duplicate()
		t.erase("icon")
		if Board.is_ownable(i):
			t.build = Board.build_cost(i)
			t.pawn = Board.pawn_value(i)
			t.redeem = Board.redeem_cost(i)
		if t.kind == Board.Kind.CITY:
			t.rent = range(Board.MAX_LEVEL + 1).map(func(l: int) -> int: return Board.city_rent(i, l))
		tiles.append(t)
	var data := {
		"kind": Board.Kind, "server_pos": Board.SERVER_POS, "start_bonus": Board.START_BONUS,
		"server_fee": Board.SERVER_FEE, "max_level": Board.MAX_LEVEL, "level_names": Board.LEVEL_NAMES,
		"net_rent": Board.NET_RENT, "tiles": tiles, "decks": Board.DECKS,
	}
	var f := FileAccess.open("res://cloudflare/board.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t", false) + "\n")
	quit()
