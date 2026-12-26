extends RefCounted
## Miniatur tematik, bukan rekonstruksi skala bangunan bersejarah.
const GOLD := Color("f6bc44")
const TEAK := Color("75391f")
const IVORY := Color("ffedbf")
const JADE := Color("14675b")
const TILE := Color("b13920")
const ROCK := Color("656059")
const BANNERS := [Color("db4532"), Color("20898a"), Color("f7ae27"), Color("784898")]
const GATES := ["Mulai", "Kurungan", "Balai Istirahat", "Masuk Kurungan"]


static func _roof(k: MeshKit, base: Vector3, width: float, depth: float, tiers: int, color: Color) -> void:
	for j in tiers:
		var w := width * pow(0.72, j)
		var d := depth * pow(0.72, j)
		var h := d * 0.36
		k.hip(base, Vector3(w, h, d), color, 0.22)
		k.box(base, Vector3(w, h * 0.12, d), GOLD)
		for x in [-1, 1]:
			for z in [-1, 1]:
				k.cone(base + Vector3(x * w * 0.48, 0, z * d * 0.48), w * 0.036, h * 0.47, GOLD, 5)
		base.y += h * (0.94 if j == tiers - 1 else 0.65)
	k.lathe(base, [Vector2(0.08, 0), Vector2(0.105, 0.085), Vector2(0, 0.38)], 8, GOLD)


static func _hall(k: MeshKit, wall: Color, roof: Color, tiers: int, stilt := false) -> void:
	var y := 0.32 if stilt else 0.1
	k.box(Vector3.ZERO, Vector3(1.62, 0.1, 1.24), TEAK)
	for x in [-0.66, -0.23, 0.23, 0.66]:
		for z in [-0.5, 0.5]:
			k.box(Vector3(x, 0.08, z), Vector3(0.09, y + 0.53, 0.09), TEAK)
			k.box(Vector3(x, y + 0.43, z), Vector3(0.12, 0.08, 0.12), GOLD)
	k.box(Vector3(0, y, 0), Vector3(1.54, 0.085, 1.13), GOLD)
	k.box(Vector3(0, y + 0.08, -0.06), Vector3(1.33, 0.49, 0.9), wall)
	k.windows(Vector3(0, y + 0.16, -0.06), Vector3(1.33, 0.32, 0.9), 3, 1, TEAK)
	for j in 3:
		k.box(Vector3(0, 0, 0.72 - j * 0.1), Vector3(0.39, (y + 0.09) * (j + 1) / 3, 0.13), IVORY)
	if tiers:
		_roof(k, Vector3.UP * (y + 0.56), 1.81, 1.44, tiers, roof)
	else:
		k.gable(Vector3.UP * (y + 0.56), Vector3(1.8, 0.63, 1.42), roof, wall)


static func _candi(k: MeshKit, p: Vector3, stone: Color, tiers: int) -> void:
	for j in tiers:
		var w := 1.33 - j * 0.19
		k.box(p, Vector3(w, 0.09, w), stone.lightened(0.17))
		k.box(p + Vector3.UP * 0.09, Vector3(w - 0.13, 0.24, w - 0.13), stone)
		k.box(p + Vector3(0, 0.09, w * 0.5 - 0.06), Vector3(w * 0.23, 0.21, 0.05), stone.darkened(0.52))
		p.y += 0.33
	k.cone(p, 0.25, 0.42, GOLD, 4)


static func _gate(k: MeshKit, region: int) -> void:
	var stone: Color = [IVORY, TILE, TEAK, ROCK][region]
	for x in [-1, 1]:
		var p := Vector3(x * 0.88, 0, 0)
		k.box(p, Vector3(0.66, 1.68, 0.88), stone)
		for j in 4:
			k.box(p + Vector3.UP * j * 0.48, Vector3(0.78, 0.11, 1.04), GOLD if j == 3 else stone.lightened(0.18))
		k.box(p + Vector3(0, 0.34, 0.46), Vector3(0.38, 1, 0.05), BANNERS[region])
		k.dome(p + Vector3(0, 1.02, 0.51), 0.12, GOLD, 1, true, 8)
		_roof(k, p + Vector3.UP * 1.66, 0.95, 1.12, 2, BANNERS[region])
	k.box(Vector3.UP * 1.31, Vector3(1.26, 0.33, 0.58), TEAK)
	_roof(k, Vector3.UP * 1.62, 1.65, 1.3, 1, BANNERS[region])


static func landmark(title: String) -> ArrayMesh:
	var k := MeshKit.new()
	k.coarse = true
	match title:
		"Mulai", "Kurungan", "Balai Istirahat", "Masuk Kurungan":
			_gate(k, GATES.find(title))
		"Aceh":
			for j in 3:
				k.cyl(Vector3.UP * j * 0.26, 0.82 - j * 0.15, 0.27, IVORY, 10)
				for n in 8:
					k.dome(Vector3.BACK.rotated(Vector3.UP, n * PI / 4) * (0.74 - j * 0.15) + Vector3.UP * (j + 1) * 0.26, 0.13, IVORY, 1.7)
			k.cone(Vector3.UP * 0.78, 0.26, 0.76, IVORY)
		"Samudra Pasai", "Pelabuhan", "Dermaga Sungai":
			k.box(Vector3.ZERO, Vector3(1.9, 0.1, 1.6), MeshKit.SEA)
			k.box(Vector3(0, 0.12, 0.62), Vector3(1.85, 0.12, 0.3), TEAK)
			Models._ship(k, Vector3(-0.12, 0.13, -0.13), 1.06, TEAK, GOLD if title == "Samudra Pasai" else IVORY)
		"Siak":
			_hall(k, IVORY, TILE, 1)
			for x in [-0.68, 0.68]:
				k.cyl(Vector3(x, 0, 0.42), 0.19, 0.86, IVORY)
				k.dome(Vector3(x, 0.86, 0.42), 0.21, ROCK, 1.45)
		"Pagaruyung":
			_hall(k, GOLD, TEAK, 0, true)
			k.gonjong(Vector3.UP * 0.9, 1.94, 1.52, 0.69, 0.56, ROCK)
		"Sriwijaya":
			k.cyl(Vector3.ZERO, 0.8, 0.23, TILE, 8)
			k.cyl(Vector3.UP * 0.23, 0.59, 0.45, TILE, 12)
			k.dome(Vector3.UP * 0.68, 0.6, IVORY)
			k.cone(Vector3.UP * 1.2, 0.16, 0.58, GOLD)
		"Sunda", "Kutai Martadipura":
			k.cyl(Vector3.ZERO, 0.84, 0.17, ROCK)
			for x in [-1, 0, 1]:
				var h := 1.4 - absf(x) * 0.56
				k.lathe(Vector3(x * 0.47, 0.16, 0), [Vector2(0.26, 0), Vector2(0.2, h), Vector2(0, h + 0.12)], 6, ROCK if title == "Sunda" else Color("b68d65"))
				for j in 4:
					k.box(Vector3(x * 0.47, h - j * 0.095, 0.2), Vector3(0.21, 0.026, 0.03), GOLD)
		"Banten":
			_hall(k, IVORY, JADE, 2)
			k.cyl(Vector3(0.69, 0, 0.57), 0.2, 1.65, IVORY, 8, 0.14)
			k.cone(Vector3(0.69, 1.65, 0.57), 0.25, 0.48, ROCK)
		"Demak": _hall(k, IVORY, TEAK, 3)
		"Mataram Islam": _hall(k, GOLD, JADE, 2)
		"Kediri": _candi(k, Vector3.ZERO, Color("91816d"), 3)
		"Singhasari": _candi(k, Vector3.ZERO, ROCK, 5)
		"Majapahit":
			for x in [-0.46, 0.46]:
				k.at(Vector3(x, 0, 0), 0, 0.55)
				_candi(k, Vector3.ZERO, TILE, 4)
			k.home()
			_candi(k, Vector3.UP * 0.8, TILE, 4)
		"Banjar": _hall(k, JADE, TEAK, 3, true)
		"Pontianak": _hall(k, GOLD, JADE, 1, true)
		"Sambas": _hall(k, IVORY, JADE, 0, true)
		"Bulungan": _hall(k, GOLD, TILE, 0, true)
		"Gowa": _hall(k, TEAK, TILE, 0, true)
		"Bone": _hall(k, TEAK, JADE, 0, true)
		"Buton":
			for j in 8:
				var p := Vector3.BACK.rotated(Vector3.UP, j * PI / 4) * 0.76
				k.at(p, j * PI / 4)
				k.box(Vector3.ZERO, Vector3(0.65, 0.57, 0.22), ROCK)
				k.box(Vector3.UP * 0.57, Vector3(0.3, 0.15, 0.25), ROCK)
			k.at(Vector3.ZERO, 0, 0.65)
			_hall(k, IVORY, TILE, 2)
		"Bima": _hall(k, IVORY, TILE, 0)
		"Ternate": _hall(k, IVORY, ROCK, 2, true)
		"Tidore": _hall(k, IVORY, TILE, 2, true)
		"Bacan": _hall(k, GOLD, ROCK, 1)
		"Pos Kuda": _hall(k, TEAK, GOLD, 0)
		"Pajak":
			_hall(k, TILE, ROCK, 1)
			for j in 3:
				var h := 0.19 + j * 0.13
				k.cyl(Vector3(0.22 + j * 0.24, 0, 0.64), 0.16, h, GOLD, 10)
				k.cyl(Vector3(0.22 + j * 0.24, h, 0.64), 0.13, 0.02, IVORY, 10)
		"Gotong Royong":
			_hall(k, TEAK, JADE, 0, true)
			for x in [-0.62, 0.62]:
				k.cyl(Vector3(x, 0, 0.62), 0.21, 0.41, TILE, 9, 0.28)
				k.dome(Vector3(x, 0.41, 0.62), 0.27, GOLD, 0.52)
		"Kejutan":
			k.cyl(Vector3.ZERO, 0.95, 0.13, ROCK, 12)
			k.box(Vector3.UP * 0.13, Vector3(1.46, 0.65, 0.94), TEAK)
			k.box(Vector3.UP * 0.78, Vector3(1.5, 0.07, 0.98), GOLD)
			k.hip(Vector3.UP * 0.85, Vector3(1.5, 0.32, 0.98), TILE, 0.66)
			for x in [-0.52, 0.52]:
				k.box(Vector3(x, 0.13, 0), Vector3(0.1, 0.68, 0.98), GOLD)
			k.box(Vector3(0, 0.55, 0.51), Vector3(0.34, 0.36, 0.08), GOLD)
			k.dome(Vector3(0, 0.73, 0.55), 0.1, JADE)
		_: return Models.landmark(title)
	return k.mesh(true)


static func building(level: int, accent: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.coarse = true
	k.box(Vector3.ZERO, Vector3(1.86, 0.09, 1.38), accent)
	match level:
		0:
			k.palm(Vector3(0.48, 0.08, 0), 0.79)
			k.box(Vector3(-0.4, 0.09, 0), Vector3(0.62, 0.28, 0.52), TEAK)
			k.box(Vector3(-0.4, 0.36, 0), Vector3(0.59, 0.06, 0.48), GOLD)
		1:
			k.at(Vector3.UP * 0.09, 0, 0.84)
			_hall(k, TEAK, accent, 0)
			for j in 5:
				k.dome(Vector3(j * 0.3 - 0.6, 0.2, 0.64), 0.16, GOLD if j % 2 else TILE)
		2: _hall(k, GOLD, accent, 2)
		3:
			k.box(Vector3.ZERO, Vector3(1.74, 0.95, 1.08), ROCK)
			k.box(Vector3(0, 0, 0.55), Vector3(0.46, 0.76, 0.08), TEAK)
			for x in [-0.64, 0.64]:
				k.box(Vector3(x, 0, 0), Vector3(0.56, 1.36, 1.16), TEAK)
				_roof(k, Vector3(x, 1.36, 0), 0.74, 1.28, 1, accent)
	return k.mesh(true)


static func island(radius: float) -> MeshInstance3D:
	var k := MeshKit.new()
	k.coarse = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 410
	k.cyl(Vector3.DOWN * 1.4, radius, 1.13, Color("aa7144"), 96, radius - 0.17)
	k.cyl(Vector3.DOWN * 0.27, radius - 0.17, 0.08, GOLD, 96)
	k.cyl(Vector3.DOWN * 0.19, radius - 0.2, 0.11, Color("638f50"), 96)
	k.cyl(Vector3.DOWN * 0.08, 12.74, 0.04, TEAK, 96)
	k.cyl(Vector3.DOWN * 0.04, 10.4, 0.045, Color("99ae65"), 96)
	# Jalur dadu pada radius 8,6 dibiarkan kosong.
	k.cyl(Vector3.ZERO, 7.55, 0.05, Color("e0c885"), 96)
	k.cyl(Vector3.UP * 0.05, 7.36, 0.04, MeshKit.POND, 96)
	k.cyl(Vector3.UP * 0.04, 6.08, 0.18, Color("527f46"), 64)
	for j in 4:
		var yaw: float = -GATES_INDEX[j] * TAU / Board.SIZE
		k.at(Vector3.ZERO, yaw)
		k.box(Vector3(0, 0.13, -5.75), Vector3(1.26, 0.13, 3.62), Color("dcae68"))
		for side in [-1, 1]:
			k.box(Vector3(side * 0.57, 0.48, -6.55), Vector3(0.09, 0.08, 1.91), TILE)
			for n in 5:
				var post := Vector3(side * 0.57, 0.24, -5.7 - n * 0.43)
				k.cyl(post, 0.07, 0.38, TEAK, 6)
				k.dome(post + Vector3.UP * 0.38, 0.09, GOLD)
		k.box(Vector3(0, 0.018, -8.81), Vector3(1.26, 0.024, 2.58), Color("eed296"))
	# Empat lanskap di tepi parit. Jalan menuju gerbang tetap terbuka.
	for j in Board.SIZE:
		if j in GATES_INDEX:
			continue
		var yaw := -j * TAU / Board.SIZE
		var p := Vector3.FORWARD.rotated(Vector3.UP, yaw)
		k.at(p * 5.25, yaw)
		if j < 6:
			k.box(Vector3.ZERO, Vector3(0.92, 0.32, 1.83), TEAK)
			k.palm(Vector3(0.44, 0.24, 0.06), 1.1)
			for n in 3:
				k.box(Vector3(-0.22, 0.33, n * 0.36 - 0.32), Vector3(0.35, 0.32, 0.32), GOLD)
		elif j < 16:
			for n in 3:
				k.box(Vector3(0, 0.21 + 0.16 * n, 0.18 * n), Vector3(1.04, 0.17, 1.5 - 0.36 * n), Color("86ae32"), Color("c8d743"))
			if j % 3 == 1:
				_candi(k, Vector3.UP * 0.7, ROCK, 3)
		elif j < 22:
			k.dome(Vector3.UP * 0.17, 0.94, Color("528636"), 0.85)
			k.tree(Vector3.UP * 0.72, 1.36)
			k.palm(Vector3(-0.53, 0.4, -0.48), 1.34)
		else:
			k.rock(Vector3(0, 0, -0.08), 1.7)
			if j % 2:
				k.palm(Vector3(0.36, 0.3, 0), 1.28)
			else:
				k.cyl(Vector3.ZERO, 0.48, 1.05, ROCK)
				_roof(k, Vector3.UP * 1.05, 1.0, 1.0, 1, JADE)
		# Taman rendah menyisakan ruang untuk kedua dadu dan jalan gerbang.
		for n in 5:
			var bush := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-4.74, -4.47))
			k.dome(bush, rng.randf_range(0.14, 0.33), [Color("357635"), Color("669c38"), Color("a6b837")][n % 3], 0.86)
			if n % 2:
				k.dome(bush + Vector3.UP * 0.21, 0.08, GOLD if j % 2 else IVORY)
		for n in 5:
			k.tree(Vector3(rng.randf_range(-1.39, 1.39), -0.08, rng.randf_range(-10.85, -10.18)), rng.randf_range(0.55, 1.12), [Color("246342"), Color("488931"), Color("95b836")][n % 3])
	# Pelataran bertingkat, empat balai, dan pendopo beratap susun.
	k.home()
	for j in 4:
		k.cyl(Vector3.UP * (0.18 + j * 0.18), 4.33 - j * 0.22, 0.2, IVORY if j % 2 else Color("b75d34"), 12)
	for j in 4:
		var yaw := j * PI / 2
		k.at(Vector3.ZERO, yaw)
		for step in 6:
			k.box(Vector3(0, 0.2, 4.5 - step * 0.19), Vector3(1.66, 0.13 * (step + 1), 0.24), IVORY)
		k.at(Vector3(2.15, 0.9, 2.15).rotated(Vector3.UP, yaw), yaw + PI / 4, 1.23)
		_hall(k, TILE, JADE, 2)
	k.at(Vector3.UP * 0.91, PI / 4, 2.48)
	_hall(k, TILE, Color("185552"), 3, true)
	return k.node()


const GATES_INDEX := [0, 6, 16, 22]
