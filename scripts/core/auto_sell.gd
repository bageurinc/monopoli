class_name AutoSell
extends RefCounted
## Menyusun aset yang dilepas supaya tagihan pemain lunas. Hasilnya aksi biasa
## untuk RintisGame.apply, jadi berlaku juga di permainan online.

## Kriteria: [judul, penjelasan].
const RULES := {
	"build": ["Jaga bangunan", "Gadaikan lahan kosong dulu, mulai dari yang tidak sewarna."],
	"land": ["Jaga kepemilikan", "Jual bangunan dulu. Lahan baru digadaikan kalau masih kurang."],
	"few": ["Sesedikit mungkin", "Lepas yang hasilnya paling besar dulu."],
}


## Kosong bila semua aset pun tidak cukup, atau uangnya memang sudah cukup.
static func plan(g: RintisGame, p: int, rule: String) -> Array[Dictionary]:
	var spare: int = g.players[p].cash - g.payments[0].amount
	var steps: Array[Dictionary] = []
	# Dicoba di salinan papan. Kelompok yang bebas sewa sementara tetap dihitung berharga.
	var tiles := g.tiles
	var closed := g.closed_cluster
	g.tiles = tiles.duplicate(true)
	g.closed_cluster = -1
	while spare < 0:
		var pick := -1
		var best: Array = []
		for i in Board.SIZE:
			if g.tiles[i].owner == p and not g.tiles[i].pawned:
				var s := _score(g, p, i, rule)
				if pick < 0 or s < best:
					pick = i
					best = s
		if pick < 0:
			steps.clear()
			break
		spare += gain(g, pick)
		steps.append({"do": "sell_level" if g.tiles[pick].level > 0 else "pawn", "tile": pick})
		_release(g, pick)
	g.tiles = tiles
	g.closed_cluster = closed
	# Yang ternyata tidak perlu dilepas dikembalikan, mulai dari yang paling dijaga.
	for k in range(steps.size() - 1, -1, -1):
		var i: int = steps[k].tile
		var value := worth(g, steps[k])
		if spare >= value and not steps.slice(k + 1).any(func(x: Dictionary) -> bool: return x.tile == i):
			spare -= value
			steps.remove_at(k)
	return steps


## Uang dari satu langkah rencana.
static func worth(g: RintisGame, step: Dictionary) -> int:
	return g.board.build_cost(step.tile) / 2 if step.do == "sell_level" else g.board.pawn_value(step.tile)


## Uang dari melepas satu tingkat bangunan, atau menggadaikan bila lahannya kosong.
static func gain(g: RintisGame, i: int) -> int:
	return g.board.build_cost(i) / 2 if g.tiles[i].level > 0 else g.board.pawn_value(i)


static func _release(g: RintisGame, i: int) -> void:
	if g.tiles[i].level > 0:
		g.tiles[i].level -= 1
	else:
		g.tiles[i].pawned = true


## Yang nilainya paling kecil dilepas lebih dulu.
static func _score(g: RintisGame, p: int, i: int, rule: String) -> Array:
	var money := gain(g, i)
	if rule == "few":
		return [-money]
	var built := int(g.tiles[i].level > 0)
	var cluster: int = g.board.tiles[i].get("cluster", -1)
	var paired := int(cluster >= 0 and g.cluster_count(p, cluster) >= 2)
	var before := g.tiles[i].duplicate()
	var lost := g.rent(i)
	_release(g, i)
	lost -= g.rent(i)
	g.tiles[i] = before
	return [built if rule == "build" else 1 - built, paired, float(lost) / money]
