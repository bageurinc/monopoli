extends SceneTree
## Merekam permainan acak untuk dibandingkan dengan aturan server:
## godot --headless --path . -s tests/parity.gd && node tests/parity.test.mjs
## Tiap langkah berisi pilihan bot, aksi yang dijalankan (kadang acak dan tidak
## sah), hasilnya, dan sidik keadaan sesudahnya.

const KINDS: Array[String] = ["roll", "pay_server", "use_pass", "buy", "decline", "bid", "pass_bid", "build",
	"sell_level", "pawn", "redeem", "settle", "offer", "accept", "reject", "end_turn", "takeover", "skip_takeover", "borrow", "repay", "aid", "auction"]


func _init() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var games := []
	for k in 120:
		var n := 2 + k % 3
		var wild := [0.0, 0.3, 0.7][k / 3 % 3] as float
		var g := RintisGame.new()
		var setup := []
		for i in n:
			setup.append({"name": "P%d" % i, "bot": i > 0, "token": i, "talent": (k + i) % 6, "char": (i * 5 + k) % Characters.LIST.size()})
		var limit := [0, 15, 25][k % 3] as int
		var mode := Board.MODES[k / 9 % 2]
		var map_id := Board.KINGDOM if k / 18 % 2 else Board.MODERN
		g.start(setup, limit, "paritas%d" % k, mode, map_id, k % 4, k % 5 != 0)
		var steps := []
		while g.phase != RintisGame.Phase.OVER and steps.size() < 1500:
			var bot := Bot.choose(g)
			var a := bot
			if r.randf() < wild:
				a = {"do": KINDS[r.randi() % KINDS.size()], "tile": r.randi() % Board.SIZE, "amount": r.randi_range(-5, 400)}
			var ok := g.apply(a)
			steps.append([bot, a, ok, _digest([g.to_dict(), g.take_events()])])
		games.append({"missions": g.missions, "frequency": g.frequency, "map_id": map_id, "mode": mode, "setup": setup, "limit": limit, "seed": "paritas%d" % k, "steps": steps})
	DirAccess.make_dir_recursive_absolute("res://build")
	FileAccess.open("res://build/parity.json", FileAccess.WRITE).store_string(JSON.stringify(games))
	quit()


static func _digest(v: Variant) -> String:
	return JSON.stringify(v, "", true).sha256_text().left(16)
