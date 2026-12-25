class_name Board
extends RefCounted
## Data papan Petak Rintis: 32 petak, searah jarum jam mulai dari kiri atas.
## Ada dua papan, satu untuk tiap mode; ambil dengan Board.of(mode).
## Semua uang dalam juta rupiah.

enum Kind { START, CITY, NET, CARD, FEE, SERVER, REST, HACKED }

const SIZE := 32
const SERVER_POS := 6
const START_BONUS := 200
const QUICK_START_BONUS := 300
const SERVER_FEE := 50
const MAX_LEVEL := 4
const LEVEL_NAMES: Array[String] = ["Lahan", "Warung", "Ruko", "Startup", "Landmark"]

const CLASSIC := "klasik"
const QUICK := "cepat"
const MODES: Array[String] = [QUICK, CLASSIC]

## Warna dan ikon tiap kluster berbeda, supaya terbaca juga oleh pemain buta warna.
const CLUSTERS: Array[Dictionary] = [
	{"name": "Agritech", "icon": "sprout", "color": Color("5b8e3e")},
	{"name": "Edutech", "icon": "graduation-cap", "color": Color("2a6f97")},
	{"name": "Wisata Digital", "icon": "tree-palm", "color": Color("2ba39b")},
	{"name": "Healthtech", "icon": "heart-pulse", "color": Color("d9688c")},
	{"name": "Logistik", "icon": "truck", "color": Color("dd8f27")},
	{"name": "Kecerdasan Buatan", "icon": "cpu", "color": Color("c8553d")},
	{"name": "Game Lokal", "icon": "gamepad-2", "color": Color("8b5e3c")},
	{"name": "Fintech", "icon": "coins", "color": Color("7b4b94")},
]

## Sisi papan di antara dua sudut: petak pertama dan terakhir.
const SIDES: Array[Vector2i] = [Vector2i(1, 5), Vector2i(7, 15), Vector2i(17, 21), Vector2i(23, 31)]

const NET_RENT: Array[int] = [0, 25, 75, 150]

const CLASSIC_TILES: Array[Dictionary] = [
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

## Papan Mode Cepat: 24 kota dalam 8 kluster, tanpa petak jaringan. Nomor petak
## yang dituju kartu (Yogyakarta 7, Kopi Darat 16, Jakarta 30) sama dengan Klasik.
const QUICK_TILES: Array[Dictionary] = [
	{"kind": Kind.START, "name": "Mulai", "icon": "flag"},
	{"kind": Kind.CITY, "name": "Malang", "cluster": 0, "price": 60},
	{"kind": Kind.CITY, "name": "Lampung", "cluster": 0, "price": 60},
	{"kind": Kind.CITY, "name": "Merauke", "cluster": 0, "price": 80},
	{"kind": Kind.CITY, "name": "Padang", "cluster": 1, "price": 100},
	{"kind": Kind.CITY, "name": "Kupang", "cluster": 1, "price": 100},
	{"kind": Kind.SERVER, "name": "Ruang Server", "icon": "server"},
	{"kind": Kind.CITY, "name": "Yogyakarta", "cluster": 1, "price": 120},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Denpasar", "cluster": 2, "price": 140},
	{"kind": Kind.CITY, "name": "Labuan Bajo", "cluster": 2, "price": 140},
	{"kind": Kind.CITY, "name": "Raja Ampat", "cluster": 2, "price": 160},
	{"kind": Kind.FEE, "name": "Biaya Cloud", "fee": 100, "icon": "receipt"},
	{"kind": Kind.CITY, "name": "Semarang", "cluster": 3, "price": 170},
	{"kind": Kind.CITY, "name": "Ambon", "cluster": 3, "price": 170},
	{"kind": Kind.CITY, "name": "Banjarmasin", "cluster": 3, "price": 190},
	{"kind": Kind.REST, "name": "Kopi Darat", "icon": "coffee"},
	{"kind": Kind.CITY, "name": "Palembang", "cluster": 4, "price": 200},
	{"kind": Kind.CITY, "name": "Pontianak", "cluster": 4, "price": 200},
	{"kind": Kind.CITY, "name": "Balikpapan", "cluster": 4, "price": 220},
	{"kind": Kind.CITY, "name": "Jayapura", "cluster": 6, "price": 230},
	{"kind": Kind.CITY, "name": "Bukittinggi", "cluster": 6, "price": 230},
	{"kind": Kind.HACKED, "name": "Kena Retas", "icon": "bug"},
	{"kind": Kind.CITY, "name": "Medan", "cluster": 6, "price": 250},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Manado", "cluster": 7, "price": 260},
	{"kind": Kind.CITY, "name": "Makassar", "cluster": 7, "price": 260},
	{"kind": Kind.CITY, "name": "Surabaya", "cluster": 7, "price": 280},
	{"kind": Kind.CARD, "name": "Inovasi", "deck": "inovasi", "icon": "lightbulb"},
	{"kind": Kind.CITY, "name": "Bandung", "cluster": 5, "price": 300},
	{"kind": Kind.CITY, "name": "Jakarta", "cluster": 5, "price": 320},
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


static var _boards := {}

var mode: String
var tiles: Array[Dictionary]


static func of(p_mode: String) -> Board:
	if not _boards.has(p_mode):
		var b := Board.new()
		b.mode = p_mode
		b.tiles = QUICK_TILES if p_mode == QUICK else CLASSIC_TILES
		_boards[p_mode] = b
	return _boards[p_mode]


func is_ownable(i: int) -> bool:
	return tiles[i].has("price")


func cluster_tiles(cluster: int) -> Array[int]:
	var out: Array[int] = []
	for i in SIZE:
		if tiles[i].get("cluster", -1) == cluster:
			out.append(i)
	return out


## Kota di satu sisi papan, tanpa petak lain.
func side_cities(side: int) -> Array[int]:
	var out: Array[int] = []
	for i in range(SIDES[side].x, SIDES[side].y + 1):
		if tiles[i].kind == Kind.CITY:
			out.append(i)
	return out


func price(i: int) -> int:
	return tiles[i].get("price", 0)


func build_cost(i: int) -> int:
	return _round10(price(i) * 0.5) + 20


func pawn_value(i: int) -> int:
	return price(i) / 2


func redeem_cost(i: int) -> int:
	return pawn_value(i) + maxi(5, _round5(pawn_value(i) * 0.1))


## Sewa kota tanpa bonus kluster.
func city_rent(i: int, level: int) -> int:
	const FACTOR: Array[float] = [0.1, 0.45, 1.15, 2.3, 3.5]
	return maxi(5, _round5(price(i) * FACTOR[level]))


func tile_color(i: int) -> Color:
	var t := tiles[i]
	if t.kind == Kind.CITY:
		return CLUSTERS[t.cluster].color
	if t.kind == Kind.NET:
		return Color("5a6476")
	return Color("6b5138")


func tile_icon(i: int) -> String:
	var t := tiles[i]
	return CLUSTERS[t.cluster].icon if t.kind == Kind.CITY else t.icon


## Persentase dibulatkan ke 5 jt, hanya dengan bilangan bulat supaya hasilnya
## sama di server.
static func percent(v: int, pct: int) -> int:
	return (v * pct + 250) / 500 * 5


static func _round10(v: float) -> int:
	return int(round(v / 10.0)) * 10


static func _round5(v: float) -> int:
	return int(round(v / 5.0)) * 5
