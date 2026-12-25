class_name DamdasBot
extends RefCounted
## Bot Damdas 16 Batu dengan Minimax + Alpha-Beta (kedalaman 3).

const MAX_DEPTH := 3
const INF_SCORE := 1000000


static func choose(g: DamdasGame) -> Dictionary:
	if g.over:
		return {}
	# Prioritas 1: selalu hukum ndam dulu (utamakan Raja lawan).
	if g.chain_pos < 0 and not g.ndam_targets.is_empty():
		var best_at := g.ndam_targets[0]
		for at in g.ndam_targets:
			if DamdasGame.is_king(g.board[at]):
				best_at = at
				break
		return {"do": "ndam", "at": best_at}

	var actions := _ordered_actions(g)
	if actions.is_empty():
		return {}
	if actions.size() == 1:
		return actions[0]

	var me := g.current
	var best_score := -INF_SCORE - 1
	var best_actions: Array = []
	var alpha := -INF_SCORE
	for a: Dictionary in actions:
		var next := g.clone()
		next.apply(a)
		var score := _search(next, MAX_DEPTH - 1, alpha, INF_SCORE, me)
		if score > best_score:
			best_score = score
			best_actions = [a]
		elif score == best_score:
			best_actions.append(a)
		alpha = maxi(alpha, best_score)
	return best_actions[randi() % best_actions.size()]


static func _search(g: DamdasGame, depth: int, alpha: int, beta: int, me: int) -> int:
	if g.over:
		if g.winner == me:
			return 500000 + depth * 100
		if g.winner == 1 - me:
			return -500000 - depth * 100
		return 0
	if depth <= 0:
		return _evaluate(g, me)

	# Jika ada ndam di node pencarian, langsung ambil sebelum lanjut mengevaluasi.
	if g.chain_pos < 0 and not g.ndam_targets.is_empty():
		var next := g.clone()
		next.apply({"do": "ndam", "at": g.ndam_targets[0]})
		return _search(next, depth, alpha, beta, me)

	var actions := _ordered_actions(g)
	if actions.is_empty():
		return _evaluate(g, me)

	var maximizing := g.current == me
	if maximizing:
		var best := -INF_SCORE
		for a: Dictionary in actions:
			var next := g.clone()
			next.apply(a)
			# Rantai makan beruntun tidak mengurangi depth supaya bot melihat hasil penuh.
			var d := depth if next.chain_pos >= 0 else depth - 1
			best = maxi(best, _search(next, d, alpha, beta, me))
			alpha = maxi(alpha, best)
			if beta <= alpha:
				break
		return best
	var best := INF_SCORE
	for a: Dictionary in actions:
		var next := g.clone()
		next.apply(a)
		var d := depth if next.chain_pos >= 0 else depth - 1
		best = mini(best, _search(next, d, alpha, beta, me))
		beta = mini(beta, best)
		if beta <= alpha:
			break
	return best


## Utamakan langkah makan (dan jangan berhenti saat masih bisa makan) supaya pruning cepat.
static func _ordered_actions(g: DamdasGame) -> Array:
	var jumps: Array = []
	var moves: Array = []
	if g.chain_pos >= 0:
		for j: Dictionary in g.jumps_from(g.chain_pos):
			jumps.append({"do": "jump", "from": g.chain_pos, "to": j.to})
		if jumps.is_empty():
			return [{"do": "end_chain"}]
		return jumps
	for i in DamdasGame.NODE_COUNT:
		if DamdasGame.owner_of(g.board[i]) != g.current:
			continue
		for j: Dictionary in g.jumps_from(i):
			jumps.append({"do": "jump", "from": i, "to": j.to})
	# Jika ada langkah makan, bot hanya mempertimbangkan makan (menghindari hukuman ndam).
	if not jumps.is_empty():
		return jumps
	for i in DamdasGame.NODE_COUNT:
		if DamdasGame.owner_of(g.board[i]) != g.current:
			continue
		for to in g.steps_from(i):
			moves.append({"do": "move", "from": i, "to": to})
	return moves


static func _evaluate(g: DamdasGame, me: int) -> int:
	var score := 0
	for i in DamdasGame.NODE_COUNT:
		var v := g.board[i]
		if v == 0:
			continue
		var p := DamdasGame.owner_of(v)
		var s := 100
		if DamdasGame.is_king(v):
			s += 45
		else:
			var pt := DamdasGame.POINTS[i]
			var adv := (8 - pt.y) if p == 0 else pt.y
			s += adv * 4
		var pt2 := DamdasGame.POINTS[i]
		if pt2.x >= 1 and pt2.x <= 3 and pt2.y >= 3 and pt2.y <= 5:
			s += 6
		score += s if p == me else -s
	return score
