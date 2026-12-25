class_name Models
extends RefCounted
## Semua model game, dibuat dari bentuk dasar. Depan bangunan menghadap +z (jalan).

const WHITE := Color("f7eedd")
const STONE := Color("cfc8ba")
const GOLD := Color("eab13c")
const RED := Color("cf5740")
const BRICK := Color("c9693f")
const WOOD := Color("9a6238")
const DARK := Color("3c4a63")
const GLASS := Color("86bfc9")
const LEAF := Color("6f9f45")
const PURPLE := Color("8a5da6")


## Landmark khas tiap petak menurut namanya, muat di lahan sekitar 1,9 x 1,7.
static func landmark(tile_name: String) -> ArrayMesh:
	var k := MeshKit.new()
	match tile_name:
		"Malang": _malang(k)
		"Lampung": _lampung(k)
		"Merauke": _merauke(k)
		"Pelabuhan": _pelabuhan(k)
		"Yogyakarta": _yogyakarta(k)
		"Padang": _padang(k)
		"Kupang": _kupang(k)
		"Pajak": _pajak(k)
		"Denpasar": _denpasar(k)
		"Manado": _manado(k)
		"Labuan Bajo": _labuan_bajo(k)
		"Warung Kopi": _warung_kopi(k)
		"Semarang": _semarang(k)
		"Medan": _medan(k)
		"Bandara": _bandara(k)
		"Banjarmasin": _banjarmasin(k)
		"Masuk Penjara": _masuk_penjara(k)
		"Surabaya": _surabaya(k)
		"Makassar": _makassar(k)
		"Balikpapan": _balikpapan(k)
		"Stasiun": _stasiun(k)
		"Bandung": _bandung(k)
		"Jakarta": _jakarta(k)
		"Nusantara": _nusantara(k)
		"Gotong Royong": _balai(k)
		"Kejutan": _kejutan(k)
		"Mulai": _gapura(k)
		"Penjara": _penjara(k)
		"Bukittinggi": _bukittinggi(k)
		"Palembang": _palembang(k)
		"Ambon": _ambon(k)
		"Pontianak": _pontianak(k)
		"Jayapura": _jayapura(k)
		"Raja Ampat": _raja_ampat(k)
	return k.mesh(true)


static func _gapura(k: MeshKit) -> void:
	# Stasiun keberangkatan dengan gapura lebar.
	k.box(Vector3(0, 0, -0.3), Vector3(3.0, 1.1, 1.3), Color("f29a4a"))
	k.windows(Vector3(0, 0.1, -0.3), Vector3(3.0, 0.9, 1.3), 6, 1, Color("fff1c9"), 2)
	k.gable(Vector3(0, 1.1, -0.3), Vector3(3.2, 0.6, 1.6), RED, WHITE)
	k.box(Vector3(0, 0, 0.5), Vector3(1.3, 1.7, 0.5), WHITE)
	k.box(Vector3(0, 0, 0.72), Vector3(0.7, 1.0, 0.1), Color("6b3a22"))
	k.gable(Vector3(0, 1.7, 0.5), Vector3(1.6, 0.55, 0.8), RED, WHITE)
	k.lathe(Vector3(0, 1.2, 0.76), [Vector2(0.2, 0), Vector2(0, 0.0)], 12, GOLD)
	for x in [-1.3, 1.3]:
		k.box(Vector3(x, 0, 0.4), Vector3(0.45, 1.9, 0.45), WHITE)
		k.hip(Vector3(x, 1.9, 0.4), Vector3(0.65, 0.6, 0.65), RED)
		k.cone(Vector3(x, 2.45, 0.4), 0.05, 0.25, GOLD, 5)


static func _malang(k: MeshKit) -> void:
	# Tugu bundar di kolam teratai dan apel.
	k.cyl(Vector3.ZERO, 0.85, 0.16, STONE, 12)
	k.cyl(Vector3(0, 0.1, 0), 0.72, 0.09, MeshKit.POND, 12)
	k.cyl(Vector3(0, 0.1, 0), 0.26, 0.3, WHITE, 8)
	k.cyl(Vector3(0, 0.4, 0), 0.16, 0.9, Color("55606e"), 6, 0.08)
	k.cone(Vector3(0, 1.3, 0), 0.12, 0.3, GOLD, 6)
	for a in 5:
		var p := Vector3(cos(a * 1.257), 0, sin(a * 1.257)) * 0.5
		k.dome(p + Vector3(0, 0.18, 0), 0.09, Color("f58fb6"), 0.8, false, 5)
	for x in [-0.72, 0.75]:
		k.dome(Vector3(x, 0.02, 0.62), 0.2, Color("d63b3b"), 0.92, true, 8)
		k.box(Vector3(x, 0.36, 0.62), Vector3(0.03, 0.12, 0.03), WOOD)
		k.box(Vector3(x + 0.07, 0.42, 0.62), Vector3(0.12, 0.03, 0.06), LEAF)


static func _lampung(k: MeshKit) -> void:
	# Mahkota siger emas.
	k.box(Vector3.ZERO, Vector3(1.7, 0.35, 0.9), RED)
	k.box(Vector3(0, 0.35, 0), Vector3(1.5, 0.35, 0.6), WHITE)
	for j in 9:
		var t := (j - 4) / 4.0
		k.hip(Vector3(t * 0.72, 0.7, 0), Vector3(0.2, 0.85 - absf(t) * 0.05 + t * t * 0.3 - 0.25 * absf(sin(t * PI)), 0.18), GOLD)
	k.box(Vector3(0, 0.68, 0), Vector3(1.6, 0.14, 0.24), Color("f0a92a"))
	k.box(Vector3(0, 0, 0.45), Vector3(0.5, 0.42, 0.06), Color("6b3a22"))


static func _merauke(k: MeshKit) -> void:
	# Honai dan tugu.
	for p: Vector3 in [Vector3(-0.45, 0, 0.1), Vector3(0.5, 0, -0.3)]:
		k.cyl(p, 0.42, 0.45, WOOD, 10)
		k.dome(p + Vector3(0, 0.42, 0), 0.6, Color("d9b160"), 0.95, false, 10)
		k.box(p + Vector3(0, 0, 0.4), Vector3(0.2, 0.32, 0.1), Color("4a2c1a"))
	k.box(Vector3(0.55, 0, 0.5), Vector3(0.35, 0.15, 0.35), STONE)
	k.hip(Vector3(0.55, 0.15, 0.5), Vector3(0.22, 0.95, 0.22), WHITE, 0.4)
	k.dome(Vector3(0.55, 1.08, 0.5), 0.1, GOLD, 1.0, true, 6)
	k.palm(Vector3(-0.8, 0, -0.5), 1.1)


static func _pelabuhan(k: MeshKit) -> void:
	# Dermaga, peti kemas, derek, dan kapal.
	k.box(Vector3(0, 0, 0.45), Vector3(1.9, 0.07, 0.8), MeshKit.SEA)
	k.box(Vector3(0, 0, -0.4), Vector3(1.9, 0.18, 0.85), STONE)
	for d: Array in [[-0.65, 0, RED], [-0.15, 0, GOLD], [-0.65, 1, Color("2f86ad")], [-0.15, 1, LEAF], [-0.4, 2, RED]]:
		k.box(Vector3(d[0], 0.18 + d[1] * 0.26, -0.5), Vector3(0.46, 0.25, 0.36), d[2])
	for x in [0.42, 0.78]:
		k.box(Vector3(x, 0.18, -0.35), Vector3(0.08, 1.3, 0.08), Color("e8803a"))
	k.box(Vector3(0.6, 1.45, -0.05), Vector3(0.46, 0.12, 1.3), Color("e8803a"))
	k.box(Vector3(0.6, 1.0, 0.4), Vector3(0.03, 0.46, 0.03), DARK)
	k.box(Vector3(0.6, 0.8, 0.4), Vector3(0.3, 0.2, 0.24), Color("2f86ad"))
	_ship(k, Vector3(-0.3, 0.04, 0.5), 0.85, Color("7a4527"), WHITE)


static func _penjara(k: MeshKit) -> void:
	# Bangunan bata berjeruji dengan dua menara jaga.
	k.box(Vector3.ZERO, Vector3(3.0, 0.15, 2.4), STONE)
	k.box(Vector3(0, 0.15, -0.25), Vector3(2.5, 1.3, 1.2), Color("d8c7a6"))
	k.box(Vector3(0, 1.45, -0.25), Vector3(2.7, 0.14, 1.4), DARK)
	for x in [-0.72, 0.72]:
		k.box(Vector3(x, 0.55, 0.36), Vector3(0.62, 0.6, 0.03), Color("3b2b22"))
		for j in 4:
			k.box(Vector3(x - 0.225 + j * 0.15, 0.53, 0.39), Vector3(0.06, 0.64, 0.06), Color("8896a8"))
	k.box(Vector3(0, 0.15, 0.38), Vector3(0.5, 0.9, 0.08), Color("55606e"))
	k.dome(Vector3(0.13, 0.52, 0.42), 0.05, GOLD, 1.0, true, 6)
	for x in [-1.25, 1.25]:
		k.box(Vector3(x, 0.15, 0.45), Vector3(0.5, 1.75, 0.5), BRICK)
		k.windows(Vector3(x, 1.35, 0.45), Vector3(0.5, 0.5, 0.5), 1, 1, GLASS, 1)
		k.hip(Vector3(x, 1.9, 0.45), Vector3(0.72, 0.42, 0.72), DARK)
	k.person(Vector3(0.55, 0.15, 0.85), Color("5a6f86"))


static func _yogyakarta(k: MeshKit) -> void:
	k.box(Vector3.ZERO, Vector3(1.1, 0.14, 1.1), STONE)
	k.box(Vector3(0, 0.14, 0), Vector3(0.75, 0.2, 0.75), WHITE)
	k.box(Vector3(0, 0.34, 0), Vector3(0.45, 0.55, 0.45), WHITE)
	k.box(Vector3(0, 0.5, 0), Vector3(0.48, 0.2, 0.48), GOLD)
	k.box(Vector3(0, 0.89, 0), Vector3(0.58, 0.09, 0.58), GOLD)
	k.lathe(Vector3(0, 0.98, 0), [Vector2(0.24, 0), Vector2(0.17, 0.25), Vector2(0.1, 0.6), Vector2(0, 0.9)], 8, WHITE)
	k.cone(Vector3(0, 1.75, 0), 0.07, 0.22, GOLD, 6)
	for x in [-0.72, 0.72]:
		k.box(Vector3(x, 0, -0.45), Vector3(0.42, 0.42, 0.5), Color("e8d2a0"))
		k.hip(Vector3(x, 0.42, -0.45), Vector3(0.66, 0.2, 0.74), Color("b5552f"), 0.5)
		k.hip(Vector3(x, 0.6, -0.45), Vector3(0.36, 0.32, 0.4), Color("b5552f"), 0.3)


static func _padang(k: MeshKit) -> void:
	for x in [-0.65, 0.0, 0.65]:
		for z in [-0.35, 0.25]:
			k.box(Vector3(x, 0, z), Vector3(0.09, 0.3, 0.09), WOOD)
	k.box(Vector3(0, 0.28, -0.05), Vector3(1.6, 0.55, 0.8), Color("c0452f"))
	k.windows(Vector3(0, 0.3, -0.05), Vector3(1.6, 0.5, 0.8), 5, 1, GOLD)
	k.gonjong(Vector3(0, 0.8, -0.05), 1.95, 1.05, 0.5, 0.62, Color("54413a"))
	k.box(Vector3(0, 0, 0.5), Vector3(0.4, 0.26, 0.35), STONE)
	k.gonjong(Vector3(0, 0.85, 0.45), 0.75, 0.5, 0.25, 0.28, Color("6b5047"))


static func _kupang(k: MeshKit) -> void:
	# Rumah lopo dan daun lontar berbentuk sasando.
	for a in 6:
		var p := Vector3(cos(a * TAU / 6), 0, sin(a * TAU / 6)) * 0.42
		k.cyl(p + Vector3(-0.3, 0, -0.1), 0.05, 0.6, WOOD, 5)
	k.lathe(Vector3(-0.3, 0.5, -0.1), [Vector2(0, 0), Vector2(0.78, 0.0), Vector2(0.55, 0.45), Vector2(0.2, 0.95), Vector2(0, 1.15)], 10, Color("cf9d4c"))
	var c := Vector3(0.62, 0.62, 0.25)
	for j in 9:
		var a := PI * (0.05 + 0.9 * j / 8.0)
		var b := a + 0.33
		var o := c + Vector3(cos(a) * 0.45, sin(a) * 0.55, -0.12)
		var q := c + Vector3(cos(b) * 0.45, sin(b) * 0.55, -0.12)
		if j < 8:
			k.poly([c, o, q], Color("f0d27a") if j % 2 else Color("e0b858"), c - Vector3(0, 0, 1))
			k.poly([c, o, q], Color("cfa648"), c + Vector3(0, 0, 1))
	k.cyl(Vector3(0.62, 0.2, 0.25), 0.07, 0.9, WOOD, 6)
	k.box(Vector3(0.62, 0, 0.25), Vector3(0.4, 0.2, 0.4), STONE)


static func _pajak(k: MeshKit) -> void:
	# Kantor pajak bertiang dengan tumpukan koin.
	k.box(Vector3.ZERO, Vector3(1.7, 0.16, 1.2), STONE)
	k.box(Vector3(0, 0.16, -0.15), Vector3(1.35, 0.75, 0.75), Color("8f7ae0"))
	k.box(Vector3(0, 0.16, 0.24), Vector3(0.3, 0.5, 0.04), WOOD)
	for j in 4:
		k.cyl(Vector3(-0.54 + j * 0.36, 0.16, 0.36), 0.07, 0.75, WHITE, 8)
	k.box(Vector3(0, 0.91, 0), Vector3(1.55, 0.12, 1.05), WHITE)
	k.gable(Vector3(0, 1.03, 0), Vector3(1.6, 0.4, 1.1), Color("6a5a9c"), WHITE)
	for d: Array in [[-0.68, 0.62, 4], [0.68, 0.62, 6]]:
		for j in d[2]:
			k.cyl(Vector3(d[0], j * 0.085, d[1]), 0.18, 0.075, GOLD if j % 2 else GOLD.lightened(0.2), 12)


static func _denpasar(k: MeshKit) -> void:
	# Gerbang belah dan monumen perjuangan bertingkat.
	for s in [-1.0, 1.0]:
		for j in 5:
			var w := 0.5 - j * 0.085
			k.box(Vector3(s * (0.2 + w / 2), j * 0.22, 0.55), Vector3(w, 0.23, 0.36 - j * 0.045), Color("c0643e") if j % 2 else Color("b9b3a6"))
	k.box(Vector3(0, 0, -0.3), Vector3(1.5, 0.2, 1.0), STONE)
	k.box(Vector3(0, 0.2, -0.3), Vector3(0.95, 0.4, 0.75), Color("6b625c"))
	k.windows(Vector3(0, 0.2, -0.3), Vector3(0.95, 0.4, 0.75), 4, 1, GOLD, 3)
	k.hip(Vector3(0, 0.6, -0.3), Vector3(1.15, 0.22, 0.95), Color("4d4038"), 0.6)
	k.box(Vector3(0, 0.8, -0.3), Vector3(0.5, 0.3, 0.45), Color("6b625c"))
	k.lathe(Vector3(0, 1.1, -0.3), [Vector2(0.36, 0), Vector2(0.3, 0.16), Vector2(0.17, 0.5), Vector2(0.06, 0.8), Vector2(0, 0.95)], 8, Color("57504b"))
	k.cone(Vector3(0, 1.95, -0.3), 0.05, 0.18, GOLD, 5)
	k.palm(Vector3(-0.85, 0, -0.1), 0.9)


static func _manado(k: MeshKit) -> void:
	# Jembatan kabel di atas teluk.
	k.box(Vector3(0, 0, 0), Vector3(1.9, 0.08, 1.0), MeshKit.SEA)
	k.box(Vector3(0, 0.4, 0), Vector3(1.9, 0.09, 0.4), Color("55606e"))
	for z in [-0.24, 0.24]:
		k.box(Vector3(0, 0, z), Vector3(0.12, 1.7, 0.09), WHITE)
		for s in [-1, 1]:
			for j in 4:
				var a := Vector3(0, 1.65 - j * 0.22, z)
				var b := Vector3(s * (0.92 - j * 0.2), 0.48, z)
				var u := Vector3(0.018, 0.018, 0)
				k.poly([a - u, a + u, b + u, b - u], RED, a - Vector3(0, 0, 1))
				k.poly([a - u, a + u, b + u, b - u], RED, a + Vector3(0, 0, 1))
	k.box(Vector3(0, 1.62, 0), Vector3(0.14, 0.1, 0.56), WHITE)
	k.palm(Vector3(-0.8, 0.05, -0.65), 0.9)
	k.palm(Vector3(0.8, 0.05, -0.65), 1.05)


static func _ship(k: MeshKit, p: Vector3, s: float, hull: Color, sail: Color, moored := true) -> void:
	k.tag = MeshKit.AFLOAT if moored else 0.0
	k.at(p, 0.0, s)
	k.box(Vector3(0, 0.05, 0), Vector3(1.1, 0.28, 0.42), hull, Color("d9a566"))
	k.hip(Vector3(0, 0.05, 0), Vector3(0.9, 0.05, 0.4), hull, 1.0)
	k.poly([Vector3(0.55, 0.05, -0.21), Vector3(0.55, 0.05, 0.21), Vector3(0.95, 0.42, 0)], hull, Vector3(0, 0.5, 0))
	k.poly([Vector3(0.55, 0.33, 0.21), Vector3(0.55, 0.05, 0.21), Vector3(0.95, 0.42, 0)], hull, Vector3(0, 0.2, 0))
	k.poly([Vector3(0.55, 0.33, -0.21), Vector3(0.55, 0.05, -0.21), Vector3(0.95, 0.42, 0)], hull, Vector3(0, 0.2, 0))
	k.poly([Vector3(0.55, 0.33, -0.21), Vector3(0.55, 0.33, 0.21), Vector3(0.95, 0.42, 0)], Color("d9a566"), Vector3(0.5, 0, 0))
	k.box(Vector3(-0.38, 0.33, 0), Vector3(0.28, 0.16, 0.3), WHITE)
	for x in [-0.1, 0.35]:
		k.cyl(Vector3(x, 0.3, 0), 0.025, 1.25, WOOD, 5)
		for f in [-1.0, 1.0]:
			k.poly([Vector3(x - 0.02, 0.45, 0), Vector3(x - 0.02, 1.5, 0), Vector3(x - 0.42, 0.5, 0.12)], sail, Vector3(x, 0.8, f))
	for f in [-1.0, 1.0]:
		k.poly([Vector3(0.38, 1.35, 0), Vector3(0.4, 0.5, 0), Vector3(0.95, 0.45, 0)], sail, Vector3(0.6, 0.8, f))
	k.tag = 0.0
	k.home()


static func _labuan_bajo(k: MeshKit) -> void:
	k.box(Vector3(0, 0, 0.1), Vector3(1.9, 0.07, 1.3), MeshKit.SEA)
	_ship(k, Vector3(-0.1, 0.05, 0.25), 1.0, Color("7a4527"), WHITE)
	k.lathe(Vector3(0.45, 0, -0.55), [Vector2(0.55, 0), Vector2(0.35, 0.45), Vector2(0, 0.75)], 6, Color("8fc95a"))
	k.lathe(Vector3(-0.4, 0, -0.6), [Vector2(0.45, 0), Vector2(0.2, 0.4), Vector2(0, 0.5)], 6, Color("7dbb4c"))


static func _warung_kopi(k: MeshKit) -> void:
	# Warung kopi dengan cangkir raksasa di atap.
	k.box(Vector3(0, 0, -0.3), Vector3(2.4, 1.1, 1.5), Color("f4d9a8"))
	k.windows(Vector3(0, 0.1, -0.3), Vector3(2.4, 0.9, 1.5), 4, 1, Color("8a4b28"))
	for j in 8:
		k.box(Vector3(-1.05 + j * 0.3, 0.95, 0.65), Vector3(0.3, 0.1, 0.6), RED if j % 2 else WHITE)
	k.box(Vector3(0, 1.1, -0.3), Vector3(2.6, 0.14, 1.7), Color("8a4b28"))
	k.cyl(Vector3(0, 1.24, -0.3), 0.75, 0.08, WHITE, 12)
	k.lathe(Vector3(0, 1.3, -0.3), [Vector2(0.35, 0), Vector2(0.52, 0.35), Vector2(0.56, 0.75), Vector2(0.47, 0.75), Vector2(0.45, 0.66)], 12, WHITE)
	k.cyl(Vector3(0, 1.4, -0.3), 0.46, 0.55, Color("5a3018"), 12)
	k.box(Vector3(0.66, 1.55, -0.3), Vector3(0.28, 0.09, 0.12), WHITE)
	k.box(Vector3(0.66, 1.85, -0.3), Vector3(0.28, 0.09, 0.12), WHITE)
	k.box(Vector3(0.76, 1.55, -0.3), Vector3(0.09, 0.38, 0.12), WHITE)
	for x in [-0.8, 0.1, 0.9]:
		k.cyl(Vector3(x, 0, 1.2), 0.2, 0.32, WOOD, 8)
		k.person(Vector3(x + 0.35, 0, 1.2), [RED, Color("3f8fd2"), GOLD][int(x + 1.0) % 3])


static func _semarang(k: MeshKit) -> void:
	# Gedung seribu pintu dengan dua menara.
	k.box(Vector3(0, 0, -0.1), Vector3(1.8, 0.85, 0.8), WHITE)
	k.windows(Vector3(0, 0, -0.1), Vector3(1.8, 0.85, 0.8), 7, 2, Color("8a5a34"), 3)
	k.gable(Vector3(0, 0.85, -0.1), Vector3(1.9, 0.45, 0.95), BRICK, WHITE)
	for x in [-0.45, 0.45]:
		k.box(Vector3(x, 0, 0.3), Vector3(0.4, 1.2, 0.4), WHITE)
		k.windows(Vector3(x, 0.1, 0.3), Vector3(0.4, 1.1, 0.4), 1, 3, Color("8a5a34"), 1)
		k.lathe(Vector3(x, 1.2, 0.3), [Vector2(0.27, 0), Vector2(0.24, 0.2), Vector2(0.13, 0.36), Vector2(0, 0.5)], 8, Color("5a6f86"))
		k.cone(Vector3(x, 1.65, 0.3), 0.03, 0.2, GOLD, 5)


static func _medan(k: MeshKit) -> void:
	# Istana kuning.
	var y := Color("ffd45e")
	k.box(Vector3(0, 0, -0.1), Vector3(1.85, 0.2, 1.0), WHITE)
	k.box(Vector3(0, 0.2, -0.15), Vector3(1.7, 0.55, 0.8), y)
	k.windows(Vector3(0, 0.2, -0.15), Vector3(1.7, 0.55, 0.8), 6, 1, Color("3f8f6b"), 3)
	k.hip(Vector3(0, 0.75, -0.15), Vector3(1.8, 0.35, 0.95), Color("e8963a"), 0.55)
	k.box(Vector3(0, 0.2, 0.32), Vector3(0.6, 0.8, 0.4), y)
	k.box(Vector3(0, 0.2, 0.52), Vector3(0.28, 0.5, 0.05), Color("3f8f6b"))
	k.lathe(Vector3(0, 1.0, 0.3), [Vector2(0.34, 0), Vector2(0.38, 0.14), Vector2(0.26, 0.36), Vector2(0.06, 0.52), Vector2(0, 0.72)], 10, Color("3f8f6b"))
	for x in [-0.75, 0.75]:
		k.box(Vector3(x, 0.2, 0.1), Vector3(0.28, 0.75, 0.28), y)
		k.dome(Vector3(x, 0.95, 0.1), 0.18, Color("3f8f6b"), 1.2, false, 8)
		k.cone(Vector3(x, 1.14, 0.1), 0.03, 0.16, GOLD, 5)



static func _bandara(k: MeshKit) -> void:
	# Menara pengawas, terminal, dan pesawat di landasan.
	k.box(Vector3(0, 0, 0.35), Vector3(1.9, 0.05, 0.9), Color("6f7a86"))
	for j in 5:
		k.box(Vector3(-0.72 + j * 0.36, 0.05, 0.68), Vector3(0.2, 0.012, 0.05), WHITE)
	k.box(Vector3(0.25, 0, -0.5), Vector3(1.3, 0.42, 0.55), WHITE)
	k.windows(Vector3(0.25, 0, -0.5), Vector3(1.3, 0.42, 0.55), 6, 1, GLASS)
	k.box(Vector3(0.25, 0.42, -0.5), Vector3(1.4, 0.08, 0.65), Color("2f86ad"))
	k.cyl(Vector3(-0.68, 0, -0.5), 0.15, 1.15, WHITE, 10, 0.12)
	k.cyl(Vector3(-0.68, 1.15, -0.5), 0.18, 0.3, GLASS, 10, 0.28)
	k.cyl(Vector3(-0.68, 1.45, -0.5), 0.32, 0.09, RED, 10)
	k.cyl(Vector3(-0.68, 1.54, -0.5), 0.02, 0.25, DARK, 5)
	# Badan pesawat dibaringkan, hidungnya ke +x.
	k.xf = Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-0.6, 0.34, 0.3))
	k.lathe(Vector3.ZERO, [Vector2(0.05, 0), Vector2(0.16, 0.28), Vector2(0.17, 0.95), Vector2(0.1, 1.2), Vector2(0, 1.28)], 12, WHITE)
	k.home()
	k.box(Vector3(0.02, 0.29, 0.3), Vector3(0.3, 0.05, 1.25), Color("2f86ad"))
	k.box(Vector3(-0.5, 0.36, 0.3), Vector3(0.18, 0.04, 0.5), Color("2f86ad"))
	k.box(Vector3(-0.52, 0.4, 0.3), Vector3(0.2, 0.36, 0.05), RED)
	k.box(Vector3(0.5, 0.4, 0.3), Vector3(0.09, 0.07, 0.22), DARK)
	for z in [0.0, 0.6]:
		k.cyl(Vector3(0.05, 0.05, z), 0.06, 0.24, DARK, 8)


static func _banjarmasin(k: MeshKit) -> void:
	# Rumah Banjar beratap tinggi dan pasar terapung.
	k.box(Vector3(0, 0, 0.55), Vector3(1.9, 0.07, 0.65), MeshKit.RIVER)
	k.box(Vector3(0, 0.18, -0.3), Vector3(1.5, 0.4, 0.75), Color("e0a75a"))
	k.windows(Vector3(0, 0.18, -0.3), Vector3(1.5, 0.4, 0.75), 5, 1, WOOD)
	k.hip(Vector3(0, 0.58, -0.3), Vector3(1.75, 0.22, 0.95), Color("7b4a2e"), 0.6)
	k.gable(Vector3(0, 0.62, -0.3), Vector3(0.6, 0.95, 0.75), Color("8f5836"), Color("e0a75a"))
	k.tag = MeshKit.AFLOAT
	for d: Array in [[-0.45, RED], [0.45, GOLD]]:
		k.hip(Vector3(d[0], 0.04, 0.6), Vector3(0.62, 0.14, 0.26), WOOD, 1.15)
		for j in 3:
			k.dome(Vector3(d[0] - 0.16 + j * 0.13, 0.16, 0.6), 0.075, [LEAF, d[1], Color("f28a30")][j], 1.0, true, 5)
		k.person(Vector3(d[0] + 0.24, 0.1, 0.6), d[1], 0.8)
	k.tag = 0.0


static func _masuk_penjara(k: MeshKit) -> void:
	# Pos polisi dengan lampu sirene dan palang jalan.
	k.box(Vector3.ZERO, Vector3(2.8, 0.15, 2.2), STONE)
	k.box(Vector3(-0.45, 0.15, -0.4), Vector3(1.5, 1.15, 1.0), WHITE)
	k.windows(Vector3(-0.45, 0.35, -0.4), Vector3(1.5, 0.8, 1.0), 3, 1, GLASS)
	k.box(Vector3(-0.45, 0.2, -0.4), Vector3(1.53, 0.2, 1.03), Color("2a6f97"))
	k.box(Vector3(-0.45, 1.3, -0.4), Vector3(1.75, 0.16, 1.25), Color("2a6f97"))
	for d: Array in [[-0.7, RED], [-0.2, Color("3f8fd2")]]:
		k.cyl(Vector3(d[0], 1.46, -0.4), 0.22, 0.08, DARK, 12)
		k.cyl(Vector3(d[0], 1.54, -0.4), 0.18, 0.2, d[1], 12)
		k.dome(Vector3(d[0], 1.74, -0.4), 0.18, d[1], 0.9, false, 12)
	k.box(Vector3(1.0, 0.15, 0.7), Vector3(0.26, 0.6, 0.26), DARK)
	for j in 6:
		k.box(Vector3(0.75 - j * 0.32, 0.55, 0.7), Vector3(0.32, 0.12, 0.1), WHITE if j % 2 else RED)
	k.person(Vector3(0.75, 0.15, -0.1), Color("2a6f97"), 1.3)
	for x in [-0.95, -0.35]:
		k.cone(Vector3(x, 0.15, 0.92), 0.13, 0.34, Color("e8803a"), 8)


static func _surabaya(k: MeshKit) -> void:
	# Tugu Pahlawan dan deretan kolom.
	k.cyl(Vector3.ZERO, 0.8, 0.1, STONE, 12)
	k.cyl(Vector3(0, 0.1, 0), 0.5, 0.12, WHITE, 10)
	k.lathe(Vector3(0, 0.2, 0), [Vector2(0.2, 0), Vector2(0.15, 0.9), Vector2(0.09, 1.6), Vector2(0, 1.95)], 10, WHITE)
	for a in 7:
		var t := PI + PI * a / 6.0
		var p := Vector3(cos(t) * 0.72, 0.08, sin(t) * 0.72)
		k.cyl(p, 0.06, 0.55, STONE, 6)
		k.box(p + Vector3(0, 0.55, 0), Vector3(0.2, 0.08, 0.2), RED)
	k.person(Vector3(0.4, 0.1, 0.55), RED)
	k.tree(Vector3(-0.78, 0, 0.55), 0.7)
	k.tree(Vector3(0.82, 0, 0.45), 0.6)


static func _makassar(k: MeshKit) -> void:
	# Benteng tepi laut beratap merah dan kapal pinisi.
	for x in [-0.85, 0.85]:
		k.hip(Vector3(x, 0, -0.65), Vector3(0.42, 0.42, 0.42), Color("8a7f72"), 0.75)
		k.hip(Vector3(x, 0, 0.12), Vector3(0.42, 0.42, 0.42), Color("8a7f72"), 0.75)
	k.box(Vector3(0, 0, -0.65), Vector3(1.6, 0.3, 0.16), Color("9d9183"))
	k.box(Vector3(0, 0, 0.14), Vector3(1.6, 0.3, 0.16), Color("9d9183"))
	k.box(Vector3(0, 0, 0.23), Vector3(0.34, 0.24, 0.05), WOOD)
	for d: Array in [[-0.42, 0.62], [0.36, 0.8]]:
		k.box(Vector3(d[0], 0, -0.28), Vector3(d[1], 0.6, 0.42), WHITE)
		k.windows(Vector3(d[0], 0.12, -0.28), Vector3(d[1], 0.48, 0.42), 4, 1, Color("4f7f6b"), 2)
		k.gable(Vector3(d[0], 0.6, -0.28), Vector3(d[1] + 0.12, 0.42, 0.56), Color("b5552f"), WHITE)
	k.box(Vector3(0.1, 0, 0.62), Vector3(1.7, 0.06, 0.5), MeshKit.SEA)
	_ship(k, Vector3(0.1, 0.04, 0.6), 0.8, Color("8c3f28"), Color("fff3d6"))


static func _balikpapan(k: MeshKit) -> void:
	# Kilang.
	for p: Vector3 in [Vector3(-0.5, 0, 0.2), Vector3(0.15, 0, 0.35)]:
		k.cyl(p, 0.32, 0.5, WHITE, 12)
		k.cyl(p + Vector3(0, 0.3, 0), 0.33, 0.1, Color("3f8fd2"), 12)
		k.dome(p + Vector3(0, 0.5, 0), 0.32, Color("e3e8ee"), 0.35, false, 12)
	k.cyl(Vector3(0.65, 0, -0.35), 0.13, 1.6, Color("d5dde6"), 8)
	k.cyl(Vector3(0.65, 1.2, -0.35), 0.135, 0.18, RED, 8)
	k.lathe(Vector3(0.65, 1.6, -0.35), [Vector2(0.09, 0), Vector2(0.16, 0.15), Vector2(0, 0.5)], 6, Color("ff9a2e"))
	k.cyl(Vector3(0.28, 0, -0.45), 0.11, 1.15, Color("f0b43c"), 8)
	k.box(Vector3(-0.35, 0, -0.45), Vector3(0.8, 0.65, 0.4), Color("d9731a"))
	k.windows(Vector3(-0.35, 0, -0.45), Vector3(0.8, 0.65, 0.4), 3, 2, GLASS, 1)
	for y in [0.25, 0.8]:
		k.box(Vector3(0.3, y, -0.4), Vector3(0.75, 0.06, 0.06), RED)


static func _stasiun(k: MeshKit) -> void:
	# Peron beratap dan kereta di atas rel.
	k.box(Vector3(0, 0, -0.45), Vector3(1.8, 0.16, 0.7), STONE)
	k.box(Vector3(0, 0.16, -0.55), Vector3(1.3, 0.55, 0.42), Color("f2d9a2"))
	k.windows(Vector3(0, 0.16, -0.55), Vector3(1.3, 0.55, 0.42), 5, 1, WOOD)
	k.gable(Vector3(0, 0.71, -0.5), Vector3(1.75, 0.38, 0.8), BRICK, WHITE)
	k.box(Vector3(0, 0.71, -0.5), Vector3(0.36, 0.75, 0.36), WHITE)
	k.hip(Vector3(0, 1.46, -0.5), Vector3(0.52, 0.3, 0.52), BRICK)
	k.at(Vector3(0, 1.22, -0.31))
	k.xf.basis = Basis(Vector3.RIGHT, PI / 2)
	k.cyl(Vector3.ZERO, 0.13, 0.03, DARK, 12)
	k.cyl(Vector3(0, 0.02, 0), 0.1, 0.03, WHITE, 12)
	k.home()
	for j in 8:
		k.box(Vector3(-0.84 + j * 0.24, 0, 0.35), Vector3(0.1, 0.04, 0.55), WOOD)
	for z in [0.2, 0.5]:
		k.box(Vector3(0, 0.04, z), Vector3(1.9, 0.04, 0.05), DARK)
	for d: Array in [[-0.52, 0.78], [0.38, 0.92]]:
		k.box(Vector3(d[0], 0.12, 0.35), Vector3(d[1], 0.5, 0.42), Color("e8803a"))
		k.box(Vector3(d[0], 0.36, 0.35), Vector3(d[1] - 0.1, 0.16, 0.44), Color("d8f0f0"))
		k.box(Vector3(d[0], 0.62, 0.35), Vector3(d[1] - 0.08, 0.07, 0.36), WHITE)
	k.box(Vector3(0.85, 0.34, 0.35), Vector3(0.03, 0.18, 0.32), DARK)


static func _bandung(k: MeshKit) -> void:
	# Gedung Sate.
	k.box(Vector3(0, 0, -0.1), Vector3(1.85, 0.6, 0.75), WHITE)
	k.windows(Vector3(0, 0, -0.1), Vector3(1.85, 0.6, 0.75), 8, 2, Color("5a6f86"), 3)
	k.hip(Vector3(0, 0.6, -0.1), Vector3(1.95, 0.35, 0.9), Color("a5674a"), 0.6)
	k.box(Vector3(0, 0, 0.1), Vector3(0.7, 0.85, 0.7), WHITE)
	k.box(Vector3(0, 0.05, 0.46), Vector3(0.3, 0.45, 0.04), WOOD)
	k.box(Vector3(0, 0.85, 0.0), Vector3(0.5, 0.25, 0.5), WHITE)
	k.hip(Vector3(0, 1.1, 0.0), Vector3(0.75, 0.22, 0.75), Color("5a4a44"), 0.55)
	k.hip(Vector3(0, 1.3, 0.0), Vector3(0.45, 0.22, 0.45), Color("5a4a44"), 0.4)
	k.cyl(Vector3(0, 1.45, 0), 0.02, 0.6, DARK, 5)
	for j in 4:
		k.dome(Vector3(0, 1.56 + j * 0.11, 0), 0.055, GOLD, 0.9, true, 6)


static func _jakarta(k: MeshKit) -> void:
	# Monas diapit menara kota.
	for d: Array in [[-0.7, -0.45, 1.5, Color("5aa9e6")], [0.72, -0.45, 1.85, Color("6fd0c5")]]:
		k.box(Vector3(d[0], 0, d[1]), Vector3(0.48, d[2], 0.48), d[3])
		k.windows(Vector3(d[0], 0.05, d[1]), Vector3(0.48, d[2] - 0.05, 0.48), 3, 7, Color("eafaff"), 3)
	k.box(Vector3(0, 0, 0.15), Vector3(1.0, 0.1, 1.0), STONE)
	k.lathe(Vector3(0, 0.1, 0.15), [Vector2(0.18, 0), Vector2(0.2, 0.15), Vector2(0.48, 0.42), Vector2(0.48, 0.5), Vector2(0, 0.5)], 4, WHITE, PI / 4)
	k.lathe(Vector3(0, 0.6, 0.15), [Vector2(0.13, 0), Vector2(0.07, 1.25)], 4, WHITE, PI / 4)
	k.lathe(Vector3(0, 1.82, 0.15), [Vector2(0.07, 0), Vector2(0.17, 0.06), Vector2(0.17, 0.12), Vector2(0, 0.12)], 8, WHITE)
	k.lathe(Vector3(0, 1.94, 0.15), [Vector2(0.09, 0), Vector2(0.14, 0.12), Vector2(0.05, 0.3), Vector2(0, 0.42)], 7, GOLD)


static func _nusantara(k: MeshKit) -> void:
	# Istana dengan sayap burung terentang.
	k.box(Vector3(0, 0, 0.1), Vector3(1.8, 0.12, 1.1), WHITE)
	k.box(Vector3(0, 0.12, 0.1), Vector3(1.0, 0.5, 0.6), GLASS)
	k.windows(Vector3(0, 0.12, 0.1), Vector3(1.0, 0.5, 0.6), 7, 1, WHITE, 4)
	for s in [-1.0, 1.0]:
		for j in 7:
			var t := j / 6.0
			var x: float = s * (0.12 + t * 0.85)
			k.box(Vector3(x, 0.3 + t * 0.25, -0.25 - t * 0.1), Vector3(0.12, 0.85 + 0.75 * sin(t * 2.2), 0.1), Color("3f9d86") if j % 2 else Color("54b89c"))
	k.box(Vector3(0, 0.6, -0.1), Vector3(0.24, 0.8, 0.24), GOLD)
	k.dome(Vector3(0, 1.35, -0.05), 0.15, GOLD, 1.0, true, 7)
	k.cone(Vector3(0, 1.4, 0.1), 0.06, 0.12, Color("f0a92a"), 5)
	k.tree(Vector3(-0.75, 0.1, 0.55), 0.55)
	k.tree(Vector3(0.75, 0.1, 0.55), 0.55)


static func _bukittinggi(k: MeshKit) -> void:
	# Menara jam beratap gonjong.
	k.box(Vector3.ZERO, Vector3(1.3, 0.14, 1.1), STONE)
	k.box(Vector3(0, 0.14, 0), Vector3(0.85, 0.35, 0.7), WHITE)
	k.box(Vector3(0, 0.14, 0.36), Vector3(0.24, 0.27, 0.04), WOOD)
	for j in 3:
		var w := 0.58 - j * 0.05
		k.box(Vector3(0, 0.49 + j * 0.42, 0), Vector3(w, 0.42, w), WHITE)
		k.box(Vector3(0, 0.86 + j * 0.42, 0), Vector3(w + 0.08, 0.06, w + 0.08), BRICK)
	for a in 4:
		k.at(Vector3.ZERO, a * PI / 2)
		k.xf.basis = k.xf.basis * Basis(Vector3.RIGHT, PI / 2)
		k.cyl(Vector3(0, 0.245, -1.54), 0.17, 0.03, DARK, 12)
		k.cyl(Vector3(0, 0.26, -1.54), 0.14, 0.03, Color("fffaf0"), 12)
	k.home()
	k.gonjong(Vector3(0, 1.78, 0), 0.85, 0.62, 0.2, 0.34, Color("54413a"))
	k.gonjong(Vector3(0, 1.98, 0), 0.5, 0.36, 0.16, 0.24, Color("6b5047"))
	k.tree(Vector3(-0.75, 0, 0.45), 0.6)
	k.tree(Vector3(0.78, 0, 0.4), 0.7)


static func _palembang(k: MeshKit) -> void:
	# Jembatan merah bermenara kembar di atas sungai.
	k.box(Vector3(0, 0, 0), Vector3(1.9, 0.08, 1.1), MeshKit.RIVER)
	k.box(Vector3(0, 0.45, 0), Vector3(1.95, 0.1, 0.42), Color("6b625c"))
	for x in [-0.45, 0.45]:
		k.box(Vector3(x, 0, 0), Vector3(0.24, 0.45, 0.62), STONE)
		for z in [-0.26, 0.26]:
			k.box(Vector3(x, 0.45, z), Vector3(0.17, 1.35, 0.12), RED)
		for y in [0.95, 1.4, 1.68]:
			k.box(Vector3(x, y, 0), Vector3(0.14, 0.1, 0.44), RED)
	for z in [-0.23, 0.23]:
		k.box(Vector3(0, 0.62, z), Vector3(1.95, 0.05, 0.04), RED)
	_ship(k, Vector3(0.05, 0.04, 0.42), 0.42, WOOD, GOLD)


static func _ambon(k: MeshKit) -> void:
	# Gong perdamaian di gerbang batu.
	k.cyl(Vector3.ZERO, 0.85, 0.12, STONE, 12)
	k.cyl(Vector3(0, 0.12, 0), 0.62, 0.12, WHITE, 12)
	for x in [-0.55, 0.55]:
		k.box(Vector3(x, 0.24, 0), Vector3(0.16, 1.15, 0.24), Color("8a6a4c"))
	k.gable(Vector3(0, 1.39, 0), Vector3(1.5, 0.35, 0.5), Color("b5552f"), WHITE)
	k.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.82, 0))
	k.cyl(Vector3(0, -0.06, 0), 0.42, 0.12, GOLD, 16)
	k.cyl(Vector3(0, 0.05, 0), 0.3, 0.04, Color("cf8f2a"), 16)
	k.dome(Vector3(0, 0.08, 0), 0.13, GOLD, 0.7, false, 10)
	k.home()
	k.palm(Vector3(-0.8, 0, -0.5), 0.95)
	k.palm(Vector3(0.82, 0, -0.45), 1.05)


static func _pontianak(k: MeshKit) -> void:
	# Tugu garis khatulistiwa: tiang, busur, dan panah.
	k.box(Vector3(0, 0, 0), Vector3(1.8, 0.1, 1.2), STONE)
	k.box(Vector3(0, 0.1, 0), Vector3(0.1, 0.012, 1.2), GOLD)
	k.cyl(Vector3(0, 0.1, 0), 0.5, 0.35, WHITE, 12, 0.44)
	for a in 4:
		var p := Vector3(cos(a * PI / 2 + PI / 4), 0, sin(a * PI / 2 + PI / 4)) * 0.2
		k.cyl(p + Vector3(0, 0.45, 0), 0.05, 0.85 + 0.15 * (a % 2), Color("3b2b22"), 6)
	for j in 14:
		var a := TAU * j / 14
		var b := TAU * (j + 1) / 14
		var c := Vector3(0, 1.45, 0)
		var u := Vector3(cos(a), sin(a), 0)
		var w := Vector3(cos(b), sin(b), 0)
		for f in [-1.0, 1.0]:
			k.poly([c + u * 0.36, c + w * 0.36, c + w * 0.46, c + u * 0.46], DARK, c - Vector3(0, 0, f))
	k.box(Vector3(0, 1.42, 0), Vector3(1.25, 0.07, 0.07), GOLD)
	for f in [-1.0, 1.0]:
		k.poly([Vector3(0.6, 1.32, 0), Vector3(0.86, 1.455, 0), Vector3(0.6, 1.59, 0)], GOLD, Vector3(0.6, 1.45, f))
	k.tree(Vector3(-0.72, 0.08, 0.4), 0.55)
	k.tree(Vector3(0.74, 0.08, 0.35), 0.5)


static func _jayapura(k: MeshKit) -> void:
	# Jembatan dua lengkung merah di atas teluk.
	k.box(Vector3(0, 0, 0), Vector3(1.9, 0.08, 1.1), MeshKit.SEA)
	k.box(Vector3(0, 0.34, 0), Vector3(1.95, 0.08, 0.44), WHITE)
	for x in [-0.92, 0.0, 0.92]:
		k.box(Vector3(x, 0, 0), Vector3(0.14, 0.34, 0.4), STONE)
	for x in [-0.46, 0.46]:
		for z in [-0.23, 0.23]:
			for j in 7:
				var a := PI * j / 7.0
				var b := PI * (j + 1) / 7.0
				var p := Vector3(x - cos(a) * 0.45, 0.42 + sin(a) * 0.72, z)
				var q := Vector3(x - cos(b) * 0.45, 0.42 + sin(b) * 0.72, z)
				var out := Vector3(-cos((a + b) / 2), sin((a + b) / 2), 0) * 0.09
				for f in [-1.0, 1.0]:
					k.poly([p, q, q + out, p + out], RED, p - Vector3(0, 0, f))
				k.poly([p + out - Vector3(0, 0, 0.03), q + out - Vector3(0, 0, 0.03), q + out + Vector3(0, 0, 0.03), p + out + Vector3(0, 0, 0.03)], RED.lightened(0.1), Vector3(x, 0.2, z))
				if j in [2, 3, 4]:
					k.box(Vector3(p.x, 0.42, z), Vector3(0.025, p.y - 0.42, 0.025), WHITE)
	k.lathe(Vector3(-0.62, 0, -0.65), [Vector2(0.4, 0), Vector2(0.22, 0.4), Vector2(0, 0.55)], 6, LEAF)
	k.lathe(Vector3(0.6, 0, -0.65), [Vector2(0.45, 0), Vector2(0.2, 0.5), Vector2(0, 0.7)], 6, Color("5f8f3c"))


static func _raja_ampat(k: MeshKit) -> void:
	# Pulau karst berbentuk jamur di laguna.
	k.box(Vector3(0, 0, 0), Vector3(1.9, 0.08, 1.5), MeshKit.SEA)
	k.box(Vector3(0, 0.02, 0.1), Vector3(1.2, 0.08, 0.8), Color("8fd0cb", MeshKit.SEA.a))
	for d: Array in [[-0.55, -0.35, 1.0], [0.1, -0.5, 1.3], [0.65, -0.15, 0.85], [-0.2, 0.3, 0.6], [0.45, 0.5, 0.45], [-0.75, 0.45, 0.4]]:
		var s: float = d[2]
		var p := Vector3(d[0], 0.06, d[1])
		k.lathe(p, [Vector2(0.2 * s, 0), Vector2(0.33 * s, 0.22 * s), Vector2(0.3 * s, 0.4 * s)], 7, Color("cfc4ae"), s * 3)
		k.dome(p + Vector3(0, 0.38 * s, 0), 0.34 * s, LEAF if s > 0.7 else Color("86b257"), 1.15, false, 7)
	_ship(k, Vector3(0.0, 0.05, 0.62), 0.4, WOOD, WHITE)


static func _balai(k: MeshKit) -> void:
	# Pendopo terbuka tempat warga berkumpul.
	k.box(Vector3.ZERO, Vector3(1.6, 0.16, 1.2), STONE)
	for x in [-0.6, 0.6]:
		for z in [-0.42, 0.42]:
			k.cyl(Vector3(x, 0.16, z), 0.05, 0.6, WOOD, 6)
	k.hip(Vector3(0, 0.74, 0), Vector3(1.8, 0.25, 1.4), Color("cc6a3a"), 0.55)
	k.hip(Vector3(0, 0.96, 0), Vector3(0.95, 0.5, 0.72), Color("b5552f"), 0.35)
	k.person(Vector3(-0.25, 0.16, 0.1), RED)
	k.person(Vector3(0.05, 0.16, 0.25), GOLD)
	k.person(Vector3(0.32, 0.16, 0.05), Color("3f8fd2"))


static func _kejutan(k: MeshKit) -> void:
	# Kotak kado besar berpita.
	k.cyl(Vector3.ZERO, 0.85, 0.1, STONE, 14)
	k.box(Vector3(0, 0.1, 0), Vector3(1.05, 0.75, 1.05), Color("4fb3e8"))
	k.box(Vector3(0, 0.85, 0), Vector3(1.2, 0.24, 1.2), Color("2f86ad"))
	for s: Vector3 in [Vector3(0.24, 0.76, 1.09), Vector3(1.09, 0.76, 0.24)]:
		k.box(Vector3(0, 0.1, 0), s, GOLD)
	for s: Vector3 in [Vector3(0.24, 0.26, 1.24), Vector3(1.24, 0.26, 0.24)]:
		k.box(Vector3(0, 0.85, 0), s, GOLD)
	for s in [-1.0, 1.0]:
		k.at(Vector3(0, 1.1, 0))
		k.xf.basis = Basis(Vector3.BACK, -s * 0.95)
		k.dome(Vector3(0, 0.02, 0), 0.24, RED, 1.5, true, 10)
	k.home()
	k.dome(Vector3(0, 1.08, 0), 0.14, Color("b8442f"), 1.0, true, 10)


# --- Bangunan --------------------------------------------------------------

## Tingkat 0 (lahan), 1 (warung), 2 (ruko), 3 (gedung); warna mengikuti kluster.
## Tingkat 4 adalah landmark kotanya sendiri, lihat World.
static func building(level: int, accent: Color) -> ArrayMesh:
	var k := MeshKit.new()
	var soft := accent.lightened(0.25)
	match level:
		0:
			k.box(Vector3.ZERO, Vector3(1.75, 0.06, 1.25), Color("abc27a"))
			k.box(Vector3(-0.45, 0.06, 0.25), Vector3(0.05, 0.4, 0.05), WOOD)
			k.box(Vector3(-0.45, 0.35, 0.28), Vector3(0.5, 0.3, 0.05), soft)
			k.tree(Vector3(0.5, 0.05, -0.2), 0.75)
			k.rock(Vector3(0.1, 0.05, 0.3), 0.4)
		1:
			# Warung kayu dengan tenda bergaris.
			k.box(Vector3.ZERO, Vector3(1.75, 0.06, 1.35), Color("d9c9a3"))
			k.box(Vector3(0, 0.06, -0.25), Vector3(1.3, 0.75, 0.7), Color("c08a55"))
			k.box(Vector3(0, 0.4, 0.105), Vector3(1.1, 0.36, 0.02), Color("4a3122"))
			k.box(Vector3(0, 0.06, 0.28), Vector3(1.3, 0.34, 0.24), soft)
			k.box(Vector3(0, 0.4, 0.28), Vector3(1.4, 0.05, 0.32), WOOD)
			for j in 4:
				k.cyl(Vector3(-0.45 + j * 0.3, 0.45, 0.26), 0.07, 0.14, [GOLD, RED, LEAF, WHITE][j], 7)
			for j in 7:
				var x := -0.72 + j * 0.24
				var c := accent if j % 2 == 0 else WHITE
				k.poly([Vector3(x - 0.12, 0.98, -0.1), Vector3(x + 0.12, 0.98, -0.1), Vector3(x + 0.12, 0.74, 0.62), Vector3(x - 0.12, 0.74, 0.62)], c, Vector3(x, 0, 0))
				k.poly([Vector3(x - 0.12, 0.74, 0.62), Vector3(x + 0.12, 0.74, 0.62), Vector3(x + 0.12, 0.64, 0.62), Vector3(x - 0.12, 0.64, 0.62)], c.darkened(0.08), Vector3(x, 0.7, 0))
			k.gable(Vector3(0, 0.81, -0.28), Vector3(1.5, 0.42, 0.95), Color("b5603c"), Color("c08a55"))
			for x in [-0.8, 0.8]:
				k.box(Vector3(x, 0, 0.58), Vector3(0.05, 0.74, 0.05), WOOD)
			k.box(Vector3(0.35, 0.06, 0.56), Vector3(0.5, 0.18, 0.16), WOOD)
		2:
			# Ruko dua pintu dengan toren air di atap.
			k.box(Vector3.ZERO, Vector3(1.75, 0.06, 1.35), Color("d9c9a3"))
			k.box(Vector3(0, 0.06, -0.1), Vector3(1.55, 1.65, 0.95), WHITE)
			for x in [-0.39, 0.39]:
				k.box(Vector3(x, 0.06, 0.38), Vector3(0.64, 0.52, 0.03), Color("9fb0b5"))
				for j in 4:
					k.box(Vector3(x, 0.14 + j * 0.11, 0.4), Vector3(0.64, 0.025, 0.02), Color("7f9196"))
				k.box(Vector3(x, 0.95, 0.38), Vector3(0.44, 0.4, 0.03), GLASS)
				k.box(Vector3(x, 0.86, 0.46), Vector3(0.6, 0.06, 0.18), STONE)
				k.box(Vector3(x, 0.92, 0.54), Vector3(0.6, 0.14, 0.03), accent)
			k.box(Vector3(0, 0.62, 0.42), Vector3(1.6, 0.18, 0.12), accent)
			k.box(Vector3(0, 0.06, 0.38), Vector3(0.08, 1.65, 0.05), Color("d9cbb0"))
			k.box(Vector3(0, 1.71, -0.1), Vector3(1.65, 0.12, 1.05), accent)
			k.cyl(Vector3(0.4, 1.83, -0.2), 0.21, 0.34, Color("dd8f27"), 10)
			k.dome(Vector3(0.4, 2.17, -0.2), 0.21, Color("e8a545"), 0.4, false, 10)
			k.box(Vector3(-0.4, 1.83, -0.2), Vector3(0.36, 0.2, 0.3), Color("b9c2c4"))
			k.windows(Vector3(0, 0.75, -0.1), Vector3(1.55, 0.8, 0.95), 0, 1, GLASS, 2)
		_:
			# Gedung kantor: menara kaca, kebun atap, dan roket kecil.
			k.box(Vector3.ZERO, Vector3(1.75, 0.06, 1.35), Color("d9c9a3"))
			k.box(Vector3(-0.32, 0.06, -0.1), Vector3(0.95, 2.35, 0.95), soft)
			k.windows(Vector3(-0.32, 0.16, -0.1), Vector3(0.95, 2.2, 0.95), 3, 6, Color("e8f2ee"), 3)
			k.box(Vector3(-0.32, 2.41, -0.1), Vector3(1.05, 0.1, 1.05), WHITE)
			k.box(Vector3(0.48, 0.06, 0.0), Vector3(0.72, 1.3, 0.9), WHITE)
			k.windows(Vector3(0.48, 0.16, 0.0), Vector3(0.72, 1.15, 0.9), 2, 3, GLASS, 2)
			k.box(Vector3(0.48, 1.36, 0.0), Vector3(0.78, 0.08, 0.96), LEAF)
			k.tree(Vector3(0.5, 1.42, 0.05), 0.55)
			k.box(Vector3(-0.32, 0.52, 0.42), Vector3(0.6, 0.07, 0.26), accent)
			k.lathe(Vector3(-0.32, 2.51, -0.1), [Vector2(0.14, 0), Vector2(0.2, 0.25), Vector2(0.15, 0.5)], 8, WHITE)
			k.cone(Vector3(-0.32, 3.0, -0.1), 0.15, 0.28, accent, 8)
			for a in 3:
				k.at(Vector3(-0.32, 2.51, -0.1), a * TAU / 3)
				k.box(Vector3(0, 0, 0.2), Vector3(0.05, 0.24, 0.14), accent)
			k.home()
	return k.mesh(true)


## Alas emas untuk landmark yang sudah dibangun.
static func plinth(accent: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.box(Vector3.ZERO, Vector3(2.06, 0.1, 1.95), GOLD)
	k.box(Vector3(0, 0.1, 0), Vector3(1.94, 0.08, 1.83), accent.lightened(0.45))
	return k.mesh()


static func flag(color: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.cyl(Vector3.ZERO, 0.045, 1.9, WHITE, 6)
	k.dome(Vector3(0, 1.88, 0), 0.08, GOLD, 1.0, true, 6)
	for f in [-1.0, 1.0]:
		k.poly([Vector3(0.03, 1.85, 0), Vector3(0.45, 1.78, 0.08), Vector3(0.45, 1.36, 0.08), Vector3(0.03, 1.3, 0)], color, Vector3(0.2, 1.5, f * 2))
		k.poly([Vector3(0.45, 1.78, 0.08), Vector3(0.85, 1.72, -0.04), Vector3(0.68, 1.55, -0.02), Vector3(0.85, 1.36, -0.04), Vector3(0.45, 1.36, 0.08)], color.darkened(0.06), Vector3(0.6, 1.5, f * 2))
	return k.mesh()


# --- Bidak -----------------------------------------------------------------

const SKIN := Color("d9a074")
const HAIR := Color("33261f")

## Karakter kertas berkepala besar; baju dan alasnya memakai warna pemain.
static func token(id: int, color: Color, royal := false) -> ArrayMesh:
	var k := MeshKit.new()
	k.lathe(Vector3.ZERO, [Vector2(0.46, 0), Vector2(0.52, 0.045), Vector2(0.52, 0.1), Vector2(0.48, 0.14), Vector2(0, 0.14)], 24, color.darkened(0.32))
	k.cyl(Vector3(0, 0.10, 0), 0.5, 0.05, WHITE, 24)
	k.cyl(Vector3(0, 0.15, 0), 0.44, 0.02, color, 24)
	k.at(Vector3(0, 0.17, 0))
	var role: String = Characters.LIST[id].name
	var cloth := color.darkened(0.08)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.1, 0, 0), Vector3(0.14, 0.2, 0.18), DARK)
	k.cyl(Vector3(0, 0.17, 0), 0.25, 0.4, cloth, 9, 0.17)
	for s in [-1.0, 1.0]:
		k.cyl(Vector3(s * 0.25, 0.24, 0.04), 0.065, 0.26, cloth.darkened(0.12), 6)
		k.dome(Vector3(s * 0.25, 0.18, 0.05), 0.065, SKIN, 1.0, true, 6)
	# Kepala besar sedikit menengadah, supaya wajah terlihat dari kamera atas.
	var body := k.xf
	k.xf = body * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.55, 0)) * Transform3D(Basis(), Vector3(0, -0.55, 0))
	k.dome(Vector3(0, 0.52, 0), 0.33, SKIN, 0.92, true, 12)
	for s in [-1.0, 1.0]:
		k.dome(Vector3(s * 0.12, 0.76, 0.285), 0.045, HAIR, 1.3, true, 6)
		k.dome(Vector3(s * 0.2, 0.68, 0.235), 0.05, Color("e08a72"), 0.7, true, 6)
		k.dome(Vector3(s * 0.32, 0.76, 0), 0.06, SKIN, 1.0, true, 6)
	k.box(Vector3(0, 0.665, 0.305), Vector3(0.1, 0.025, 0.03), Color("9a4a3a"))
	k.dome(Vector3(0, 0.84, -0.03), 0.335, HAIR, 0.88, false, 12)
	if royal:
		var cloth_color: Color = [BRICK, PURPLE, LEAF, DARK, WHITE, RED][id]
		k.cyl(Vector3(0, 0.92, -0.04), 0.35, 0.14, cloth_color, 14, 0.32)
		k.cyl(Vector3(0, 0.92, -0.04), 0.36, 0.045, GOLD, 14)
		k.dome(Vector3(0, 1.04, -0.04), 0.32, cloth_color, 0.48, false, 12)
		for j in 3 + id % 3:
			var x := (j - (2 + id % 3) * 0.5) * 0.095
			k.cone(Vector3(x, 0.96, 0.255), 0.065, 0.23 - absf(x) * 0.55, GOLD, 6)
		k.dome(Vector3(0, 1, 0.32), 0.06, color, 1.0, true, 8)
		k.xf = body
		k.cyl(Vector3(0, 0.08, 0), 0.28, 0.22, cloth_color, 12, 0.22)
		k.cyl(Vector3(0, 0.29, 0), 0.25, 0.055, GOLD, 12)
		k.cyl(Vector3(0.36, 0.02, 0.15), 0.032, 0.71, WOOD, 6)
		k.dome(Vector3(0.36, 0.72, 0.15), 0.074, GOLD, 1.4, true, 8)
		return k.mesh()
	match role:
		"Mandor":
			k.dome(Vector3(0, 0.9, -0.04), 0.35, Color("f7eedd"), 0.85, false, 12)
			k.cyl(Vector3(0, 0.89, 0.0), 0.385, 0.045, Color("f7eedd"), 12)
			k.box(Vector3(0, 0.93, -0.04), Vector3(0.1, 0.29, 0.56), Color("e8803a"))
			k.xf = body
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.09, 0.2, 0.17), Vector3(0.06, 0.34, 0.08), Color("e8803a"))
			k.cyl(Vector3(0.36, 0.1, 0.2), 0.03, 0.5, WOOD, 5)
			k.box(Vector3(0.36, 0.56, 0.2), Vector3(0.12, 0.13, 0.28), Color("7d8790"))
		"Juragan":
			k.dome(Vector3(0, 1.06, -0.12), 0.15, HAIR, 1.0, true, 8)
			k.dome(Vector3(0.2, 1.0, 0.14), 0.08, RED, 0.8, true, 6)
			k.xf = body
			k.box(Vector3(0, 0.17, 0.19), Vector3(0.26, 0.32, 0.06), WHITE)
			k.box(Vector3(0, 0.3, 0.24), Vector3(0.12, 0.09, 0.02), GOLD)
			k.lathe(Vector3(0.36, 0.12, 0.22), [Vector2(0.11, 0), Vector2(0.2, 0.16), Vector2(0, 0.16)], 9, Color("b98a4a"))
			for j in 3:
				k.dome(Vector3(0.28 + 0.08 * j, 0.26, 0.18 + 0.07 * (j % 2)), 0.075, [RED, GOLD, LEAF][j], 1.0, true, 6)
		"Kurir":
			k.dome(Vector3(0, 0.88, -0.03), 0.365, color.darkened(0.12), 0.9, false, 12)
			k.box(Vector3(0, 0.93, 0.27), Vector3(0.4, 0.08, 0.16), DARK)
			k.box(Vector3(0, 0.94, -0.03), Vector3(0.1, 0.27, 0.6), WHITE)
			k.xf = body
			k.box(Vector3(0, 0.16, -0.32), Vector3(0.52, 0.52, 0.34), Color("c08a55"))
			k.box(Vector3(0, 0.16, -0.32), Vector3(0.1, 0.53, 0.35), WHITE)
		"Pelaut":
			k.cyl(Vector3(0, 1.0, -0.04), 0.29, 0.08, Color("2a6f97"), 12)
			k.cyl(Vector3(0, 1.08, -0.04), 0.32, 0.1, WHITE, 12, 0.37)
			k.box(Vector3(0, 1.0, 0.24), Vector3(0.1, 0.1, 0.05), GOLD)
			k.xf = body
			k.box(Vector3(0, 0.44, 0.13), Vector3(0.26, 0.08, 0.1), WHITE)
			for j in 10:
				k.at(Vector3(0, 0.4, 0), TAU * j / 10)
				k.box(Vector3(0, -0.03, 0.3), Vector3(0.2, 0.13, 0.13), WHITE if j % 2 else RED)
		"Pengacara":
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.12, 0.72, 0.33), Vector3(0.17, 0.13, 0.02), DARK)
				k.box(Vector3(s * 0.12, 0.735, 0.34), Vector3(0.12, 0.09, 0.02), Color("bfe3e6"))
			k.box(Vector3(0, 0.78, 0.33), Vector3(0.4, 0.03, 0.03), DARK)
			k.xf = body
			# Jubah hitam, dasi putih, dan timbangan.
			k.cyl(Vector3(0, 0.05, 0), 0.31, 0.5, DARK, 12, 0.19)
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.045, 0.26, 0.24), Vector3(0.07, 0.24, 0.04), WHITE)
			k.cyl(Vector3(0.42, 0.1, 0.16), 0.025, 0.62, GOLD, 6)
			k.box(Vector3(0.42, 0.68, 0.16), Vector3(0.4, 0.04, 0.04), GOLD)
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.42 + s * 0.18, 0.5, 0.16), Vector3(0.015, 0.19, 0.015), GOLD)
				k.cyl(Vector3(0.42 + s * 0.18, 0.47, 0.16), 0.07, 0.04, GOLD, 10, 0.1)
		"Makelar":
			k.cyl(Vector3(0, 0.96, -0.04), 0.31, 0.2, Color("2b2a33"), 12, 0.29)
			k.box(Vector3(0, 0.635, 0.32), Vector3(0.2, 0.035, 0.03), HAIR)
			k.xf = body
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.1, 0.19, 0.16), Vector3(0.12, 0.36, 0.09), DARK)
			k.box(Vector3(0, 0.24, 0.2), Vector3(0.06, 0.26, 0.04), RED)
			k.box(Vector3(0.38, 0.0, 0.1), Vector3(0.15, 0.28, 0.42), Color("8a5a34"))
			k.box(Vector3(0.38, 0.28, 0.1), Vector3(0.05, 0.05, 0.16), GOLD)
	k.home()
	return k.mesh()


## Orang yang berjalan. Kaki dan tangan diayun oleh paper.gdshader.
static func walker(shirt: Color) -> ArrayMesh:
	var k := MeshKit.new()
	for s in [-1.0, 1.0]:
		k.tag = MeshKit.AFLOAT
		k.box(Vector3(s * 0.052, 0, 0), Vector3(0.075, 0.2, 0.085), DARK)
		k.box(Vector3(s * 0.052, 0, 0.02), Vector3(0.08, 0.045, 0.13), Color("5a3a22"))
		k.tag = MeshKit.LEAFY
		k.cyl(Vector3(s * 0.125, 0.22, 0), 0.028, 0.19, shirt.darkened(0.14), 6)
		k.dome(Vector3(s * 0.125, 0.18, 0), 0.03, SKIN, 1.0, true, 5)
	k.tag = 0.0
	k.lathe(Vector3(0, 0.17, 0), [Vector2(0.1, 0), Vector2(0.115, 0.06), Vector2(0.105, 0.2), Vector2(0.05, 0.27), Vector2(0, 0.28)], 10, shirt)
	k.dome(Vector3(0, 0.42, 0), 0.105, SKIN, 1.0, true, 9)
	k.dome(Vector3(0, 0.53, -0.012), 0.112, HAIR, 0.95, false, 9)
	return k.mesh()


## Dadu: angka berlawanan berjumlah 7. Atas 1, depan 2, kanan 3.
static func die() -> ArrayMesh:
	var k := MeshKit.new()
	const H := 0.5
	const B := 0.4
	var faces := [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
	for f in 6:
		var n: Vector3 = faces[f]
		var u := Vector3.RIGHT if absf(n.x) < 0.5 else Vector3.UP
		var w := n.cross(u)
		k.poly([n * H + (u + w) * B, n * H + (u - w) * B, n * H - (u + w) * B, n * H + (w - u) * B], Color.WHITE, Vector3.ZERO)
		for pip: Vector2 in DiceIcon.PIPS[f + 1]:
			var c := n * (H + 0.004) + (u * pip.x + w * pip.y) * 0.22
			var ring := []
			for j in 9:
				ring.append(c + (u * cos(TAU * j / 9) + w * sin(TAU * j / 9)) * (0.13 if f == 0 else 0.085))
			k.poly(ring, RED if f == 0 else Color("4a3527"), Vector3.ZERO)
	# Tepi dan sudut yang ditumpulkan.
	for a in 3:
		for s in [-1.0, 1.0]:
			for t in [-1.0, 1.0]:
				var e := Vector3.ZERO
				e[a] = 1
				var p := Vector3.ZERO
				p[(a + 1) % 3] = s
				var q := Vector3.ZERO
				q[(a + 2) % 3] = t
				k.poly([p * H + q * B + e * B, p * H + q * B - e * B, p * B + q * H - e * B, p * B + q * H + e * B], Color("f0ebe2"), Vector3.ZERO)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				k.poly([Vector3(x * H, y * B, z * B), Vector3(x * B, y * H, z * B), Vector3(x * B, y * B, z * H)], Color("e6dfd2"), Vector3.ZERO)
	return k.mesh()


## Gelas kocok dadu bergaya kayu dengan cincin kuningan.
static func dice_cup() -> ArrayMesh:
	var k := MeshKit.new()
	k.lathe(Vector3.ZERO, [
		Vector2(0.0, 0.0), Vector2(0.56, 0.0), Vector2(0.62, 0.16),
		Vector2(0.76, 1.52), Vector2(0.82, 1.72), Vector2(0.7, 1.72),
		Vector2(0.56, 0.2), Vector2(0.0, 0.2),
	], 14, Color("9c6336"))
	k.cyl(Vector3(0, 0.18, 0), 0.65, 0.1, GOLD, 14)
	k.cyl(Vector3(0, 1.54, 0), 0.81, 0.11, GOLD, 14)
	return k.mesh()


## Orientasi agar angka v menghadap ke atas.
static func die_basis(v: int) -> Basis:
	match v:
		2: return Basis(Vector3.RIGHT, -PI / 2)
		3: return Basis(Vector3.BACK, PI / 2)
		4: return Basis(Vector3.BACK, -PI / 2)
		5: return Basis(Vector3.RIGHT, PI / 2)
		6: return Basis(Vector3.RIGHT, PI)
	return Basis.IDENTITY
