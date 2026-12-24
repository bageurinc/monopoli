extends SceneTree
## Simulasi keadilan: bot identik, ukur peluang menang tiap urutan main.
## godot --headless --path . -s tests/simulate.gd -- <jumlah> <pemain> <batas putaran> <modal tambahan, mis. 0,20,40,60>


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 1000
	var n := int(args[1]) if args.size() > 1 else 4
	var limit := int(args[2]) if args.size() > 2 else 0
	var extra := args[3].split(",") if args.size() > 3 else PackedStringArray()
	var wins := []
	wins.resize(n)
	wins.fill(0)
	var rounds: Array[int] = []
	var knockouts := 0
	var stuck := 0
	for s in games:
		var g := RintisGame.new()
		var setup := []
		for i in n:
			setup.append({"name": "B%d" % i, "bot": true})
		g.start(setup, limit, "sim%d" % s)
		for i in extra.size():
			g.players[i].cash += int(extra[i])
		var steps := 0
		while g.phase != RintisGame.Phase.OVER and steps < 30000:
			g.apply(Bot.choose(g))
			g.events.clear()
			steps += 1
		if g.phase != RintisGame.Phase.OVER:
			stuck += 1
			continue
		wins[g.winner] += 1
		rounds.append(g.round_no)
		knockouts += int(g.alive().size() == 1)
	rounds.sort()
	print("%d permainan, %d pemain, batas %d" % [games, n, limit])
	for i in n:
		print("  urutan %d menang %.1f%%" % [i + 1, 100.0 * wins[i] / games])
	print("  putaran: median %d, p90 %d; menang KO %.0f%%; tidak selesai %d" % [
		rounds[rounds.size() / 2], rounds[int(rounds.size() * 0.9)], 100.0 * knockouts / games, stuck])
	quit()
