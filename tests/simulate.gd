extends SceneTree
## Simulasi keadilan: bot identik, ukur peluang menang tiap urutan main dan karakter.
## godot --headless --path . -s tests/simulate.gd -- <jumlah> <pemain> <batas putaran> <modal tambahan, mis. 0,20,40,60> <cepat|klasik> <karakter sama untuk semua, -1 diacak> <nomor awal>


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 1000
	var n := int(args[1]) if args.size() > 1 else 4
	var limit := int(args[2]) if args.size() > 2 else 0
	var extra := args[3].split(",", false) if args.size() > 3 else PackedStringArray()
	var mode := args[4] if args.size() > 4 else Board.CLASSIC
	var only := int(args[5]) if args.size() > 5 else -1
	var first := int(args[6]) if args.size() > 6 else 0
	var wins := []
	wins.resize(n)
	wins.fill(0)
	var char_wins := {}
	var char_games := {}
	var reasons := {}
	var rounds: Array[int] = []
	var rolls := 0
	var takeovers := 0
	var challenges := 0
	var stuck := 0
	var pick := RandomNumberGenerator.new()
	pick.seed = 11 + first
	for s in games:
		var g := RintisGame.new()
		var setup := []
		var chars := range(Characters.LIST.size())
		for i in range(chars.size() - 1, 0, -1):
			var j := pick.randi() % (i + 1)
			var tmp: int = chars[i]
			chars[i] = chars[j]
			chars[j] = tmp
		for i in n:
			setup.append({"name": "B%d" % i, "bot": true, "char": chars[i] if only < 0 else only})
		g.start(setup, limit, "sim%d" % (first + s), mode)
		for i in extra.size():
			g.players[i].cash += int(extra[i])
		var steps := 0
		while g.phase != RintisGame.Phase.OVER and steps < 30000:
			var a := Bot.choose(g)
			takeovers += int(a.do == "takeover")
			g.apply(a)
			challenges += g.events.filter(func(e: Dictionary) -> bool: return e.t == "challenge").size()
			g.events.clear()
			steps += 1
		if g.phase != RintisGame.Phase.OVER:
			stuck += 1
			continue
		wins[g.winner] += 1
		for pl in g.players:
			char_games[pl.char] = char_games.get(pl.char, 0) + 1
		var w: int = g.players[g.winner].char
		char_wins[w] = char_wins.get(w, 0) + 1
		reasons[g.end_reason] = reasons.get(g.end_reason, 0) + 1
		rounds.append(g.round_no)
		rolls += g.rolls.size()
	rounds.sort()
	print("%d permainan %s, %d pemain, batas %d" % [games, mode, n, limit])
	for i in n:
		print("  urutan %d menang %.1f%%" % [i + 1, 100.0 * wins[i] / games])
	if mode == Board.QUICK and only < 0:
		for c in Characters.LIST.size():
			print("  %s menang %.1f%%" % [Characters.LIST[c].name, 100.0 * char_wins.get(c, 0) / maxi(char_games.get(c, 0), 1)])
	print("  putaran: median %d, p90 %d; rata-rata %.0f lemparan dan %.1f ambil alih, %.1f tantangan; tidak selesai %d" % [
		rounds[rounds.size() / 2], rounds[int(rounds.size() * 0.9)], float(rolls) / games, float(takeovers) / games, float(challenges) / games, stuck])
	for r: String in reasons:
		print("  %s: %.0f%%" % [r, 100.0 * reasons[r] / games])
	quit()
