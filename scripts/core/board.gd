class_name Board
extends RefCounted
## Data papan Petak Rintis: 32 petak, searah jarum jam mulai dari kiri atas.
## Semua uang dalam juta rupiah.

enum Kind { START, CITY, NET, CARD, FEE, SERVER, REST, HACKED }

const SIZE := 32
const SERVER_POS := 6
const START_BONUS := 200
const SERVER_FEE := 50
const MAX_LEVEL := 4
const LEVEL_NAMES: Array[String] = ["Lahan", "Garasi", "Kantor", "Kampus", "Unicorn"]

const CLUSTERS: Array[Dictionary] = [
	{"name": "Agritech", "icon": "sprout", "color": Color("5b9a3c")},
	{"name": "Edutech", "icon": "graduation-cap", "color": Color("2f7fc4")},
	{"name": "Wisata Digital", "icon": "tree-palm", "color": Color("0f9c95")},
	{"name": "Healthtech", "icon": "heart-pulse", "color": Color("d8437b")},
	{"name": "Logistik", "icon": "truck", "color": Color("d9731a")},
	{"name": "Kecerdasan Buatan", "icon": "cpu", "color": Color("b8322f")},
]

const NET_RENT: Array[int] = [0, 25, 75, 150]

const TILES: Array[Dictionary] = [
	{"kind": Kind.START, "name": "Mulai", "icon": "flag"},
	{"kind": Kind.CITY, "name": "Malang", "cluster": 0, "price": 60},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Lampung", "cluster": 0, "price": 60},
	{"kind": Kind.CITY, "name": "Merauke", "cluster": 0, "price": 80},
	{"kind": Kind.NET, "name": "Kabel Laut", "price": 150, "icon": "cable"},
	{"kind": Kind.SERVER, "name": "Ruang Server", "icon": "server"},
	{"kind": Kind.CITY, "name": "Yogyakarta", "cluster": 1, "price": 100},
	{"kind": Kind.CITY, "name": "Padang", "cluster": 1, "price": 100},
	{"kind": Kind.CARD, "name": "Inovasi", "deck": "inovasi", "icon": "lightbulb"},
	{"kind": Kind.CITY, "name": "Kupang", "cluster": 1, "price": 120},
	{"kind": Kind.FEE, "name": "Biaya Cloud", "fee": 100, "icon": "receipt"},
	{"kind": Kind.CITY, "name": "Denpasar", "cluster": 2, "price": 140},
	{"kind": Kind.CITY, "name": "Manado", "cluster": 2, "price": 140},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Labuan Bajo", "cluster": 2, "price": 160},
	{"kind": Kind.REST, "name": "Kopi Darat", "icon": "coffee"},
	{"kind": Kind.CITY, "name": "Semarang", "cluster": 3, "price": 180},
	{"kind": Kind.CITY, "name": "Medan", "cluster": 3, "price": 180},
	{"kind": Kind.NET, "name": "Satelit", "price": 150, "icon": "satellite"},
	{"kind": Kind.CITY, "name": "Banjarmasin", "cluster": 3, "price": 200},
	{"kind": Kind.CARD, "name": "Inovasi", "deck": "inovasi", "icon": "lightbulb"},
	{"kind": Kind.HACKED, "name": "Kena Retas", "icon": "bug"},
	{"kind": Kind.CITY, "name": "Surabaya", "cluster": 4, "price": 220},
	{"kind": Kind.CITY, "name": "Makassar", "cluster": 4, "price": 220},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Balikpapan", "cluster": 4, "price": 240},
	{"kind": Kind.NET, "name": "Menara 5G", "price": 150, "icon": "radio-tower"},
	{"kind": Kind.CITY, "name": "Bandung", "cluster": 5, "price": 280},
	{"kind": Kind.CARD, "name": "Inovasi", "deck": "inovasi", "icon": "lightbulb"},
	{"kind": Kind.CITY, "name": "Jakarta", "cluster": 5, "price": 300},
	{"kind": Kind.CITY, "name": "Nusantara", "cluster": 5, "price": 350},
]

## Efek kartu: cash, each (+ terima dari / - bayar ke tiap pemain), goto, move,
## server, pass (Kartu Cadangan), per_level (biaya per tingkat bangunan).
const DECKS := {
	"inovasi": [
		{"text": "Aplikasimu viral semalam. Terima 150 jt.", "cash": 150},
		{"text": "Menang hackathon nasional. Terima 100 jt.", "cash": 100},
		{"text": "Pendanaan awal cair. Maju ke Mulai.", "goto": 0},
		{"text": "Diundang konferensi AI. Maju ke Jakarta.", "goto": 30},
		{"text": "Riset lapangan. Maju ke Yogyakarta.", "goto": 7},
		{"text": "Rilis terlalu cepat. Mundur 3 petak.", "move": -3},
		{"text": "Sprint selesai lebih awal. Maju 2 petak.", "move": 2},
		{"text": "Kata sandi bocor. Langsung ke Ruang Server.", "server": true},
		{"text": "Data dicadangkan rapi. Simpan 1 Kartu Cadangan.", "pass": 1},
		{"text": "Tagihan server membengkak. Bayar 80 jt.", "cash": -80},
		{"text": "Perawatan gedung. Bayar 25 jt per tingkat bangunan.", "per_level": 25},
		{"text": "Paten disetujui. Terima 80 jt.", "cash": 80},
	],
	"gotong": [
		{"text": "Komunitas patungan. Terima 25 jt dari tiap pemain.", "each": 25},
		{"text": "Kamu mentraktir tim lain. Bayar 20 jt ke tiap pemain.", "each": -20},
		{"text": "Koperasi digital bagi hasil. Terima 100 jt.", "cash": 100},
		{"text": "Mentor membantu gratis. Terima 60 jt.", "cash": 60},
		{"text": "Donasi kelas koding anak. Bayar 50 jt.", "cash": -50},
		{"text": "Kerja bakti kabel desa. Bayar 40 jt.", "cash": -40},
		{"text": "Temu komunitas. Maju ke Kopi Darat.", "goto": 16},
		{"text": "Teman menjaga servermu. Simpan 1 Kartu Cadangan.", "pass": 1},
		{"text": "Produk lokal laris. Terima 120 jt.", "cash": 120},
		{"text": "Pulang kampung. Maju ke Mulai.", "goto": 0},
		{"text": "Beasiswa untuk timmu. Terima 50 jt.", "cash": 50},
		{"text": "Gotong royong renovasi. Bayar 15 jt per tingkat bangunan.", "per_level": 15},
	],
}


static func is_ownable(i: int) -> bool:
	return TILES[i].has("price")


static func cluster_tiles(cluster: int) -> Array[int]:
	var out: Array[int] = []
	for i in SIZE:
		if TILES[i].get("cluster", -1) == cluster:
			out.append(i)
	return out


static func price(i: int) -> int:
	return TILES[i].get("price", 0)


static func build_cost(i: int) -> int:
	return _round10(price(i) * 0.5) + 20


static func pawn_value(i: int) -> int:
	return price(i) / 2


static func redeem_cost(i: int) -> int:
	return pawn_value(i) + maxi(5, _round5(pawn_value(i) * 0.1))


## Sewa kota tanpa bonus kluster.
static func city_rent(i: int, level: int) -> int:
	const FACTOR: Array[float] = [0.1, 0.45, 1.15, 2.3, 3.5]
	return maxi(5, _round5(price(i) * FACTOR[level]))


static func tile_color(i: int) -> Color:
	var t := TILES[i]
	if t.kind == Kind.CITY:
		return CLUSTERS[t.cluster].color
	if t.kind == Kind.NET:
		return Color("46536b")
	return Color("0e3b43")


static func tile_icon(i: int) -> String:
	var t := TILES[i]
	return CLUSTERS[t.cluster].icon if t.kind == Kind.CITY else t.icon


static func _round10(v: float) -> int:
	return int(round(v / 10.0)) * 10


static func _round5(v: float) -> int:
	return int(round(v / 5.0)) * 5
