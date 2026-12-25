class_name MeshKit
extends RefCounted
## Penyusun model low-poly: semua bentuk digabung ke satu mesh berwarna verteks,
## jadi satu bangunan hanya butuh satu draw call.

static var _materials := {}

var xf := Transform3D.IDENTITY
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()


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
func poly(p: Array, color: Color, inner: Vector3, shade := 0.0) -> void:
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
			_uv.append(CORNERS[j] if span.x > 0 else Vector2.ZERO)
			_uv2.append(span)
			_v.append(xf * q)
			_n.append(wn)
			_c.append(color.darkened(shade) if shade > 0 and q.y <= low + 0.001 else color)


## Kotak dengan titik acuan di tengah alas.
func box(pos: Vector3, s: Vector3, color: Color, top := Color.TRANSPARENT) -> MeshKit:
	var x := s.x / 2
	var z := s.z / 2
	var b := [pos + Vector3(-x, 0, -z), pos + Vector3(x, 0, -z), pos + Vector3(x, 0, z), pos + Vector3(-x, 0, z)]
	var up := Vector3(0, s.y, 0)
	var c := pos + up / 2
	for k in 4:
		var j := (k + 1) % 4
		poly([b[k], b[j], b[j] + up, b[k] + up], color, c, 0.13)
	poly([b[0] + up, b[1] + up, b[2] + up, b[3] + up], top if top.a > 0 else color.lightened(0.08), c)
	return self


## Benda putar dari profil (jari-jari, tinggi); cukup untuk kubah, kerucut, tiang.
func lathe(pos: Vector3, profile: Array, n: int, color: Color, twist := 0.0) -> MeshKit:
	for k in profile.size() - 1:
		var p0: Vector2 = profile[k]
		var p1: Vector2 = profile[k + 1]
		var mid := pos + Vector3(0, (p0.y + p1.y) / 2, 0)
		if p0.y == p1.y:
			mid.y += -0.5 if p1.x < p0.x else 0.5
		for j in n:
			var a := TAU * j / n + twist
			var b := TAU * (j + 1) / n + twist
			var da := Vector3(cos(a), 0, sin(a))
			var db := Vector3(cos(b), 0, sin(b))
			var pts := [pos + da * p0.x + Vector3(0, p0.y, 0)]
			if p0.x > 0.0001:
				pts.append(pos + db * p0.x + Vector3(0, p0.y, 0))
			if p1.x > 0.0001:
				pts.append(pos + db * p1.x + Vector3(0, p1.y, 0))
				pts.append(pos + da * p1.x + Vector3(0, p1.y, 0))
			else:
				pts.append(pos + Vector3(0, p1.y, 0))
			poly(pts, color, mid)
	return self


func cyl(pos: Vector3, r: float, h: float, color: Color, n := 8, r_top := -1.0) -> MeshKit:
	var t := r if r_top < 0 else r_top
	return lathe(pos, [Vector2(r, 0), Vector2(t, h), Vector2(0, h)], n, color)


func cone(pos: Vector3, r: float, h: float, color: Color, n := 7) -> MeshKit:
	return lathe(pos, [Vector2(0, 0), Vector2(r, 0), Vector2(0, h)], n, color)


## Kubah atau bola (full).
func dome(pos: Vector3, r: float, color: Color, squash := 1.0, full := false, n := 9) -> MeshKit:
	var prof := []
	var from := -4 if full else 0
	for k in range(from, 5):
		var a := PI / 2 * k / 4.0
		prof.append(Vector2(r * cos(a) if absi(k) < 4 else 0.0, r * squash * sin(a) + (r * squash if full else 0.0)))
	return lathe(pos, prof, n, color)


## Atap pelana; bubungan sejajar x.
func gable(pos: Vector3, s: Vector3, color: Color, wall := Color.TRANSPARENT) -> MeshKit:
	var x := s.x / 2
	var z := s.z / 2
	var a := pos + Vector3(-x, 0, -z)
	var b := pos + Vector3(x, 0, -z)
	var c := pos + Vector3(x, 0, z)
	var d := pos + Vector3(-x, 0, z)
	var r0 := pos + Vector3(-x, s.y, 0)
	var r1 := pos + Vector3(x, s.y, 0)
	var m := pos + Vector3(0, s.y * 0.3, 0)
	poly([d, c, r1, r0], color, m)
	poly([a, b, r1, r0], color, m)
	var w := wall if wall.a > 0 else color.darkened(0.15)
	poly([a, d, r0], w, m)
	poly([b, c, r1], w, m)
	poly([a, b, c, d], color.darkened(0.3), m)
	return self


## Atap limas (n sisi 4), bisa bertingkat.
func hip(pos: Vector3, s: Vector3, color: Color, top := 0.0) -> MeshKit:
	var x := s.x / 2
	var z := s.z / 2
	var b := [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]
	var m := pos + Vector3(0, s.y * 0.3, 0)
	for k in 4:
		var j := (k + 1) % 4
		var up := Vector3(0, s.y, 0)
		poly([pos + b[k], pos + b[j], pos + b[j] * top + up, pos + b[k] * top + up], color, m)
	if top > 0:
		poly([pos + b[0] * top + Vector3(0, s.y, 0), pos + b[1] * top + Vector3(0, s.y, 0), pos + b[2] * top + Vector3(0, s.y, 0), pos + b[3] * top + Vector3(0, s.y, 0)], color, m)
	poly([pos + b[0], pos + b[1], pos + b[2], pos + b[3]], color.darkened(0.3), m)
	return self


## Atap gonjong: bubungan melengkung naik di kedua ujung.
func gonjong(pos: Vector3, w: float, d: float, h: float, rise: float, color: Color) -> MeshKit:
	const N := 8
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
			poly([pos + Vector3(x0, e.call(t0), za), pos + Vector3(x1, e.call(t1), zb),
				pos + Vector3(x1, y.call(t1), 0), pos + Vector3(x0, y.call(t0), 0)], color, pos + Vector3((x0 + x1) / 2, 0, 0))
		poly([pos + Vector3(x0, e.call(t0), -d / 2 * (1.0 - 0.35 * t0 * t0)), pos + Vector3(x1, e.call(t1), -d / 2 * (1.0 - 0.35 * t1 * t1)),
			pos + Vector3(x1, e.call(t1), d / 2 * (1.0 - 0.35 * t1 * t1)), pos + Vector3(x0, e.call(t0), d / 2 * (1.0 - 0.35 * t0 * t0))], color.darkened(0.35), pos + Vector3(0, 5, 0))
	for side in [-1.0, 1.0]:
		var x: float = side * w / 2
		var z := d / 2 * 0.65
		poly([pos + Vector3(x, rise * 0.35, -z), pos + Vector3(x, rise * 0.35, z), pos + Vector3(x, h + rise, 0)], color.darkened(0.2), pos)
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
	cone(pos + Vector3(0, 0.3 * s, 0), 0.5 * s, 0.75 * s, color.darkened(0.08), 6)
	cone(pos + Vector3(0, 0.7 * s, 0), 0.4 * s, 0.7 * s, color, 6)
	return cone(pos + Vector3(0, 1.1 * s, 0), 0.28 * s, 0.6 * s, color.lightened(0.08), 6)


func tree(pos: Vector3, s := 1.0, color := Color("5cb544")) -> MeshKit:
	cyl(pos, 0.08 * s, 0.5 * s, Color("8a5a34"), 5)
	dome(pos + Vector3(0, 0.4 * s, 0), 0.42 * s, color, 0.9, true, 7)
	return dome(pos + Vector3(0.22 * s, 0.35 * s, 0.12 * s), 0.27 * s, color.lightened(0.1), 0.9, true, 6)


func palm(pos: Vector3, s := 1.0) -> MeshKit:
	cyl(pos, 0.07 * s, 1.15 * s, Color("a8733f"), 5, 0.045 * s)
	var top := pos + Vector3(0, 1.15 * s, 0)
	for k in 7:
		var a := TAU * k / 7
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.1 * s
		var m := top + d * 0.32 * s + Vector3(0, 0.1 * s, 0)
		var e := top + d * 0.62 * s - Vector3(0, 0.14 * s, 0)
		for up in [-1.0, 1.0]:
			poly([top, m + side, e, m - side], Color("3fae52") if k % 2 else Color("57c262"), m - Vector3(0, up, 0))
	return dome(top - Vector3(0, 0.14 * s, 0), 0.08 * s, Color("7a4a25"), 1.0, true, 5)


func rock(pos: Vector3, s := 1.0) -> MeshKit:
	var r := 0.4 * s
	return lathe(pos, [Vector2(r, 0), Vector2(r * 0.85, r * 0.7), Vector2(r * 0.4, r * 1.25), Vector2(0, r * 1.3)], 6, Color("a9bcc4"), pos.x * 3.1)


func person(pos: Vector3, shirt: Color, s := 1.0) -> MeshKit:
	cyl(pos, 0.09 * s, 0.14 * s, Color("3c4a63"), 5)
	cyl(pos + Vector3(0, 0.12 * s, 0), 0.12 * s, 0.22 * s, shirt, 6, 0.08 * s)
	dome(pos + Vector3(0, 0.32 * s, 0), 0.1 * s, Color("e2a675"), 1.0, true, 6)
	return dome(pos + Vector3(0, 0.43 * s, 0), 0.105 * s, Color("3a2a22"), 0.9, false, 6)


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, material())
	return m


func node() -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh()
	return i
