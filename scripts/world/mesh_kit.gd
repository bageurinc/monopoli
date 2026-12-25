class_name MeshKit
extends RefCounted
## Penyusun model kertas: semua bentuk digabung ke satu mesh berwarna verteks,
## jadi satu bangunan hanya butuh satu draw call. Sudut balok ditumpulkan dan
## benda putar memakai normal halus.

static var _materials := {}

## Air bergerak. Warnanya sama, alpha memberi tahu paper.gdshader jenis gerakannya.
const RIVER := Color("5fb0bd", 0.25) # arus searah sumbu x lokal
const SEA := Color("5fb0bd", 0.5) # ombak kecil yang bergeser pelan
const POND := Color("5fb0bd", 0.75) # riak diam di tempat

## Penanda gerakan lewat alpha: perahu tertambat yang terayun, dan daun tertiup
## angin. Pada orang (walker di paper.gdshader) keduanya berarti kaki dan tangan.
const AFLOAT := 0.95
const LEAFY := 0.98

var xf := Transform3D.IDENTITY
## Penanda untuk bentuk berikutnya, 0 berarti diam.
var tag := 0.0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
## Nomor bagian tiap verteks, untuk animasi merakit.
var _part_of := PackedInt32Array()
var _part := -1
## Benda jauh memakai lebih sedikit sisi.
var coarse := false


## Kertas dengan warna dasar tint. blank: maket polos yang belum dicat.
static func material(tint := Color.WHITE, blank := false) -> ShaderMaterial:
	var key := [tint, blank]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/world/paper.gdshader")
		m.set_shader_parameter("paper", preload("res://assets/paper/paper.png"))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("blank", 1.0 if blank else 0.0)
		_materials[key] = m
	return _materials[key]


func at(pos: Vector3, yaw := 0.0, s := 1.0) -> MeshKit:
	xf = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), pos)
	return self


func home() -> MeshKit:
	xf = Transform3D.IDENTITY
	return self


## Poligon cembung; normal diarahkan menjauhi inner.
func poly(p: Array, color: Color, inner: Vector3) -> void:
	_part += 1
	_flat(p, color, inner)


func _flat(p: Array, color: Color, inner: Vector3, shade := 0.0) -> void:
	var a: Vector3 = p[0]
	var nrm := Vector3.ZERO
	for k in range(1, p.size() - 1):
		nrm += (p[k] - a).cross(p[k + 1] - a)
	if nrm.length() < 1e-7:
		return
	nrm = nrm.normalized()
	var mid := Vector3.ZERO
	var low := INF
	for q: Vector3 in p:
		mid += q / p.size()
		low = minf(low, q.y)
	var flip := nrm.dot(mid - inner) < 0
	if flip:
		nrm = -nrm
	var wn := (xf.basis * nrm).normalized()
	# Sisi segi empat mendapat garis potongan kertas di tepinya.
	const CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var span := Vector2.ZERO
	if p.size() == 4:
		span = Vector2(((p[1] - p[0]) as Vector3).length(), ((p[2] - p[1]) as Vector3).length()) * xf.basis.get_scale().x
		if minf(span.x, span.y) < 0.24:
			span = Vector2.ZERO
	for k in range(1, p.size() - 1):
		var order := [0, k, k + 1] if flip else [0, k + 1, k]
		for j: int in order:
			var q: Vector3 = p[j]
			_add(xf * q, wn, color.darkened(shade) if shade > 0 and q.y <= low + 0.001 else color,
				CORNERS[j] if span.x > 0 else Vector2.ZERO, span)


func _add(v: Vector3, n: Vector3, c: Color, uv := Vector2.ZERO, uv2 := Vector2.ZERO) -> void:
	_v.append(v)
	_n.append(n)
	_c.append(Color(c, tag) if tag > 0.0 else c)
	_uv.append(uv)
	_uv2.append(uv2)
	_part_of.append(_part)


## Poligon cembung dengan normal sendiri di tiap titik.
func _smooth(p: Array, n: Array, color: Color) -> void:
	var up := Vector3.ZERO
	for q: Vector3 in n:
		up += q
	for k in range(1, p.size() - 1):
		var cr := ((p[k] - p[0]) as Vector3).cross(p[k + 1] - p[0])
		if cr.length_squared() < 1e-14:
			continue
		for j: int in ([0, k, k + 1] if cr.dot(up) < 0 else [0, k + 1, k]):
			_add(xf * (p[j] as Vector3), (xf.basis * (n[j] as Vector3)).normalized(), color)


## Benda cembung bersudut tumpul. faces berisi [warna, nomor titik...]; alas
## tidak digambar, dan tepi di alas tetap tajam.
func _solid(v: Array, faces: Array, r: float) -> void:
	var low := INF
	var mid := Vector3.ZERO
	for q: Vector3 in v:
		low = minf(low, q.y)
		mid += q / v.size()
	var normals := []
	var edges := {}
	var spots := {}
	for f in faces.size():
		var ids: Array = faces[f].slice(1)
		var c := Vector3.ZERO
		for i: int in ids:
			c += v[i] / ids.size()
		var nrm := Vector3.ZERO
		for k in range(1, ids.size() - 1):
			nrm += (v[ids[k]] - v[ids[0]]).cross(v[ids[k + 1]] - v[ids[0]])
		nrm = nrm.normalized()
		normals.append(nrm if nrm.dot(c - mid) > 0 else -nrm)
		var inset := []
		for k in ids.size():
			var at_v: Vector3 = v[ids[k]]
			var before: Vector3 = v[ids[k - 1]]
			var after: Vector3 = v[ids[(k + 1) % ids.size()]]
			var on_low := at_v.y < low + 0.001
			var to_b := (before - at_v).normalized()
			var to_a := (after - at_v).normalized()
			var sn := maxf(to_b.cross(to_a).length(), 0.35)
			var from_b := 0.0 if on_low and before.y < low + 0.001 else r
			var from_a := 0.0 if on_low and after.y < low + 0.001 else r
			var q := at_v + to_a * from_b / sn + to_b * from_a / sn
			inset.append(q)
			if not spots.has(ids[k]):
				spots[ids[k]] = []
			spots[ids[k]].append([q, f])
		_smooth(inset, inset.map(func(_q: Vector3) -> Vector3: return normals[f]), faces[f][0])
		for k in ids.size():
			var i: int = ids[k]
			var j: int = ids[(k + 1) % ids.size()]
			var key := Vector2i(mini(i, j), maxi(i, j))
			var pair := [inset[k], inset[(k + 1) % ids.size()]] if i < j else [inset[(k + 1) % ids.size()], inset[k]]
			if edges.has(key):
				var o: Array = edges[key]
				_smooth([pair[0], pair[1], o[1], o[0]], [normals[f], normals[f], normals[o[2]], normals[o[2]]],
					(faces[f][0] as Color).lerp(faces[o[2]][0], 0.5).lightened(0.06))
			else:
				edges[key] = [pair[0], pair[1], f]
	for i: int in spots:
		var ring: Array = spots[i]
		if ring.size() < 3 or (v[i] as Vector3).y < low + 0.001:
			continue
		var up := Vector3.ZERO
		for s: Array in ring:
			up += normals[s[1]]
		var bx := Basis.looking_at(up.normalized(), Vector3.RIGHT if absf(up.normalized().x) < 0.9 else Vector3.UP)
		ring.sort_custom(func(a: Array, b: Array) -> bool:
			var pa: Vector3 = bx.inverse() * (a[0] - v[i])
			var pb: Vector3 = bx.inverse() * (b[0] - v[i])
			return atan2(pa.y, pa.x) < atan2(pb.y, pb.x))
		_smooth(ring.map(func(s: Array) -> Vector3: return s[0]), ring.map(func(s: Array) -> Vector3: return normals[s[1]]),
			(faces[ring[0][1]][0] as Color).lightened(0.06))


## Balok bersudut tumpul berukuran satu, disimpan sekali: tiap verteks berisi
## [tanda sudut, sumbu yang mundur sebesar tumpulan, normal, jenis warna].
static var _block := []


static func _make_block() -> void:
	var quads := []
	var y := Vector3.UP
	# Sisi atas, empat dinding, empat tepi tegak, empat tepi atas, empat sudut.
	quads.append([[Vector3(-1, 1, -1), Vector3(1, 0, 1), y], [Vector3(1, 1, -1), Vector3(1, 0, 1), y], [Vector3(1, 1, 1), Vector3(1, 0, 1), y], [Vector3(-1, 1, 1), Vector3(1, 0, 1), y], 1])
	for d: Array in [[Vector3.RIGHT, Vector3.BACK], [Vector3.LEFT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT], [Vector3.FORWARD, Vector3.RIGHT]]:
		var n: Vector3 = d[0]
		var t: Vector3 = d[1]
		quads.append([[n - t - y, t, n], [n + t - y, t, n], [n + t + y, t + y, n], [n - t + y, t + y, n], 0])
		var a := n.abs()
		quads.append([[n - t + y, t + y, n], [n + t + y, t + y, n], [n + t + y, t + a, y], [n - t + y, t + a, y], 3])
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var nx := Vector3(x, 0, 0)
			var nz := Vector3(0, 0, z)
			var c := nx + nz
			quads.append([[c - y, Vector3.BACK, nx], [c + y, Vector3(0, 1, 1), nx], [c + y, Vector3(1, 1, 0), nz], [c - y, Vector3.RIGHT, nz], 2])
			quads.append([[c + y, Vector3(0, 1, 1), nx], [c + y, Vector3(1, 1, 0), nz], [c + y, Vector3(1, 0, 1), y], 3])
	for q: Array in quads:
		var kind: int = q.pop_back()
		for k in range(1, q.size() - 1):
			var pt := func(e: Array) -> Vector3: return e[0] - e[1] * (e[0] as Vector3).sign() * 0.1
			var cr: Vector3 = (pt.call(q[k]) - pt.call(q[0])).cross(pt.call(q[k + 1]) - pt.call(q[0]))
			for j: int in ([0, k, k + 1] if cr.dot(q[0][2] + q[1][2] + q[2][2]) < 0 else [0, k + 1, k]):
				_block.append([q[j][0], q[j][1] * (q[j][0] as Vector3).sign(), q[j][2], kind])


## Kotak dengan titik acuan di tengah alas.
func box(pos: Vector3, s: Vector3, color: Color, top := Color.TRANSPARENT) -> MeshKit:
	_part += 1
	var lid := top if top.a > 0 else color.lightened(0.08)
	var thin := minf(minf(s.x, s.y), s.z)
	var c := pos + Vector3(0, s.y / 2, 0)
	if thin >= 0.06 and not coarse:
		if _block.is_empty():
			_make_block()
		var r := minf(thin * 0.24, 0.07)
		var half := s / 2
		var tones: Array[Color] = [color, lid, color.lightened(0.07), lid.lightened(0.07)]
		var foot := color.darkened(0.13)
		for e: Array in _block:
			var sg: Vector3 = e[0]
			_add(xf * (c + sg * half - (e[1] as Vector3) * r), (xf.basis * (e[2] as Vector3)).normalized(), foot if sg.y < 0 else tones[e[3]])
		return self
	var x := s.x / 2
	var z := s.z / 2
	var b := [pos + Vector3(-x, 0, -z), pos + Vector3(x, 0, -z), pos + Vector3(x, 0, z), pos + Vector3(-x, 0, z)]
	var up := Vector3(0, s.y, 0)
	for k in 4:
		var j := (k + 1) % 4
		_flat([b[k], b[j], b[j] + up, b[k] + up], color, c, 0.13)
	_flat([b[0] + up, b[1] + up, b[2] + up, b[3] + up], lid, c)
	return self


## Benda putar dari profil (jari-jari, tinggi), ditulis dari bawah ke atas untuk
## sisi luar. n sampai 4 tetap bersisi rata; selebihnya dibulatkan.
func lathe(pos: Vector3, profile: Array, n: int, color: Color, twist := 0.0) -> MeshKit:
	_part += 1
	var wide := 0.0
	for p: Vector2 in profile:
		wide = maxf(wide, p.x)
	var flat := n <= 4
	if not flat:
		wide *= xf.basis.get_scale().x
		n = maxi(n, 8) if coarse else maxi(n, 7 if wide < 0.07 else mini(10 + int(wide * 12), 28))
	var ring := PackedVector3Array()
	for j in n + 1:
		ring.append(Vector3(cos(TAU * j / n + twist), 0, sin(TAU * j / n + twist)))
	# Tiap ruas: titik awal, titik akhir, dan normal di kedua ujungnya.
	var segs := []
	for k in profile.size() - 1:
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[k + 1]
		if a.distance_squared_to(b) < 1e-9:
			continue
		var nm := Vector2(b.y - a.y, a.x - b.x).normalized()
		segs.append([a, b, nm, nm, a.distance_to(b)])
	var out := []
	for k in segs.size():
		var s: Array = segs[k]
		out.append(s)
		if k + 1 == segs.size():
			break
		var next: Array = segs[k + 1]
		var turn: float = (s[2] as Vector2).dot(next[2])
		var hold: Vector2 = s[1]
		if turn > 0.6:
			var m: Vector2 = ((s[3] as Vector2) + next[2]).normalized()
			# Normal ruas berikutnya masih rata, jadi cukup dirata-rata di titik temu.
			s[3] = m
			next[2] = m
			continue
		var r := minf(minf(s[4], next[4]) * 0.3, 0.05)
		if r < 0.012 or hold.x < 0.03 or coarse:
			continue
		var n0: Vector2 = s[3]
		var n1: Vector2 = next[2]
		s[1] = hold + ((s[0] as Vector2) - hold).normalized() * r
		next[0] = hold + ((next[1] as Vector2) - hold).normalized() * r
		out.append([s[1], next[0], n0, n1, r])
	for s: Array in out:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var na: Vector2 = s[2]
		var nb: Vector2 = s[3]
		for j in n:
			var d0 := ring[j]
			var d1 := ring[j + 1]
			var e0 := (d0 + d1).normalized() if flat else d0
			var e1 := e0 if flat else d1
			_smooth([pos + d0 * a.x + Vector3(0, a.y, 0), pos + d1 * a.x + Vector3(0, a.y, 0),
				pos + d1 * b.x + Vector3(0, b.y, 0), pos + d0 * b.x + Vector3(0, b.y, 0)],
				[e0 * na.x + Vector3(0, na.y, 0), e1 * na.x + Vector3(0, na.y, 0), e1 * nb.x + Vector3(0, nb.y, 0), e0 * nb.x + Vector3(0, nb.y, 0)], color)
	return self


func cyl(pos: Vector3, r: float, h: float, color: Color, n := 8, r_top := -1.0) -> MeshKit:
	var t := r if r_top < 0 else r_top
	return lathe(pos, [Vector2(r, 0), Vector2(t, h), Vector2(0, h)], n, color)


func cone(pos: Vector3, r: float, h: float, color: Color, n := 7) -> MeshKit:
	return lathe(pos, [Vector2(0, 0), Vector2(r, 0), Vector2(0, h)], n, color)


## Kubah atau bola (full).
func dome(pos: Vector3, r: float, color: Color, squash := 1.0, full := false, n := 9) -> MeshKit:
	var prof := []
	var steps := 3 if coarse or r < 0.09 else (4 if r < 0.3 else 6)
	for k in range(-steps if full else 0, steps + 1):
		var a := PI / 2 * k / steps
		prof.append(Vector2(r * cos(a) if absi(k) < steps else 0.0, r * squash * sin(a) + (r * squash if full else 0.0)))
	return lathe(pos, prof, n, color)


## Atap pelana dengan lisplang; bubungan sejajar x.
func gable(pos: Vector3, s: Vector3, color: Color, wall := Color.TRANSPARENT) -> MeshKit:
	_part += 1
	var x := s.x / 2
	var z := s.z / 2
	var e := minf(s.y * 0.16, 0.07)
	var v := [pos + Vector3(-x, 0, -z), pos + Vector3(x, 0, -z), pos + Vector3(x, 0, z), pos + Vector3(-x, 0, z),
		pos + Vector3(-x, e, -z), pos + Vector3(x, e, -z), pos + Vector3(x, e, z), pos + Vector3(-x, e, z),
		pos + Vector3(-x, s.y, 0), pos + Vector3(x, s.y, 0)]
	var w := wall if wall.a > 0 else color.darkened(0.15)
	_solid(v, [[color, 7, 6, 9, 8], [color, 4, 5, 9, 8], [color, 3, 2, 6, 7], [color, 0, 1, 5, 4], [w, 0, 3, 7, 8, 4], [w, 1, 2, 6, 9, 5]], minf(e * 0.7, 0.045))
	_flat(v.slice(0, 4), color.darkened(0.3), pos + Vector3(0, s.y, 0))
	return self


## Atap limas (n sisi 4) dengan lisplang, bisa bertingkat.
func hip(pos: Vector3, s: Vector3, color: Color, top := 0.0) -> MeshKit:
	_part += 1
	var x := s.x / 2
	var z := s.z / 2
	var e := minf(s.y * 0.2, 0.06)
	var b := [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]
	var v := []
	for q: Vector3 in b:
		v.append(pos + q)
	for q: Vector3 in b:
		v.append(pos + q + Vector3(0, e, 0))
	var faces := []
	if top > 0:
		for q: Vector3 in b:
			v.append(pos + q * top + Vector3(0, s.y, 0))
		faces.append([color.lightened(0.04), 8, 9, 10, 11])
	else:
		v.append(pos + Vector3(0, s.y, 0))
	for k in 4:
		var j := (k + 1) % 4
		faces.append([color, k, j, j + 4, k + 4])
		faces.append([color, k + 4, j + 4, j + 8, k + 8] if top > 0 else [color, k + 4, j + 4, 8])
	_solid(v, faces, minf(minf(e * 0.7, minf(x, z) * maxf(top, 0.3) * 0.4), 0.04))
	_flat(v.slice(0, 4), color.darkened(0.3), pos + Vector3(0, s.y, 0))
	return self


## Atap gonjong: bubungan melengkung naik di kedua ujung.
func gonjong(pos: Vector3, w: float, d: float, h: float, rise: float, color: Color) -> MeshKit:
	_part += 1
	const N := 14
	for k in N:
		var t0 := -1.0 + 2.0 * k / N
		var t1 := -1.0 + 2.0 * (k + 1) / N
		var y := func(t: float) -> float: return h + rise * t * t
		var e := func(t: float) -> float: return rise * 0.35 * t * t
		var x0 := t0 * w / 2
		var x1 := t1 * w / 2
		for side in [-1.0, 1.0]:
			var z: float = side * d / 2
			var za := z * (1.0 - 0.35 * t0 * t0)
			var zb := z * (1.0 - 0.35 * t1 * t1)
			var slope := func(t: float) -> Vector3:
				var along := Vector3(w / 2, rise * 2.0 * t, 0)
				var down := Vector3(0, e.call(t) - y.call(t), z * (1.0 - 0.35 * t * t))
				var nm := along.cross(down)
				return nm if nm.y > 0 else -nm
			var n0: Vector3 = slope.call(t0).normalized()
			var n1: Vector3 = slope.call(t1).normalized()
			_smooth([pos + Vector3(x0, e.call(t0), za), pos + Vector3(x1, e.call(t1), zb),
				pos + Vector3(x1, y.call(t1), 0), pos + Vector3(x0, y.call(t0), 0)], [n0, n1, n1, n0], color)
		_flat([pos + Vector3(x0, e.call(t0), -d / 2 * (1.0 - 0.35 * t0 * t0)), pos + Vector3(x1, e.call(t1), -d / 2 * (1.0 - 0.35 * t1 * t1)),
			pos + Vector3(x1, e.call(t1), d / 2 * (1.0 - 0.35 * t1 * t1)), pos + Vector3(x0, e.call(t0), d / 2 * (1.0 - 0.35 * t0 * t0))], color.darkened(0.35), pos + Vector3(0, 5, 0))
	for side in [-1.0, 1.0]:
		var x: float = side * w / 2
		var z := d / 2 * 0.65
		_flat([pos + Vector3(x, rise * 0.35, -z), pos + Vector3(x, rise * 0.35, z), pos + Vector3(x, h + rise, 0)], color.darkened(0.2), pos)
		cone(pos + Vector3(x, h + rise - 0.02, 0), 0.03, 0.16, Color("ffc93c"), 5)
	return self


## Deret jendela di sisi depan (+z) dan kedua samping kotak bangunan.
func windows(pos: Vector3, s: Vector3, cols: int, rows: int, color: Color, side_cols := 2) -> MeshKit:
	var ch := s.y / rows
	for r in rows:
		var y := pos.y + ch * r + ch * 0.28
		for k in cols:
			var cw := s.x / cols
			box(Vector3(pos.x - s.x / 2 + cw * (k + 0.5), y, pos.z + s.z / 2), Vector3(cw * 0.62, ch * 0.5, 0.04), color)
		for k in side_cols:
			var cw := s.z / side_cols
			for side in [-1, 1]:
				box(Vector3(pos.x + side * s.x / 2, y, pos.z - s.z / 2 + cw * (k + 0.5)), Vector3(0.04, ch * 0.5, cw * 0.62), color)
	return self


func pine(pos: Vector3, s := 1.0, color := Color("2f9e6e")) -> MeshKit:
	cyl(pos, 0.09 * s, 0.35 * s, Color("8a5a34"), 5)
	tag = LEAFY
	cone(pos + Vector3(0, 0.3 * s, 0), 0.5 * s, 0.75 * s, color.darkened(0.08), 6)
	cone(pos + Vector3(0, 0.7 * s, 0), 0.4 * s, 0.7 * s, color, 6)
	cone(pos + Vector3(0, 1.1 * s, 0), 0.28 * s, 0.6 * s, color.lightened(0.08), 6)
	tag = 0.0
	return self


func tree(pos: Vector3, s := 1.0, color := Color("5cb544")) -> MeshKit:
	cyl(pos, 0.08 * s, 0.5 * s, Color("8a5a34"), 5)
	tag = LEAFY
	dome(pos + Vector3(0, 0.4 * s, 0), 0.42 * s, color, 0.9, true, 7)
	dome(pos + Vector3(0.22 * s, 0.35 * s, 0.12 * s), 0.27 * s, color.lightened(0.1), 0.9, true, 6)
	tag = 0.0
	return self


func palm(pos: Vector3, s := 1.0) -> MeshKit:
	cyl(pos, 0.07 * s, 1.15 * s, Color("a8733f"), 5, 0.045 * s)
	var top := pos + Vector3(0, 1.15 * s, 0)
	tag = LEAFY
	for k in 7:
		var a := TAU * k / 7
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.1 * s
		var m := top + d * 0.32 * s + Vector3(0, 0.1 * s, 0)
		var e := top + d * 0.62 * s - Vector3(0, 0.14 * s, 0)
		for up in [-1.0, 1.0]:
			poly([top, m + side, e, m - side], Color("3fae52") if k % 2 else Color("57c262"), m - Vector3(0, up, 0))
	tag = 0.0
	return dome(top - Vector3(0, 0.14 * s, 0), 0.08 * s, Color("7a4a25"), 1.0, true, 5)


func rock(pos: Vector3, s := 1.0) -> MeshKit:
	var r := 0.4 * s
	return lathe(pos, [Vector2(r, 0), Vector2(r * 0.85, r * 0.7), Vector2(r * 0.4, r * 1.25), Vector2(0, r * 1.3)], 6, Color("a9bcc4"), pos.x * 3.1)


func person(pos: Vector3, shirt: Color, s := 1.0) -> MeshKit:
	cyl(pos, 0.09 * s, 0.14 * s, Color("3c4a63"), 5)
	cyl(pos + Vector3(0, 0.12 * s, 0), 0.12 * s, 0.22 * s, shirt, 6, 0.08 * s)
	dome(pos + Vector3(0, 0.32 * s, 0), 0.1 * s, Color("e2a675"), 1.0, true, 6)
	return dome(pos + Vector3(0, 0.43 * s, 0), 0.105 * s, Color("3a2a22"), 0.9, false, 6)


## parts: sertakan data bagian, supaya bangunan bisa dirakit satu per satu.
func mesh(parts := false) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	var flags := 0
	if parts:
		a[Mesh.ARRAY_CUSTOM0] = _assembly()
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	m.surface_set_material(0, material())
	return m


## Tiap verteks mendapat titik tengah alas bagiannya, lalu jadwal bagian itu:
## angka bulat / 255 adalah saat mulai, pecahannya lama pemasangan. Yang bawah
## lebih dulu, dan dinding tinggi naik setinggi jendela yang sedang dipasang.
func _assembly() -> PackedFloat32Array:
	var lo := {}
	var hi := {}
	for i in _v.size():
		var p := _part_of[i]
		lo[p] = (lo[p] as Vector3).min(_v[i]) if lo.has(p) else _v[i]
		hi[p] = (hi[p] as Vector3).max(_v[i]) if hi.has(p) else _v[i]
	var ids := lo.keys()
	ids.sort_custom(func(p: int, q: int) -> bool:
		return lo[p].y < lo[q].y if absf(lo[p].y - lo[q].y) > 0.02 else p < q)
	var top := 0.1
	for p: int in ids:
		top = maxf(top, hi[p].y)
	var plan := {}
	for k in ids.size():
		var p: int = ids[k]
		var start := 0.3 * k / maxi(ids.size() - 1, 1) + 0.5 * maxf(lo[p].y, 0.0) / top
		var time := maxf(0.2, 0.5 * (hi[p].y - lo[p].y) / top)
		plan[p] = floorf(minf(start, 1.0 - time) * 255.0) + time * 0.99
	var out := PackedFloat32Array()
	out.resize(_v.size() * 4)
	for i in _v.size():
		var p := _part_of[i]
		out[i * 4] = (lo[p].x + hi[p].x) / 2
		out[i * 4 + 1] = lo[p].y
		out[i * 4 + 2] = (lo[p].z + hi[p].z) / 2
		out[i * 4 + 3] = plan[p]
	return out


func node() -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh()
	return i
