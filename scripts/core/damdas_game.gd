class_name DamdasGame
extends RefCounted
## Aturan Damdas 16 Batu: papan 37 titik (grid 5x5 + 2 gunung),
## makan beruntun, promosi Raja di gunung lawan, dan aturan ndam.

const NODE_COUNT := 37
const DRAW_LIMIT := 40  ## langkah berturut-turut tanpa makan

## Nilai sel pada board: 0 = kosong, 1 = bidak P0, 2 = Raja P0, -1 = bidak P1, -2 = Raja P1.
static var _ready_graph := false
static var POINTS: Array[Vector2i] = []  ## koordinat grid (col 0..4, row 0..8)
static var ADJ: Array = []               ## Array[Array[int]] tetangga terhubung
static var JUMPS: Array = []             ## Array[Array[Dictionary]] {over: int, to: int}
static var HOME_NORTH: Array[int] = [0, 1, 2, 3, 4, 5]
static var HOME_SOUTH: Array[int] = [31, 32, 33, 34, 35, 36]

var players: Array = []         ## [{name: String, bot: bool}]
var board: PackedInt32Array = PackedInt32Array()
var current := 0                ## 0 = Selatan (merah), 1 = Utara (biru)
var chain_pos := -1             ## >= 0 bila sedang dalam rantai makan beruntun
var ndam_targets: Array[int] = []  ## bidak lawan yang boleh di-ndam di awal giliran ini
var over := false
var winner := -1                ## 0, 1, atau -1 (seri)
var end_reason := ""
var turn_count := 0
var quiet_turns := 0            ## giliran berturut-turut tanpa makan
var _events: Array = []


static func _ensure_graph() -> void:
	if _ready_graph:
		return
	_ready_graph = true
	POINTS.clear()
	# Gunung Utara (0..5)
	for c in [0, 2, 4]:
		POINTS.append(Vector2i(c, 0))
	for c in [1, 2, 3]:
		POINTS.append(Vector2i(c, 1))
	# Grid utama 5x5 (6..30)
	for r in range(2, 7):
		for c in 5:
			POINTS.append(Vector2i(c, r))
	# Gunung Selatan (31..36)
	for c in [1, 2, 3]:
		POINTS.append(Vector2i(c, 7))
	for c in [0, 2, 4]:
		POINTS.append(Vector2i(c, 8))

	var by_pos := {}
	for i in POINTS.size():
		by_pos[POINTS[i]] = i

	ADJ.resize(NODE_COUNT)
	for i in NODE_COUNT:
		ADJ[i] = [] as Array[int]

	var link := func(a: Vector2i, b: Vector2i) -> void:
		var ia: int = by_pos[a]
		var ib: int = by_pos[b]
		if ib not in ADJ[ia]:
			ADJ[ia].append(ib)
		if ia not in ADJ[ib]:
			ADJ[ib].append(ia)

	# Koneksi grid utama 5x5
	for r in range(2, 7):
		for c in 5:
			var p := Vector2i(c, r)
			if c + 1 < 5:
				link.call(p, Vector2i(c + 1, r))
			if r + 1 < 7:
				link.call(p, Vector2i(c, r + 1))
			if (c + r) % 2 == 0:
				for dc in [-1, 1]:
					for dr in [-1, 1]:
						var q := Vector2i(c + dc, r + dr)
						if q.x >= 0 and q.x < 5 and q.y >= 2 and q.y < 7:
							link.call(p, q)

	# Gunung Utara (berpangkal di (2, 2))
	for pair: Array in [
		[Vector2i(2, 2), Vector2i(1, 1)], [Vector2i(1, 1), Vector2i(0, 0)],
		[Vector2i(2, 2), Vector2i(2, 1)], [Vector2i(2, 1), Vector2i(2, 0)],
		[Vector2i(2, 2), Vector2i(3, 1)], [Vector2i(3, 1), Vector2i(4, 0)],
		[Vector2i(1, 1), Vector2i(2, 1)], [Vector2i(2, 1), Vector2i(3, 1)],
		[Vector2i(0, 0), Vector2i(2, 0)], [Vector2i(2, 0), Vector2i(4, 0)],
	]:
		link.call(pair[0], pair[1])

	# Gunung Selatan (berpangkal di (2, 6))
	for pair: Array in [
		[Vector2i(2, 6), Vector2i(1, 7)], [Vector2i(1, 7), Vector2i(0, 8)],
		[Vector2i(2, 6), Vector2i(2, 7)], [Vector2i(2, 7), Vector2i(2, 8)],
		[Vector2i(2, 6), Vector2i(3, 7)], [Vector2i(3, 7), Vector2i(4, 8)],
		[Vector2i(1, 7), Vector2i(2, 7)], [Vector2i(2, 7), Vector2i(3, 7)],
		[Vector2i(0, 8), Vector2i(2, 8)], [Vector2i(2, 8), Vector2i(4, 8)],
	]:
		link.call(pair[0], pair[1])

	# Hitung semua lompatan segaris A -> over -> to
	JUMPS.resize(NODE_COUNT)
	for a in NODE_COUNT:
		var list: Array = []
		var pa := Vector2(POINTS[a])
		for over: int in ADJ[a]:
			var v1 := (Vector2(POINTS[over]) - pa).normalized()
			for to: int in ADJ[over]:
				if to == a:
					continue
				var v2 := (Vector2(POINTS[to]) - Vector2(POINTS[over])).normalized()
				if v1.dot(v2) > 0.999:
					list.append({"over": over, "to": to})
		JUMPS[a] = list


func _init() -> void:
	_ensure_graph()
	board.resize(NODE_COUNT)


func start(setup: Array) -> void:
	_ensure_graph()
	players.clear()
	for i in 2:
		var s: Dictionary = setup[i] if i < setup.size() else {}
		players.append({
			"name": str(s.get("name", "Pemain %d" % (i + 1))),
			"bot": bool(s.get("bot", i == 1)),
		})
	board.resize(NODE_COUNT)
	board.fill(0)
	# 16 bidak Pemain 1 di Utara (r = 0..3), 16 bidak Pemain 0 di Selatan (r = 5..8)
	for i in NODE_COUNT:
		var r := POINTS[i].y
		if r <= 3:
			board[i] = -1
		elif r >= 5:
			board[i] = 1
	current = 0
	chain_pos = -1
	ndam_targets.clear()
	over = false
	winner = -1
	end_reason = ""
	turn_count = 0
	quiet_turns = 0
	_events.clear()


static func owner_of(val: int) -> int:
	if val > 0:
		return 0
	if val < 0:
		return 1
	return -1


static func is_king(val: int) -> bool:
	return absi(val) == 2


static func in_enemy_mountain(p: int, node: int) -> bool:
	return (node in HOME_NORTH) if p == 0 else (node in HOME_SOUTH)


func piece_count(p: int) -> int:
	var n := 0
	for v in board:
		if owner_of(v) == p:
			n += 1
	return n


func king_count(p: int) -> int:
	var n := 0
	for v in board:
		if owner_of(v) == p and is_king(v):
			n += 1
	return n


func take_events() -> Array:
	var out := _events.duplicate()
	_events.clear()
	return out


## Daftar langkah biasa legal dari titik `from`.
func steps_from(from: int) -> Array[int]:
	var out: Array[int] = []
	if over or chain_pos >= 0:
		return out
	var v := board[from]
	var p := owner_of(v)
	if p != current:
		return out
	var king := is_king(v)
	var forward := -1 if p == 0 else 1
	var r0 := POINTS[from].y
	for to: int in ADJ[from]:
		if board[to] != 0:
			continue
		var dr := POINTS[to].y - r0
		if king or dr * forward >= 0:
			out.append(to)
	return out


## Daftar lompatan makan legal dari titik `from`: [{over, to}].
func jumps_from(from: int) -> Array:
	var out: Array = []
	if over:
		return out
	if chain_pos >= 0 and from != chain_pos:
		return out
	var v := board[from]
	var p := owner_of(v)
	if p != current:
		return out
	var opp := 1 - p
	for j: Dictionary in JUMPS[from]:
		if owner_of(board[j.over]) == opp and board[j.to] == 0:
			out.append(j)
	return out


## Semua titik bidak pemain aktif yang punya minimal 1 opsi makan.
func capturers(p := -1) -> Array[int]:
	if p < 0:
		p = current
	var out: Array[int] = []
	var opp := 1 - p
	for i in NODE_COUNT:
		if owner_of(board[i]) != p:
			continue
		for j: Dictionary in JUMPS[i]:
			if owner_of(board[j.over]) == opp and board[j.to] == 0:
				out.append(i)
				break
	return out


## Semua aksi legal saat ini (dipakai UI dan Bot).
func legal_actions() -> Array:
	var out: Array = []
	if over:
		return out
	if chain_pos >= 0:
		for j: Dictionary in jumps_from(chain_pos):
			out.append({"do": "jump", "from": chain_pos, "to": j.to})
		out.append({"do": "end_chain"})
		return out
	for at in ndam_targets:
		if owner_of(board[at]) == 1 - current:
			out.append({"do": "ndam", "at": at})
	for i in NODE_COUNT:
		if owner_of(board[i]) != current:
			continue
		for j: Dictionary in jumps_from(i):
			out.append({"do": "jump", "from": i, "to": j.to})
		for to in steps_from(i):
			out.append({"do": "move", "from": i, "to": to})
	return out


func apply(action: Dictionary) -> bool:
	if over:
		return false
	var kind: String = str(action.get("do", ""))
	match kind:
		"ndam":
			return _apply_ndam(int(action.get("at", -1)))
		"move":
			return _apply_move(int(action.get("from", -1)), int(action.get("to", -1)))
		"jump":
			return _apply_jump(int(action.get("from", -1)), int(action.get("to", -1)))
		"end_chain":
			return _apply_end_chain()
	return false


func _apply_ndam(at: int) -> bool:
	if chain_pos >= 0 or at not in ndam_targets:
		return false
	if owner_of(board[at]) != 1 - current:
		return false
	var captured_val := board[at]
	board[at] = 0
	ndam_targets.clear()
	quiet_turns = 0
	_events.append({"t": "ndam", "by": current, "at": at, "was_king": is_king(captured_val)})
	if piece_count(1 - current) == 0:
		_finish_game(current, "Semua bidak lawan habis.")
	elif not _has_any_move(current):
		_finish_game(1 - current, "%s tidak punya langkah." % players[current].name)
	return true


func _apply_move(from: int, to: int) -> bool:
	if chain_pos >= 0 or from < 0 or from >= NODE_COUNT or to < 0 or to >= NODE_COUNT:
		return false
	if to not in steps_from(from):
		return false
	# Cek apakah pemain melewatkan kesempatan makan sebelum memindahkan bidak.
	var missed := capturers(current)
	var next_ndam: Array[int] = []
	for pos in missed:
		next_ndam.append(to if pos == from else pos)

	var v := board[from]
	board[from] = 0
	var promoted := not is_king(v) and in_enemy_mountain(current, to)
	board[to] = (2 if current == 0 else -2) if promoted else v
	ndam_targets = next_ndam
	quiet_turns += 1
	_events.append({"t": "move", "p": current, "from": from, "to": to, "promoted": promoted})
	if not next_ndam.is_empty():
		_events.append({"t": "missed_capture", "p": current, "targets": next_ndam.duplicate()})
	_advance_turn()
	return true


func _apply_jump(from: int, to: int) -> bool:
	if from < 0 or from >= NODE_COUNT or to < 0 or to >= NODE_COUNT:
		return false
	if chain_pos >= 0 and from != chain_pos:
		return false
	var chosen: Dictionary = {}
	for j: Dictionary in jumps_from(from):
		if j.to == to:
			chosen = j
			break
	if chosen.is_empty():
		return false
	var over_pos: int = chosen.over
	var v := board[from]
	var eaten_val := board[over_pos]
	board[from] = 0
	board[over_pos] = 0
	var promoted := not is_king(v) and in_enemy_mountain(current, to)
	board[to] = (2 if current == 0 else -2) if promoted else v
	ndam_targets.clear()
	quiet_turns = 0
	_events.append({
		"t": "jump", "p": current, "from": from, "over": over_pos, "to": to,
		"promoted": promoted, "eaten_king": is_king(eaten_val),
	})
	if piece_count(1 - current) == 0:
		chain_pos = -1
		_finish_game(current, "Semua bidak lawan habis.")
		return true
	# Jika masih bisa makan lagi dari posisi mendarat, buka opsi makan beruntun.
	chain_pos = to
	if jumps_from(to).is_empty():
		chain_pos = -1
		_advance_turn()
	return true


func _apply_end_chain() -> bool:
	if chain_pos < 0:
		return false
	var pos := chain_pos
	var still_can := not jumps_from(pos).is_empty()
	chain_pos = -1
	if still_can:
		ndam_targets = [pos]
		_events.append({"t": "missed_capture", "p": current, "targets": [pos]})
	else:
		ndam_targets.clear()
	_advance_turn()
	return true


func _advance_turn() -> void:
	turn_count += 1
	current = 1 - current
	if quiet_turns >= DRAW_LIMIT:
		_finish_game(-1, "Seri: %d langkah tanpa makan." % DRAW_LIMIT)
		return
	if piece_count(current) == 0:
		_finish_game(1 - current, "Semua bidak lawan habis.")
		return
	if ndam_targets.is_empty() and not _has_any_move(current):
		_finish_game(1 - current, "%s tidak punya langkah." % players[current].name)


func _has_any_move(p: int) -> bool:
	var opp := 1 - p
	var forward := -1 if p == 0 else 1
	for i in NODE_COUNT:
		var v := board[i]
		if owner_of(v) != p:
			continue
		for j: Dictionary in JUMPS[i]:
			if owner_of(board[j.over]) == opp and board[j.to] == 0:
				return true
		var king := is_king(v)
		var r0 := POINTS[i].y
		for to: int in ADJ[i]:
			if board[to] == 0 and (king or (POINTS[to].y - r0) * forward >= 0):
				return true
	return false


func _finish_game(win: int, reason: String) -> void:
	over = true
	winner = win
	end_reason = reason
	_events.append({"t": "over", "winner": win, "reason": reason})


func clone() -> DamdasGame:
	var g := DamdasGame.new()
	g.players = players.duplicate(true)
	g.board = board.duplicate()
	g.current = current
	g.chain_pos = chain_pos
	g.ndam_targets = ndam_targets.duplicate()
	g.over = over
	g.winner = winner
	g.end_reason = end_reason
	g.turn_count = turn_count
	g.quiet_turns = quiet_turns
	return g


func to_dict() -> Dictionary:
	var cells: Array[int] = []
	for v in board:
		cells.append(v)
	return {
		"v": 1,
		"players": players.duplicate(true),
		"board": cells,
		"current": current,
		"chain_pos": chain_pos,
		"ndam_targets": ndam_targets.duplicate(),
		"over": over,
		"winner": winner,
		"end_reason": end_reason,
		"turn_count": turn_count,
		"quiet_turns": quiet_turns,
	}


static func from_dict(d: Dictionary) -> DamdasGame:
	var g := DamdasGame.new()
	g.players = d.get("players", []).duplicate(true)
	var cells: Array = d.get("board", [])
	g.board.resize(NODE_COUNT)
	for i in mini(cells.size(), NODE_COUNT):
		g.board[i] = int(cells[i])
	g.current = int(d.get("current", 0))
	g.chain_pos = int(d.get("chain_pos", -1))
	g.ndam_targets.clear()
	for x in d.get("ndam_targets", []):
		g.ndam_targets.append(int(x))
	g.over = bool(d.get("over", false))
	g.winner = int(d.get("winner", -1))
	g.end_reason = str(d.get("end_reason", ""))
	g.turn_count = int(d.get("turn_count", 0))
	g.quiet_turns = int(d.get("quiet_turns", 0))
	return g
