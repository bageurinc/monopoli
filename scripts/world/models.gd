class_name Models
extends RefCounted
## Semua model game, dibuat dari bentuk dasar. Depan bangunan menghadap +z (jalan).

const WHITE := Color("fbf6ec")
const STONE := Color("cfc8ba")
const GOLD := Color("ffc93c")
const RED := Color("e4533c")
const BRICK := Color("c9693f")
const WOOD := Color("9a6238")
const DARK := Color("3c4a63")
const GLASS := Color("7fd4f5")
const LEAF := Color("5cb544")
const PURPLE := Color("a45fd6")


## Landmark khas tiap petak, muat di lahan sekitar 1,9 x 1,7.
static func landmark(i: int) -> ArrayMesh:
	var k := MeshKit.new()
	match i:
		0: _gapura(k)
		1: _malang(k)
		3: _lampung(k)
		4: _merauke(k)
		5: _kabel_laut(k)
		6: _ruang_server(k)
		7: _yogyakarta(k)
		8: _padang(k)
		10: _kupang(k)
		11: _cloud(k)
		12: _denpasar(k)
		13: _manado(k)
		15: _labuan_bajo(k)
		16: _kopi_darat(k)
		17: _semarang(k)
		18: _medan(k)
		19: _satelit(k)
		20: _banjarmasin(k)
		22: _kena_retas(k)
		23: _surabaya(k)
		24: _makassar(k)
		26: _balikpapan(k)
		27: _menara(k)
		28: _bandung(k)
		30: _jakarta(k)
		31: _nusantara(k)
		2, 14, 25: _balai(k)
		_: _lab(k)
	return k.mesh()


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
	k.cyl(Vector3(0, 0.1, 0), 0.72, 0.09, Color("49c6e8"), 12)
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


static func _kabel_laut(k: MeshKit) -> void:
	k.box(Vector3(0, 0, -0.35), Vector3(1.6, 0.8, 0.8), Color("5b7fb8"))
	k.windows(Vector3(0, 0.1, -0.35), Vector3(1.6, 0.6, 0.8), 4, 1, GLASS)
	k.box(Vector3(0, 0.8, -0.35), Vector3(1.7, 0.1, 0.9), WHITE)
	# Gulungan kabel raksasa.
	for x in [-0.42, 0.42]:
		for j in 10:
			var a := TAU * j / 10
			var b := TAU * (j + 1) / 10
			var c := Vector3(x, 0.5, 0.42)
			k.poly([c, c + Vector3(0, sin(a), cos(a)) * 0.48, c + Vector3(0, sin(b), cos(b)) * 0.48], GOLD, Vector3(0, 0.5, 0.42))
			k.poly([c, c + Vector3(0, sin(a), cos(a)) * 0.48, c + Vector3(0, sin(b), cos(b)) * 0.48], GOLD, Vector3(x * 3, 0.5, 0.42))
	for j in 10:
		var a := TAU * j / 10
		var b := TAU * (j + 1) / 10
		var c := Vector3(0, 0.5, 0.42)
		var u := Vector3(0, sin(a), cos(a)) * 0.38
		var w := Vector3(0, sin(b), cos(b)) * 0.38
		k.poly([c + u - Vector3(0.42, 0, 0), c + w - Vector3(0.42, 0, 0), c + w + Vector3(0.42, 0, 0), c + u + Vector3(0.42, 0, 0)], DARK if j % 2 else Color("55678a"), c)


static func _ruang_server(k: MeshKit) -> void:
	k.box(Vector3.ZERO, Vector3(3.0, 0.2, 2.4), Color("9aa7b5"))
	for r in 3:
		var x := (r - 1) * 0.95
		k.box(Vector3(x, 0.2, -0.3), Vector3(0.75, 1.9 + (0.5 if r == 1 else 0.0), 1.1), Color("34415c"))
		for j in 6 + (2 if r == 1 else 0):
			k.box(Vector3(x, 0.4 + j * 0.27, 0.26), Vector3(0.6, 0.15, 0.04), Color("55678a"))
			k.box(Vector3(x + 0.2, 0.44 + j * 0.27, 0.29), Vector3(0.08, 0.07, 0.04), Color("7dff8a") if (j + r) % 3 else RED)
	k.cyl(Vector3(-1.1, 0.2, 0.85), 0.22, 0.4, GLASS, 8)
	k.cyl(Vector3(1.1, 0.2, 0.85), 0.22, 0.4, GLASS, 8)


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


static func _cloud(k: MeshKit) -> void:
	k.box(Vector3.ZERO, Vector3(1.4, 1.0, 1.0), Color("8f7ae0"))
	k.windows(Vector3(0, 0.05, 0), Vector3(1.4, 0.95, 1.0), 4, 2, Color("e6defc"))
	k.box(Vector3(0, 1.0, 0), Vector3(1.5, 0.1, 1.1), WHITE)
	k.cyl(Vector3(0, 1.1, 0), 0.06, 0.25, DARK, 5)
	k.dome(Vector3(0, 1.3, 0), 0.38, Color.WHITE, 0.8, true, 9)
	k.dome(Vector3(-0.4, 1.3, 0.05), 0.27, Color.WHITE, 0.8, true, 8)
	k.dome(Vector3(0.42, 1.3, 0.05), 0.29, Color("eef6ff"), 0.8, true, 8)


static func _denpasar(k: MeshKit) -> void:
	# Candi bentar dan meru.
	for s in [-1.0, 1.0]:
		for j in 5:
			var w := 0.55 - j * 0.09
			k.box(Vector3(s * (0.2 + w / 2) - 0.35, j * 0.27, 0.4), Vector3(w, 0.28, 0.42 - j * 0.05), Color("d2683c") if j % 2 else Color("b9b3a6"))
	k.box(Vector3(0.55, 0, -0.4), Vector3(0.7, 0.35, 0.7), STONE)
	for j in 4:
		var w := 0.85 - j * 0.16
		k.box(Vector3(0.55, 0.35 + j * 0.34, -0.4), Vector3(w * 0.45, 0.2, w * 0.45), RED)
		k.hip(Vector3(0.55, 0.5 + j * 0.34, -0.4), Vector3(w, 0.24, w), Color("4d4038"), 0.4)
	k.cone(Vector3(0.55, 1.75, -0.4), 0.05, 0.2, GOLD, 5)
	k.palm(Vector3(-0.75, 0, -0.5), 1.0)


static func _manado(k: MeshKit) -> void:
	# Jembatan kabel di atas teluk.
	k.box(Vector3(0, 0, 0), Vector3(1.9, 0.08, 1.0), Color("49c6e8"))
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


static func _ship(k: MeshKit, p: Vector3, s: float, hull: Color, sail: Color) -> void:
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
	k.home()


static func _labuan_bajo(k: MeshKit) -> void:
	k.box(Vector3(0, 0, 0.1), Vector3(1.9, 0.07, 1.3), Color("49c6e8"))
	_ship(k, Vector3(-0.1, 0.05, 0.25), 1.0, Color("7a4527"), WHITE)
	k.lathe(Vector3(0.45, 0, -0.55), [Vector2(0.55, 0), Vector2(0.35, 0.45), Vector2(0, 0.75)], 6, Color("8fc95a"))
	k.lathe(Vector3(-0.4, 0, -0.6), [Vector2(0.45, 0), Vector2(0.2, 0.4), Vector2(0, 0.5)], 6, Color("7dbb4c"))


static func _kopi_darat(k: MeshKit) -> void:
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


static func _dish(k: MeshKit, p: Vector3, r: float) -> void:
	k.at(p)
	k.xf.basis = Basis(Vector3(1, 0, 0.35).normalized(), 0.75)
	k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(r * 0.6, r * 0.12), Vector2(r, r * 0.4)], 12, Color("d5dde6"))
	k.lathe(Vector3(0, 0.03, 0), [Vector2(r, r * 0.4), Vector2(r * 0.6, r * 0.14), Vector2(0, 0.02)], 12, WHITE)
	# Sisi dalam piringan menghadap ke atas.
	for j in 12:
		var a := TAU * j / 12
		var b := TAU * (j + 1) / 12
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		k.poly([Vector3(0, 0.03, 0), da * r + Vector3(0, r * 0.4, 0), db * r + Vector3(0, r * 0.4, 0)], WHITE, Vector3(0, -5, 0))
	k.cyl(Vector3(0, 0.0, 0), 0.025, r * 0.8, RED, 5)
	k.dome(Vector3(0, r * 0.75, 0), 0.07, RED, 1.0, true, 6)
	k.home()


static func _satelit(k: MeshKit) -> void:
	k.box(Vector3(0, 0, -0.1), Vector3(1.5, 0.5, 1.0), Color("7b8fb5"))
	k.windows(Vector3(0, 0, -0.1), Vector3(1.5, 0.5, 1.0), 4, 1, GLASS)
	k.box(Vector3(0, 0.5, -0.1), Vector3(1.6, 0.08, 1.1), WHITE)
	k.cyl(Vector3(0, 0.55, -0.1), 0.16, 0.5, DARK, 6, 0.09)
	_dish(k, Vector3(0, 1.05, -0.1), 0.72)
	_dish(k, Vector3(-0.72, 0.62, 0.3), 0.26)


static func _banjarmasin(k: MeshKit) -> void:
	# Rumah Banjar beratap tinggi dan pasar terapung.
	k.box(Vector3(0, 0, 0.55), Vector3(1.9, 0.07, 0.65), Color("49c6e8"))
	k.box(Vector3(0, 0.18, -0.3), Vector3(1.5, 0.4, 0.75), Color("e0a75a"))
	k.windows(Vector3(0, 0.18, -0.3), Vector3(1.5, 0.4, 0.75), 5, 1, WOOD)
	k.hip(Vector3(0, 0.58, -0.3), Vector3(1.75, 0.22, 0.95), Color("7b4a2e"), 0.6)
	k.gable(Vector3(0, 0.62, -0.3), Vector3(0.6, 0.95, 0.75), Color("8f5836"), Color("e0a75a"))
	for d: Array in [[-0.45, RED], [0.45, GOLD]]:
		k.hip(Vector3(d[0], 0.04, 0.6), Vector3(0.62, 0.14, 0.26), WOOD, 1.15)
		for j in 3:
			k.dome(Vector3(d[0] - 0.16 + j * 0.13, 0.16, 0.6), 0.075, [LEAF, d[1], Color("f28a30")][j], 1.0, true, 5)
		k.person(Vector3(d[0] + 0.24, 0.1, 0.6), d[1], 0.8)


static func _kena_retas(k: MeshKit) -> void:
	# Menara gelap dengan serangga digital.
	k.box(Vector3.ZERO, Vector3(2.6, 0.25, 2.0), Color("4a3a66"))
	k.box(Vector3(0, 0.25, -0.35), Vector3(1.5, 1.9, 1.0), Color("3a2d54"))
	k.windows(Vector3(0, 0.3, -0.35), Vector3(1.5, 1.8, 1.0), 4, 5, Color("9b4dff"))
	k.box(Vector3(0, 0.5, 0.17), Vector3(1.0, 0.7, 0.08), Color("ff5470"))
	k.dome(Vector3(0, 2.15, -0.35), 0.55, RED, 0.7, false, 10)
	k.dome(Vector3(0, 2.2, 0.22), 0.24, Color("2a2140"), 0.9, true, 8)
	for s in [-1.0, 1.0]:
		k.dome(Vector3(s * 0.1, 2.42, 0.42), 0.06, WHITE, 1.0, true, 6)
		for j in 3:
			k.box(Vector3(s * 0.68, 2.15, -0.7 + j * 0.35), Vector3(0.35, 0.07, 0.07), Color("2a2140"))
	for s in [-1.0, 1.0]:
		k.cone(Vector3(s * 1.05, 0.25, 0.6), 0.2, 0.55, Color("ff9a2e"), 6)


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
	# Masjid berkubah banyak di tepi laut dan kapal pinisi.
	k.box(Vector3(-0.3, 0, -0.3), Vector3(1.2, 0.3, 0.95), WHITE)
	k.windows(Vector3(-0.3, 0, -0.3), Vector3(1.2, 0.3, 0.95), 6, 1, Color("2f9c8f"), 4)
	var domes := [[0.0, 0.0, 0.34], [-0.36, 0.0, 0.22], [0.36, 0.0, 0.22], [0.0, 0.3, 0.2], [-0.34, 0.32, 0.15], [0.34, 0.32, 0.15], [0.0, -0.3, 0.2]]
	for j in domes.size():
		var d: Array = domes[j]
		var p := Vector3(-0.3 + d[0], 0.3, -0.3 + d[1])
		k.dome(p, d[2], [Color("f07a3a"), GOLD, Color("ff9d4d")][j % 3], 1.15, false, 9)
		k.cone(p + Vector3(0, d[2] * 1.1, 0), 0.03, 0.16, GOLD, 5)
	k.cyl(Vector3(-0.85, 0, 0.2), 0.08, 1.2, WHITE, 6)
	k.cone(Vector3(-0.85, 1.2, 0.2), 0.12, 0.3, Color("f07a3a"), 6)
	k.box(Vector3(0.1, 0, 0.62), Vector3(1.7, 0.06, 0.5), Color("49c6e8"))
	_ship(k, Vector3(0.4, 0.04, 0.6), 0.75, Color("8c3f28"), Color("fff3d6"))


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


static func _menara(k: MeshKit) -> void:
	k.box(Vector3.ZERO, Vector3(1.0, 0.12, 1.0), STONE)
	for j in 7:
		var w := 0.6 - j * 0.07
		var col := RED if j % 2 == 0 else WHITE
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				k.box(Vector3(x * w / 2, 0.12 + j * 0.34, z * w / 2), Vector3(0.07, 0.35, 0.07), col)
		for z in [-1.0, 1.0]:
			k.box(Vector3(0, 0.42 + j * 0.34, z * w / 2), Vector3(w, 0.05, 0.05), col)
			k.box(Vector3(z * w / 2, 0.42 + j * 0.34, 0), Vector3(0.05, 0.05, w), col)
	k.cyl(Vector3(0, 2.45, 0), 0.03, 0.5, DARK, 5)
	k.dome(Vector3(0, 2.92, 0), 0.07, RED, 1.0, true, 6)
	for a in 3:
		k.at(Vector3(0, 1.95, 0), a * TAU / 3)
		k.box(Vector3(0, 0, 0.3), Vector3(0.18, 0.42, 0.07), WHITE)
	k.home()
	k.box(Vector3(0.65, 0, 0.35), Vector3(0.45, 0.45, 0.45), Color("5b7fb8"))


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


static func _lab(k: MeshKit) -> void:
	# Laboratorium dengan bohlam raksasa.
	k.box(Vector3(0, 0, -0.1), Vector3(1.5, 0.55, 1.0), Color("4fb3e8"))
	k.windows(Vector3(0, 0, -0.1), Vector3(1.5, 0.55, 1.0), 4, 1, WHITE)
	k.box(Vector3(0, 0.55, -0.1), Vector3(1.6, 0.09, 1.1), WHITE)
	k.cyl(Vector3(0, 0.64, -0.1), 0.2, 0.28, Color("8896a8"), 9)
	k.cyl(Vector3(0, 0.72, -0.1), 0.22, 0.06, DARK, 9)
	k.lathe(Vector3(0, 0.9, -0.1), [Vector2(0.18, 0), Vector2(0.42, 0.42), Vector2(0.4, 0.68), Vector2(0.24, 0.88), Vector2(0, 0.96)], 10, Color("ffdf5e"))


# --- Bangunan rintisan -----------------------------------------------------

## Tingkat 0 (lahan) sampai 4 (Unicorn), warna mengikuti kluster.
static func startup(level: int, accent: Color) -> ArrayMesh:
	var k := MeshKit.new()
	var soft := accent.lightened(0.25)
	match level:
		0:
			k.box(Vector3.ZERO, Vector3(1.75, 0.06, 1.25), Color("b7d777"))
			k.box(Vector3(-0.45, 0.06, 0.25), Vector3(0.05, 0.4, 0.05), WOOD)
			k.box(Vector3(-0.45, 0.35, 0.28), Vector3(0.5, 0.3, 0.05), soft)
			k.tree(Vector3(0.5, 0.05, -0.2), 0.75)
			k.rock(Vector3(0.1, 0.05, 0.3), 0.4)
		1:
			k.box(Vector3.ZERO, Vector3(1.5, 0.7, 1.0), WHITE)
			k.box(Vector3(-0.2, 0, 0.5), Vector3(0.85, 0.5, 0.05), soft)
			for j in 3:
				k.box(Vector3(-0.2, 0.12 + j * 0.14, 0.53), Vector3(0.85, 0.03, 0.03), accent)
			k.gable(Vector3(0, 0.7, 0), Vector3(1.7, 0.45, 1.25), accent, WHITE)
			k.box(Vector3(0.5, 0.95, -0.2), Vector3(0.16, 0.35, 0.16), BRICK)
		2:
			k.box(Vector3.ZERO, Vector3(1.45, 1.6, 1.0), WHITE)
			k.windows(Vector3(0, 0.1, 0), Vector3(1.45, 1.5, 1.0), 4, 4, GLASS, 3)
			k.box(Vector3(0, 1.6, 0), Vector3(1.6, 0.14, 1.15), accent)
			k.box(Vector3(0, 0.38, 0.55), Vector3(0.7, 0.08, 0.3), accent)
			k.box(Vector3(0.35, 1.74, -0.15), Vector3(0.4, 0.25, 0.35), Color("a9b6c4"))
			k.cyl(Vector3(-0.4, 1.74, 0), 0.03, 0.55, DARK, 5)
		3:
			k.box(Vector3(-0.35, 0, 0), Vector3(0.95, 2.5, 1.0), soft)
			k.windows(Vector3(-0.35, 0.1, 0), Vector3(0.95, 2.4, 1.0), 3, 6, WHITE, 3)
			k.box(Vector3(-0.35, 2.5, 0), Vector3(1.05, 0.12, 1.1), WHITE)
			k.dome(Vector3(-0.35, 2.62, 0), 0.32, GLASS, 0.9, false, 10)
			k.box(Vector3(0.5, 0, 0.05), Vector3(0.8, 1.5, 0.95), WHITE)
			k.windows(Vector3(0.5, 0.1, 0.05), Vector3(0.8, 1.4, 0.95), 2, 4, GLASS, 3)
			k.box(Vector3(0.5, 1.5, 0.05), Vector3(0.86, 0.1, 1.0), LEAF)
			k.tree(Vector3(0.55, 1.58, 0.1), 0.6)
		4:
			for j in 5:
				var w := 1.35 - j * 0.14
				k.box(Vector3(0, j * 0.75, 0), Vector3(w, 0.75, w * 0.78), Color("63c3f0") if j % 2 else Color("4fb0e4"))
				for r in 3:
					k.box(Vector3(0, j * 0.75 + r * 0.25, 0), Vector3(w + 0.05, 0.05, w * 0.78 + 0.05), Color("dff5ff"))
				k.box(Vector3(0, j * 0.75 + 0.69, 0), Vector3(w + 0.1, 0.07, w * 0.78 + 0.1), accent)
			# Kepala unicorn: surai warna-warni dan tanduk emas.
			k.dome(Vector3(0, 3.74, 0), 0.34, WHITE, 1.0, true, 9)
			k.box(Vector3(0, 3.85, 0.3), Vector3(0.3, 0.26, 0.3), WHITE)
			for s in [-1.0, 1.0]:
				k.cone(Vector3(s * 0.17, 4.3, -0.05), 0.08, 0.2, WHITE, 5)
				k.dome(Vector3(s * 0.2, 4.1, 0.26), 0.045, DARK, 1.0, true, 5)
			for j in 4:
				k.dome(Vector3(0, 3.62 + j * 0.2, -0.3 + j * 0.05), 0.15, [PURPLE, Color("4fb3e8"), Color("f58fb6"), GOLD][j], 1.0, true, 6)
			k.cone(Vector3(0, 4.38, 0.1), 0.09, 0.65, GOLD, 7)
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

static func token(kind: int, color: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.cyl(Vector3.ZERO, 0.52, 0.1, WHITE, 16)
	k.cyl(Vector3(0, 0.1, 0), 0.44, 0.07, color, 16)
	k.at(Vector3(0, 0.17, 0))
	match kind:
		0:  # Roket
			k.lathe(Vector3(0, 0.2, 0), [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.3, 0.35), Vector2(0.26, 0.75), Vector2(0.12, 1.05)], 10, WHITE)
			k.lathe(Vector3(0, 1.0, 0), [Vector2(0.21, -0.1), Vector2(0.12, 0.1), Vector2(0, 0.3)], 10, color)
			for a in 4:
				k.at(Vector3(0, 0.17, 0), a * PI / 2)
				k.box(Vector3(0, 0.02, 0.32), Vector3(0.08, 0.42, 0.22), color)
			k.at(Vector3(0, 0.17, 0))
			k.dome(Vector3(0, 0.62, 0.2), 0.12, GLASS, 1.0, true, 8)
			k.cone(Vector3(0, 0.0, 0), 0.15, 0.22, Color("ff9a2e"), 7)
		1:  # Robot
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.15, 0, 0), Vector3(0.16, 0.2, 0.22), DARK)
				k.box(Vector3(s * 0.37, 0.3, 0), Vector3(0.12, 0.32, 0.18), color.darkened(0.15))
				k.dome(Vector3(s * 0.14, 0.86, 0.23), 0.075, DARK, 1.0, true, 7)
			k.box(Vector3(0, 0.18, 0), Vector3(0.6, 0.5, 0.4), color)
			k.box(Vector3(0, 0.32, 0.2), Vector3(0.3, 0.2, 0.04), WHITE)
			k.box(Vector3(0, 0.72, 0), Vector3(0.66, 0.44, 0.46), WHITE)
			k.cyl(Vector3(0, 1.16, 0), 0.03, 0.16, DARK, 5)
			k.dome(Vector3(0, 1.3, 0), 0.075, RED, 1.0, true, 6)
		2:  # Bajaj
			for p: Vector3 in [Vector3(0, 0, 0.32), Vector3(-0.27, 0, -0.25), Vector3(0.27, 0, -0.25)]:
				k.box(p, Vector3(0.12, 0.22, 0.24), DARK)
			k.box(Vector3(0, 0.12, -0.08), Vector3(0.74, 0.32, 0.78), color)
			k.box(Vector3(0, 0.24, -0.08), Vector3(0.76, 0.07, 0.8), WHITE)
			k.box(Vector3(0, 0.12, 0.38), Vector3(0.42, 0.26, 0.2), color)
			k.box(Vector3(0, 0.44, -0.1), Vector3(0.62, 0.32, 0.66), DARK)
			k.box(Vector3(0, 0.48, 0.24), Vector3(0.54, 0.24, 0.03), GLASS)
			k.hip(Vector3(0, 0.76, -0.08), Vector3(0.82, 0.2, 0.9), color.darkened(0.12), 0.75)
			k.dome(Vector3(0, 0.26, 0.45), 0.08, Color("fff1a8"), 1.0, true, 7)
		_:  # Gelas kopi
			k.lathe(Vector3.ZERO, [Vector2(0.24, 0), Vector2(0.34, 0.75), Vector2(0, 0.75)], 12, WHITE)
			k.lathe(Vector3(0, 0.2, 0), [Vector2(0.285, 0), Vector2(0.33, 0.32)], 12, color)
			k.cyl(Vector3(0, 0.75, 0), 0.38, 0.1, Color("7a4527"), 12)
			k.cyl(Vector3(0, 0.85, 0), 0.32, 0.07, Color("8f5836"), 12)
			k.cyl(Vector3(0.12, 0.85, 0), 0.035, 0.45, RED, 6)
			for s in [-1.0, 1.0]:
				k.dome(Vector3(s * 0.1, 0.52, 0.29), 0.045, DARK, 1.0, true, 6)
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


## Orientasi agar angka v menghadap ke atas.
static func die_basis(v: int) -> Basis:
	match v:
		2: return Basis(Vector3.RIGHT, -PI / 2)
		3: return Basis(Vector3.BACK, PI / 2)
		4: return Basis(Vector3.BACK, -PI / 2)
		5: return Basis(Vector3.RIGHT, PI / 2)
		6: return Basis(Vector3.RIGHT, PI)
	return Basis.IDENTITY
