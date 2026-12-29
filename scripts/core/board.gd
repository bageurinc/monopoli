class_name Board
extends RefCounted
## Data papan Petak Rintis: 32 petak, searah jarum jam mulai dari kiri atas.
## Setiap peta memakai urutan dan nilai transaksi dari mode yang dipilih.

enum Kind { START, CITY, NET, CARD, FEE, SERVER, REST, HACKED }

const SIZE := 32
const SERVER_POS := 6
const START_BONUS := 200
const QUICK_START_BONUS := 300
const SERVER_FEE := 50
const MAX_LEVEL := 4
const LEVEL_NAMES: Array[String] = ["Lahan", "Warung", "Ruko", "Gedung", "Ikon Kota"]

const CLASSIC := "klasik"
const QUICK := "cepat"
const MODES: Array[String] = [QUICK, CLASSIC]

## Warna dan ikon tiap kluster berbeda, supaya terbaca juga oleh pemain buta warna.
const CLUSTERS: Array[Dictionary] = [
	{"name": "Pertanian", "icon": "sprout", "color": Color("5b8e3e")},
	{"name": "Pendidikan", "icon": "graduation-cap", "color": Color("2a6f97")},
	{"name": "Wisata", "icon": "tree-palm", "color": Color("2ba39b")},
	{"name": "Kesehatan", "icon": "heart-pulse", "color": Color("d9688c")},
	{"name": "Pengiriman", "icon": "truck", "color": Color("dd8f27")},
	{"name": "Industri", "icon": "factory", "color": Color("c8553d")},
	{"name": "Hiburan", "icon": "gamepad-2", "color": Color("8b5e3c")},
	{"name": "Keuangan", "icon": "coins", "color": Color("7b4b94")},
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
	{"kind": Kind.NET, "name": "Pelabuhan", "price": 150, "icon": "ship"},
	{"kind": Kind.SERVER, "name": "Penjara", "icon": "lock"},
	{"kind": Kind.CITY, "name": "Yogyakarta", "cluster": 1, "price": 100},
	{"kind": Kind.CITY, "name": "Padang", "cluster": 1, "price": 100},
	{"kind": Kind.CARD, "name": "Kejutan", "deck": "inovasi", "icon": "gift"},
	{"kind": Kind.CITY, "name": "Kupang", "cluster": 1, "price": 120},
	{"kind": Kind.FEE, "name": "Pajak", "fee": 100, "icon": "receipt"},
	{"kind": Kind.CITY, "name": "Denpasar", "cluster": 2, "price": 140},
	{"kind": Kind.CITY, "name": "Manado", "cluster": 2, "price": 140},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Labuan Bajo", "cluster": 2, "price": 160},
	{"kind": Kind.REST, "name": "Warung Kopi", "icon": "coffee"},
	{"kind": Kind.CITY, "name": "Semarang", "cluster": 3, "price": 180},
	{"kind": Kind.CITY, "name": "Medan", "cluster": 3, "price": 180},
	{"kind": Kind.NET, "name": "Bandara", "price": 150, "icon": "plane"},
	{"kind": Kind.CITY, "name": "Banjarmasin", "cluster": 3, "price": 200},
	{"kind": Kind.CARD, "name": "Kejutan", "deck": "inovasi", "icon": "gift"},
	{"kind": Kind.HACKED, "name": "Masuk Penjara", "icon": "siren"},
	{"kind": Kind.CITY, "name": "Surabaya", "cluster": 4, "price": 220},
	{"kind": Kind.CITY, "name": "Makassar", "cluster": 4, "price": 220},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Balikpapan", "cluster": 4, "price": 240},
	{"kind": Kind.NET, "name": "Stasiun", "price": 150, "icon": "train-front"},
	{"kind": Kind.CITY, "name": "Bandung", "cluster": 5, "price": 280},
	{"kind": Kind.CARD, "name": "Kejutan", "deck": "inovasi", "icon": "gift"},
	{"kind": Kind.CITY, "name": "Jakarta", "cluster": 5, "price": 300},
	{"kind": Kind.CITY, "name": "Nusantara", "cluster": 5, "price": 350},
]

## Papan Mode Cepat: 24 kota dalam 8 kluster, tanpa petak transportasi. Nomor petak
## yang dituju kartu (Yogyakarta 7, Warung Kopi 16, Jakarta 30) sama dengan Klasik.
const QUICK_TILES: Array[Dictionary] = [
	{"kind": Kind.START, "name": "Mulai", "icon": "flag"},
	{"kind": Kind.CITY, "name": "Malang", "cluster": 0, "price": 60},
	{"kind": Kind.CITY, "name": "Lampung", "cluster": 0, "price": 60},
	{"kind": Kind.CITY, "name": "Merauke", "cluster": 0, "price": 80},
	{"kind": Kind.CITY, "name": "Padang", "cluster": 1, "price": 100},
	{"kind": Kind.CITY, "name": "Kupang", "cluster": 1, "price": 100},
	{"kind": Kind.SERVER, "name": "Penjara", "icon": "lock"},
	{"kind": Kind.CITY, "name": "Yogyakarta", "cluster": 1, "price": 120},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Denpasar", "cluster": 2, "price": 140},
	{"kind": Kind.CITY, "name": "Labuan Bajo", "cluster": 2, "price": 140},
	{"kind": Kind.CITY, "name": "Raja Ampat", "cluster": 2, "price": 160},
	{"kind": Kind.FEE, "name": "Pajak", "fee": 100, "icon": "receipt"},
	{"kind": Kind.CITY, "name": "Semarang", "cluster": 3, "price": 170},
	{"kind": Kind.CITY, "name": "Ambon", "cluster": 3, "price": 170},
	{"kind": Kind.CITY, "name": "Banjarmasin", "cluster": 3, "price": 190},
	{"kind": Kind.REST, "name": "Warung Kopi", "icon": "coffee"},
	{"kind": Kind.CITY, "name": "Palembang", "cluster": 4, "price": 200},
	{"kind": Kind.CITY, "name": "Pontianak", "cluster": 4, "price": 200},
	{"kind": Kind.CITY, "name": "Balikpapan", "cluster": 4, "price": 220},
	{"kind": Kind.CITY, "name": "Jayapura", "cluster": 6, "price": 230},
	{"kind": Kind.CITY, "name": "Bukittinggi", "cluster": 6, "price": 230},
	{"kind": Kind.HACKED, "name": "Masuk Penjara", "icon": "siren"},
	{"kind": Kind.CITY, "name": "Medan", "cluster": 6, "price": 250},
	{"kind": Kind.CARD, "name": "Gotong Royong", "deck": "gotong", "icon": "handshake"},
	{"kind": Kind.CITY, "name": "Manado", "cluster": 7, "price": 260},
	{"kind": Kind.CITY, "name": "Makassar", "cluster": 7, "price": 260},
	{"kind": Kind.CITY, "name": "Surabaya", "cluster": 7, "price": 280},
	{"kind": Kind.CARD, "name": "Kejutan", "deck": "inovasi", "icon": "gift"},
	{"kind": Kind.CITY, "name": "Bandung", "cluster": 5, "price": 300},
	{"kind": Kind.CITY, "name": "Jakarta", "cluster": 5, "price": 320},
	{"kind": Kind.CITY, "name": "Nusantara", "cluster": 5, "price": 350},
]

const FREQUENCIES := ["Mati", "Rendah", "Normal", "Tinggi"]
const HAND_LIMIT := 3
const HAND_NAMES := {
	"pass": "Bebas Penjara", "shield": "Bebas Bencana", "insurance": "Asuransi Properti",
	"rent": "Bebas Sewa", "tax": "Bebas Pajak", "free": "Renovasi Gratis",
	"half": "Subsidi 50%", "travel": "Tiket Perjalanan",
}

## Efek kartu: cash, each (+ terima dari / - bayar ke tiap pemain), goto, move,
## server (ke Penjara), keep (simpan di inventori), per_level (biaya per tingkat bangunan).
const DECKS := {
	"inovasi": [
		{"text": "Jualanmu viral semalam. Terima 150 jt.", "cash": 150},
		{"text": "Menang lomba tingkat nasional. Terima 100 jt.", "cash": 100},
		{"text": "Dapat tumpangan gratis. Maju ke Mulai.", "goto": 0},
		{"text": "Diundang ke acara besar. Maju ke Jakarta.", "goto": 30},
		{"text": "Liburan keluarga. Maju ke Yogyakarta.", "goto": 7},
		{"text": "Salah jalan. Mundur 3 petak.", "move": -3},
		{"text": "Jalanan lancar. Maju 2 petak.", "move": 2},
		{"text": "Melanggar aturan. Langsung ke Penjara.", "server": true},
		{"text": "Kamu terbukti jujur. Simpan 1 Kartu Bebas Penjara.", "keep": "pass"},
		{"text": "Tagihan listrik membengkak. Bayar 80 jt.", "cash": -80},
		{"text": "Perbaikan bangunan. Bayar 25 jt per tingkat bangunan.", "per_level": 25},
		{"text": "Tabungan berbunga. Terima 80 jt.", "cash": 80},
		{"text": "Asuransi aktif! Simpan 1 Kartu Bebas Bencana untuk mencegah kerusakan berikutnya.", "keep": "shield"},
		{"text": "Tiket pesawat gratis. Maju ke Nusantara.", "goto": 31},
		{"text": "Konser dadakan! Terima 15 jt dari tiap pemain.", "each": 15},
		{"text": "Naik kereta ekspres. Maju 5 petak.", "move": 5},
		{"text": "Menang undian indekos. Bebas satu kali sewa.", "keep": "rent"},
		{"text": "Asuransi Properti melindungi dari dua bencana.", "keep": "insurance"},
		{"text": "Simpan Renovasi Gratis untuk naik satu tingkat.", "keep": "free"},
		{"text": "Simpan tiket. Pilih kota tujuan sebagai pengganti lemparan.", "keep": "travel"},
		{"text": "Simpan surat pembebasan pajak untuk satu kali.", "keep": "tax"},
		{"text": "Simpan subsidi untuk membangun dengan separuh biaya.", "keep": "half"},
		{"text": "Salah transfer. Kehilangan 10% uang tunai.", "loss": 10},
		{"text": "Investor asing datang. Terima 200 jt.", "cash": 200},
		{"text": "Keberuntungan ganda! Lempar dadu lagi.", "reroll": true},
		{"text": "Jembatan ditutup. Mundur 4 petak.", "move": -4},
		{"text": "Pesan tiket pulang. Maju ke Merauke.", "goto": 3},
		{"text": "Koper hilang di bandara. Bayar 100 jt.", "cash": -100},
		{"text": "Sponsor turnamen. Bayar 25 jt ke tiap pemain.", "each": -25},
		{"text": "Iklan di gedungmu laku. Terima 20 jt per tingkat bangunan.", "income": 20},
	],
	"gotong": [
		{"text": "Warga patungan untukmu. Terima 25 jt dari tiap pemain.", "each": 25},
		{"text": "Kamu mentraktir semua orang. Bayar 20 jt ke tiap pemain.", "each": -20},
		{"text": "Koperasi bagi hasil. Terima 100 jt.", "cash": 100},
		{"text": "Dapat arisan. Terima 60 jt.", "cash": 60},
		{"text": "Sumbangan untuk sekolah. Bayar 50 jt.", "cash": -50},
		{"text": "Iuran kerja bakti. Bayar 40 jt.", "cash": -40},
		{"text": "Diajak teman ngopi. Maju ke Warung Kopi.", "goto": 16},
		{"text": "Warga membelamu. Simpan 1 Kartu Bebas Penjara.", "keep": "pass"},
		{"text": "Daganganmu laris. Terima 120 jt.", "cash": 120},
		{"text": "Pulang kampung. Maju ke Mulai.", "goto": 0},
		{"text": "Dapat hadiah undian. Terima 50 jt.", "cash": 50},
		{"text": "Memperbaiki bangunan bersama. Bayar 15 jt per tingkat bangunan.", "per_level": 15},
		{"text": "Warga memperkuat bangunanmu. Simpan 1 Kartu Bebas Bencana untuk mencegah kerusakan berikutnya.", "keep": "shield"},
		{"text": "Ikut bazar warga. Maju ke Malang.", "goto": 1},
		{"text": "Bantu modal usaha tetangga. Bayar 15 jt ke tiap pemain.", "each": -15},
		{"text": "Kembali menjemput teman. Mundur 2 petak.", "move": -2},
		{"text": "Hari ulang tahun! Terima 50 jt dari tiap pemain.", "each": 50},
		{"text": "Tetangga menanggung satu kali sewa.", "keep": "rent"},
		{"text": "Warga mengurus surat bebas pajak sekali pakai.", "keep": "tax"},
		{"text": "Relawan siap membantu. Simpan satu renovasi gratis.", "keep": "free"},
		{"text": "Koperasi menanggung separuh biaya satu pembangunan.", "keep": "half"},
		{"text": "Simpan tiket rombongan. Pilih kota sebagai pengganti lemparan.", "keep": "travel"},
		{"text": "Tim siaga warga melindungi dari dua bencana.", "keep": "insurance"},
		{"text": "Warga menyewa ruang. Terima 10 jt per tingkat bangunan.", "income": 10},
		{"text": "Ikut pawai kampung. Maju 3 petak.", "move": 3},
		{"text": "Undangan reuni. Maju ke Yogyakarta.", "goto": 7},
		{"text": "Urun dana klinik desa. Sumbang 5% uang tunai.", "loss": 5},
		{"text": "Bagi paket sembako. Berikan 30 jt ke tiap pemain.", "each": -30},
		{"text": "Menang lomba antarwarga. Lempar dadu lagi.", "reroll": true},
		{"text": "Perbaiki saluran air kampung. Bayar 75 jt.", "cash": -75},
	],
}

## Tantangan kedua mode: menimpa semua pemain sekaligus di awal putaran. Yang
## mengubah harga berlaku satu putaran kecuali jika duration ditentukan.
## Efek: no_build (tidak bisa membangun), build dan rent (persen biaya bangun dan
## sewa), levy (iuran, persen uang tunai), ruin (satu bangunan tiap pemain turun
## sesuai damage atau satu tingkat; "tinggi" memilih yang tertinggi, "acak" memilih acak).
const CHALLENGES: Array[Dictionary] = [
	{"name": "Izin Dipersulit", "icon": "file-lock", "no_build": true, "text": "Berkas izin menumpuk di meja petugas. Putaran ini tidak ada yang bisa membangun."},
	{"name": "Banjir", "icon": "cloud-rain", "ruin": "acak", "text": "Air naik semalaman. Satu bangunan acak milik tiap pemain turun satu tingkat."},
	{"name": "Gempa Bumi", "icon": "activity", "ruin": "tinggi", "text": "Tanah berguncang. Bangunan tertinggi milik tiap pemain turun satu tingkat."},
	{"name": "Mati Lampu", "icon": "zap-off", "rent": 50, "text": "Listrik padam, toko sepi. Putaran ini semua sewa tinggal separuh."},
	{"name": "Harga Semen Naik", "icon": "trending-up", "build": 150, "text": "Bahan bangunan langka. Putaran ini biaya bangun naik 50%."},
	{"name": "Musim Mudik", "good": true, "icon": "luggage", "rent": 150, "text": "Semua kota penuh pemudik. Putaran ini semua sewa naik 50%."},
	{"name": "Iuran Dadakan", "icon": "hand-coins", "levy": 10, "text": "Ada iuran mendadak. Tiap pemain membayar 10% dari uang tunainya."},
	{"name": "Gunung Meletus", "icon": "siren", "region": true, "text": "Satu kelompok warna tidak menghasilkan sewa putaran ini."},
	{"name": "Angin Puting Beliung", "icon": "rotate-cw", "ruin": "acak", "text": "Angin merusak satu bangunan acak tiap pemain. Turun satu tingkat."},
	{"name": "Krisis Ekonomi", "icon": "banknote", "rent": 50, "text": "Daya beli merosot. Semua sewa turun 50% putaran ini."},
	{"name": "Ledakan Ekonomi", "icon": "trending-up", "rent": 200, "good": true, "text": "Permintaan melonjak. Semua sewa menjadi dua kali lipat putaran ini."},
	{"name": "Program Pembangunan", "icon": "hard-hat", "build": 50, "good": true, "text": "Biaya pembangunan turun 50% putaran ini."},
	{"name": "Festival Nasional", "icon": "gift", "bonus": 100, "good": true, "text": "Pesta rakyat dimulai! Setiap pemain menerima 100 jt."},
	{"name": "Pandemi", "icon": "heart-pulse", "rent": 75, "duration": 2, "text": "Semua sewa turun 25% selama dua putaran."},
	{"name": "Kebakaran", "icon": "siren", "ruin": "acak", "damage": 2, "text": "Satu bangunan acak tiap pemain turun hingga dua tingkat."},
]


const MODERN := "modern"
const KINGDOM := "kerajaan"
const MAP_NAMES := {MODERN: "Nusantara Modern", KINGDOM: "Kerajaan Nusantara"}
const ROYAL_LEVELS: Array[String] = ["Lahan", "Pasar", "Pendopo", "Benteng", "Istana"]
const ROYAL_GROUPS := ["Padi", "Pusaka", "Kelapa", "Rempah", "Bahari", "Permata", "Hutan", "Emas"]
const ROYAL_ICONS := ["sprout", "crown", "tree-palm", "star", "anchor", "gem", "house", "coins"]
const ROYAL_TILES := {
	QUICK: [
		"Mulai", "Aceh", "Samudra Pasai", "Siak", "Pagaruyung", "Sriwijaya",
		"Kurungan", "Sunda", "Gotong Royong", "Banten", "Demak", "Mataram Islam", "Pajak", "Kediri", "Singhasari", "Majapahit",
		"Balai Istirahat", "Kutai Martadipura", "Banjar", "Pontianak", "Sambas", "Bulungan",
		"Masuk Kurungan", "Gowa", "Gotong Royong", "Bone", "Buton", "Bima", "Kejutan", "Ternate", "Tidore", "Bacan",
	],
	CLASSIC: [
		"Mulai", "Aceh", "Gotong Royong", "Siak", "Pagaruyung", "Pelabuhan",
		"Kurungan", "Sunda", "Banten", "Kejutan", "Demak", "Pajak", "Mataram Islam", "Kediri", "Gotong Royong", "Majapahit",
		"Balai Istirahat", "Kutai Martadipura", "Banjar", "Pos Kuda", "Sambas", "Kejutan",
		"Masuk Kurungan", "Gowa", "Buton", "Gotong Royong", "Bone", "Dermaga Sungai", "Ternate", "Kejutan", "Tidore", "Bacan",
	],
}
# Urutan sama dengan DECKS. Efek dan nilai tetap berasal dari kartu asal.
const ROYAL_CARDS := {
	"inovasi": [
		"Panen lada melimpah. Terima 150 emas.", "Menang sayembara istana. Terima 100 emas.",
		"Naik kereta kerajaan. Maju ke Mulai.", "Utusan sultan mengundangmu. Maju ke Tidore.",
		"Antar naskah ke istana. Maju ke Sunda.", "Tersesat di hutan. Mundur 3 petak.",
		"Angin buritan mendorong kapalmu. Maju 2 petak.", "Melanggar titah raja. Masuk Kurungan.",
		"Terima surat pengampunan. Simpan 1 Kartu Bebas Kurungan.", "Perbaiki layar kapal. Bayar 80 emas.",
		"Rawat atap bangunan. Bayar 25 emas per tingkat.", "Kapal dagang kembali. Terima 80 emas.",
		"Patih mengirim penjaga. Simpan 1 Kartu Bebas Bencana untuk mencegah kerusakan berikutnya.",
		"Berlayar mencari rempah. Maju ke Bacan.",
		"Gelar pentas wayang. Terima 15 emas dari tiap pemain.", "Naik kuda utusan. Maju 5 petak.",
		"Tamu kehormatan raja. Bebas satu kali sewa.",
		"Pasukan penjaga melindungi dari dua bencana.",
		"Simpan bantuan tukang istana untuk naik satu tingkat gratis.",
		"Simpan surat jalan. Pilih kerajaan tujuan sebagai pengganti lemparan.",
		"Simpan titah bebas pajak untuk satu kali.",
		"Simpan bantuan kayu untuk membangun dengan separuh biaya.",
		"Pundi bocor. Kehilangan 10% emas tunai.",
		"Saudagar asing membeli rempah. Terima 200 emas.",
		"Bintang keberuntungan muncul. Lempar dadu lagi.",
		"Jembatan gantung putus. Mundur 4 petak.",
		"Hadiri perundingan. Maju ke Siak.",
		"Muatan jatuh ke laut. Bayar 100 emas.",
		"Danai sayembara. Bayar 25 emas ke tiap pemain.",
		"Sewa kios laris. Terima 20 emas per tingkat bangunan.",
	],
	"gotong": [
		"Upeti untuk pesta panen. Terima 25 emas dari tiap pemain.", "Adakan jamuan. Bayar 20 emas ke tiap pemain.",
		"Serikat saudagar berbagi laba. Terima 100 emas.", "Jual hasil kebun pala. Terima 60 emas.",
		"Sumbang untuk padepokan. Bayar 50 emas.", "Bangun lumbung bersama. Bayar 40 emas.",
		"Singgah bersama para utusan. Maju ke Balai Istirahat.", "Rakyat membelamu. Simpan 1 Kartu Bebas Kurungan.",
		"Kain tenunmu laris. Terima 120 emas.", "Kembali dari pelayaran. Maju ke Mulai.",
		"Terima hadiah dari istana sebesar 50 emas.", "Perbaiki jalan bersama. Bayar 15 emas per tingkat bangunan.",
		"Rakyat memperkuat bangunanmu. Simpan 1 Kartu Bebas Bencana untuk mencegah kerusakan berikutnya.",
		"Ikut rombongan saudagar. Maju ke Aceh.",
		"Bagikan bekal pelayaran. Bayar 15 emas ke tiap pemain.", "Jemput rombongan yang tertinggal. Mundur 2 petak.",
		"Jamuan hari lahir! Terima 50 emas dari tiap pemain.",
		"Serikat pedagang menanggung satu kali sewa.",
		"Dewan desa memberimu satu kali bebas pajak.",
		"Tukang desa siap membantu. Simpan satu renovasi gratis.",
		"Paguyuban menanggung separuh biaya satu pembangunan.",
		"Simpan tiket kapal. Pilih kerajaan sebagai pengganti lemparan.",
		"Laskar desa melindungi dari dua bencana.",
		"Pengrajin menyewa ruang. Terima 10 emas per tingkat bangunan.",
		"Ikut arak-arakan. Maju 3 petak.",
		"Hadiri pesta rakyat. Maju ke Sunda.",
		"Urun dana balai pengobatan. Sumbang 5% emas tunai.",
		"Bagi persediaan beras. Berikan 30 emas ke tiap pemain.",
		"Menang lomba perahu. Lempar dadu lagi.",
		"Bantu menggali sumur desa. Bayar 75 emas.",
	],
}

const ROYAL_CHALLENGES := {
	12: ["Festival Kerajaan", "Pesta rakyat dimulai! Setiap pemain menerima 100 emas."],
	0: ["Titah Raja", "Raja menunda pembangunan. Putaran ini tidak ada yang bisa membangun."],
	3: ["Kabut Tebal", "Jalur niaga tertutup kabut. Putaran ini semua sewa tinggal separuh."],
	4: ["Kayu Langka", "Pasokan kayu menipis. Putaran ini biaya bangun naik 50%."],
	5: ["Pesta Panen", "Saudagar berdatangan. Putaran ini semua sewa naik 50%."],
}

static var _boards := {}

var mode: String
var map_id := MODERN
var royal: bool:
	get: return map_id == KINGDOM
var unit: String:
	get: return "emas" if royal else "jt"
var levels: Array[String]:
	get: return ROYAL_LEVELS if royal else LEVEL_NAMES
var tiles: Array[Dictionary]


static func of(p_mode: String, p_map := MODERN) -> Board:
	var key := [p_mode, p_map]
	if not _boards.has(key):
		var b := Board.new()
		b.mode = p_mode
		b.map_id = p_map
		b.tiles = QUICK_TILES if p_mode == QUICK else CLASSIC_TILES
		if b.royal:
			b.tiles = b.tiles.duplicate(true)
			for i in SIZE:
				b.tiles[i].name = ROYAL_TILES[p_mode][i]
				if b.tiles[i].kind == Kind.NET:
					b.tiles[i].icon = {5: "ship", 19: "flag", 27: "anchor"}[i]
		_boards[key] = b
	return _boards[key]


func challenge_info(index: int) -> Dictionary:
	if royal and index in ROYAL_CHALLENGES:
		var info := CHALLENGES[index].duplicate()
		info.name = ROYAL_CHALLENGES[index][0]
		info.text = ROYAL_CHALLENGES[index][1]
		return info
	return CHALLENGES[index]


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
	if t.kind != Kind.CITY:
		return t.icon
	return ROYAL_ICONS[t.cluster] if royal else CLUSTERS[t.cluster].icon


## Persentase dibulatkan ke 5 jt, hanya dengan bilangan bulat supaya hasilnya
## sama di server.
static func percent(v: int, pct: int) -> int:
	return (v * pct + 250) / 500 * 5


static func _round10(v: float) -> int:
	return int(round(v / 10.0)) * 10


static func _round5(v: float) -> int:
	return int(round(v / 5.0)) * 5
