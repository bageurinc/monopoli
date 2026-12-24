class_name World
extends Node3D
## Papan 3D: pulau, lahan, bidak, dadu, dan kamera yang mengikuti giliran.
## Tidak memuat aturan; hanya menampilkan RintisGame.

const T := 2.2
const DEPTH := 3.5
const HX := 7 * T / 2
const HZ := 11 * T / 2
const ISLAND := Vector2(HX + DEPTH + 0.7, HZ + DEPTH + 0.7)
const LAND := ISLAND + Vector2(4.2, 4.2)

const FOLLOW_SIZE := 21.0
const FOLLOW_PITCH := 0.9
## Arah kamera saat bermain selalu tetap. Kamera yang ikut berputar di tiap
## sudut papan membuat pusing.
const CAM_YAW := PI / 4
## Batas piksel 3D per frame. Layar besar atau Retina bisa empat kali lebih.
const MAX_PIXELS := 2.6e6
## Waktu redam kamera, dalam detik.
const CAM_SMOOTH := 0.38
const OVERVIEW_SIZE := 56.0

var game: RintisGame
var token_tile: Array[int] = []
var highlight := -1:
	set = _set_highlight
var overview := false:
	set(v):
		overview = v
		_orient_labels()
## Mode kamera diam: seluruh papan terlihat dan kamera tidak pernah bergerak
## sendiri.
var still := false:
	set(v):
		still = v
		_orient_labels()
## Perbesaran dari roda mouse.
var zoom := 1.0

var _tokens: Array[MeshInstance3D] = []
var _plates: Array[MeshInstance3D] = []
var _signs: Array[Label3D] = []
var _names: Array[Label3D] = []
## Ikon dan nama petak yang tidak bisa dibeli.
var _marks: Array[Node3D] = []
var _buildings: Array[MeshInstance3D] = []
var _flags: Array[MeshInstance3D] = []
var _dice: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _pointer: Node3D
var _cam: Camera3D
var _cam_target := Vector3.ZERO
var _cam_yaw := CAM_YAW
var _cam_size := OVERVIEW_SIZE
var _pitch := FOLLOW_PITCH
var _vel_target := Vector3.ZERO
## Kecepatan sudut, ukuran pandang, dan kemiringan kamera.
var _vel := Vector3.ZERO
var _follow := -1
var _pan := Vector3.ZERO
## Titik pandang kamera sebelum geseran manual.
var _anchor := Vector3.ZERO
var _veil: ColorRect
var _cuts := 0
var _unveil: Tween
var _menu_spin := true
var _materials := {}
var _startup_cache := {}
var _flag_cache := {}
var _time := 0.0
var _quality := 1.0
var _frames := 0
var _frame_time := -3.0


func _ready() -> void:
	_build_environment()
	_build_scenery()
	_build_tiles()
	_build_center()
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color("8fdc6a", 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_veil)
	get_viewport().size_changed.connect(_orient_labels)
	get_viewport().size_changed.connect(_apply_quality)
	_apply_quality()
	_orient_labels()
	# Semua bangunan dibuat di awal supaya tidak tersendat di tengah permainan.
	for level in 5:
		for cluster in Board.CLUSTERS.size():
			_startup(level, cluster)
	for k in 2:
		var d := MeshInstance3D.new()
		d.mesh = Models.die()
		d.visible = false
		d.scale = Vector3.ONE * 1.15
		add_child(d)
		_dice.append(d)


# --- Geometri papan --------------------------------------------------------

static func tile_pos(i: int) -> Vector3:
	var g: Vector2
	if i < 6:
		g = Vector2(i, 0)
	elif i < 16:
		g = Vector2(6, i - 6)
	elif i < 22:
		g = Vector2(22 - i, 10)
	else:
		g = Vector2(0, 32 - i)
	return Vector3((g.x - 3) * T, 0, (g.y - 5) * T)


## Sudut putar sisi: -z lokal mengarah ke luar papan.
static func side_yaw(i: int) -> float:
	if i < 6:
		return 0.0
	if i < 16:
		return -PI / 2
	if i < 22:
		return PI
	return PI / 2


static func is_corner(i: int) -> bool:
	return i in [0, 6, 16, 22]


# --- Pembangunan -----------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fdc6a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9dcf5")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 118, 0)
	sun.light_color = Color("fff3da")
	sun.light_energy = 0.68
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.85
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 130
	sun.shadow_bias = 0.05
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 24
	_cam.near = 5
	_cam.far = 260
	add_child(_cam)
	_cam.make_current()


func _build_scenery() -> void:
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = LAND * 2 + Vector2(2, 2)
	sea.mesh = pm
	sea.position.y = -1.1
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/world/water.gdshader")
	sm.set_shader_parameter("island", ISLAND)
	sm.set_shader_parameter("land", LAND)
	sea.material_override = sm
	add_child(sea)

	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	# Pulau: badan tebal, trotoar, lalu tanggul kecil berselang-seling.
	k.box(Vector3(0, -1.4, 0), Vector3(ISLAND.x * 2, 1.32, ISLAND.y * 2), Color("b9ad95"), Color("cdbfa4"))
	var n := 0
	for side in [-1.0, 1.0]:
		var x := -ISLAND.x + 0.25
		while x < ISLAND.x:
			k.box(Vector3(x, -0.1, side * (ISLAND.y - 0.2)), Vector3(0.9, 0.34, 0.4), RED_WHITE[n % 2])
			x += 0.96
			n += 1
		var z := -ISLAND.y + 0.7
		while z < ISLAND.y - 0.4:
			k.box(Vector3(side * (ISLAND.x - 0.2), -0.1, z), Vector3(0.4, 0.34, 0.9), RED_WHITE[n % 2])
			z += 0.96
			n += 1
	# Daratan mengelilingi laut.
	var far := 90.0
	var g := Color("9be36a")
	for side in [-1.0, 1.0]:
		k.box(Vector3(0, -1.5, side * (LAND.y + far / 2)), Vector3(far * 2 + LAND.x * 2, 1.0, far), Color("e9d79a"), g)
		k.box(Vector3(side * (LAND.x + far / 2), -1.5, 0), Vector3(far, 1.0, LAND.y * 2), Color("e9d79a"), g)
	for j in 330:
		var p := Vector3(rng.randf_range(-LAND.x - 32, LAND.x + 32), -0.5, rng.randf_range(-LAND.y - 32, LAND.y + 32))
		var out := maxf(absf(p.x) - LAND.x, absf(p.z) - LAND.y)
		if out < 0.9:
			continue
		var s := rng.randf_range(1.0, 2.0)
		match rng.randi() % 7:
			0, 1, 2: k.pine(p, s * 1.5, [Color("2f9e6e"), Color("3bb07a"), Color("278a63")][rng.randi() % 3])
			3: k.palm(p, s * 1.7)
			4: k.rock(p, s * 1.8)
			5: k.tree(p, s * 1.4)
			6: k.dome(p, s * 0.7, Color("6fcf52"), 0.6, false, 7)
	# Sawah terasering dan gunung.
	for c: Vector3 in [Vector3(-LAND.x - 13, -0.5, 10), Vector3(LAND.x + 13, -0.5, -12), Vector3(8, -0.5, -LAND.y - 13), Vector3(-6, -0.5, LAND.y + 14)]:
		for j in 6:
			k.cyl(c + Vector3(j * 0.35, j * 0.55, 0), 7.0 - j * 1.1, 0.55, Color("7cc94e") if j % 2 else Color("b5e067"), 11)
	for c: Vector3 in [Vector3(-LAND.x - 26, -1, -16), Vector3(LAND.x + 28, -1, 18), Vector3(-14, -1, -LAND.y - 28), Vector3(18, -1, LAND.y + 30)]:
		k.lathe(c, [Vector2(11, 0), Vector2(6, 7), Vector2(2.4, 12)], 8, Color("5f9fb0"))
		k.lathe(c, [Vector2(2.4, 12), Vector2(1.2, 13.4), Vector2(0.6, 12.8), Vector2(0, 12.8)], 8, Color("ffffff"))
	add_child(k.node())
	# Perahu di laut.
	for d: Array in [[Vector3(-ISLAND.x - 2, -1.1, 4), 1.4], [Vector3(ISLAND.x + 2, -1.1, -7), 0.2], [Vector3(3, -1.1, -ISLAND.y - 2.1), 0.0], [Vector3(-4, -1.1, ISLAND.y + 2.1), 3.0]]:
		var b := MeshKit.new()
		Models._ship(b, Vector3.ZERO, 1.6, Color("8c4a2a"), Color("fff8ea"))
		var node := b.node()
		node.position = d[0]
		node.rotation.y = d[1]
		add_child(node)


const RED_WHITE: Array[Color] = [Color("f0675a"), Color("fff8ec")]


func _build_tiles() -> void:
	var road := MeshKit.new()
	for i in Board.SIZE:
		var pos := tile_pos(i)
		var yaw := side_yaw(i)
		var def := Board.TILES[i]
		var frame := Node3D.new()
		frame.position = pos
		frame.rotation.y = yaw
		add_child(frame)
		# Pelat petak; warnanya berubah saat dimiliki.
		var plate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(T - 0.08, 0.16, T - 0.08)
		plate.mesh = bm
		plate.position.y = 0.0
		plate.material_override = _flat(_plate_color(i))
		frame.add_child(plate)
		_plates.append(plate)
		road.at(pos, yaw)
		if Board.is_ownable(i):
			# Pita kluster di sisi luar petak.
			road.box(Vector3(0, 0.05, -T / 2 + 0.24), Vector3(T - 0.08, 0.05, 0.4), Board.tile_color(i).lightened(0.12))
			_names.append(_text(frame, def.name, Vector3(0, 0.11, -0.2), 66, Color.WHITE, 1.95))
			var price := _text(frame, "%d jt" % def.price, Vector3(0, 0.11, 0.42), 74, Ui.MANGO, 1.8)
			_signs.append(price)
		else:
			_names.append(null)
			_signs.append(null)
			var icon := Sprite3D.new()
			icon.texture = Ui.icon(def.icon)
			icon.axis = Vector3.AXIS_Y
			icon.pixel_size = 1.35 / 96
			icon.position = Vector3(0, 0.1, -0.18)
			icon.modulate = Color.WHITE
			frame.add_child(icon)
			_marks.append(icon)
			_marks.append(_text(frame, def.name, Vector3(0, 0.11, 0.76), 52, Color.WHITE, 2.0))
		# Lahan di luar petak.
		var lot := MeshInstance3D.new()
		lot.mesh = Models.landmark(i)
		if is_corner(i):
			# Sudut menghadap diagonal ke dalam papan.
			lot.position = Vector3(-T / 2 - 1.55, 0, -T / 2 - 1.55)
			lot.rotation.y = PI / 4
			lot.scale = Vector3.ONE * 1.05
		else:
			lot.position = Vector3(0, 0, -T / 2 - 0.92)
			lot.scale = Vector3.ONE * 1.02
			road.box(Vector3(0, -0.06, -T / 2 - DEPTH / 2), Vector3(T - 0.12, 0.08, DEPTH - 0.1), Color("e3d5b8"))
		frame.add_child(lot)
		var b := MeshInstance3D.new()
		b.position = Vector3(0, 0, -T / 2 - 2.68)
		frame.add_child(b)
		_buildings.append(b)
		if def.kind == Board.Kind.CITY:
			b.mesh = _startup(0, def.cluster)
		elif not is_corner(i):
			road.tree(Vector3(-0.55, 0, -T / 2 - 2.6), 1.2)
			road.pine(Vector3(0.4, 0, -T / 2 - 2.9), 1.1)
		var f := MeshInstance3D.new()
		f.position = Vector3(0.92, 0, -T / 2 - 0.2)
		f.visible = false
		frame.add_child(f)
		_flags.append(f)
	road.home()
	add_child(road.node())
	_ring = MeshInstance3D.new()
	var k := MeshKit.new()
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * (T / 2 - 0.06), 0, 0), Vector3(0.14, 0.2, T + 0.02), Color.WHITE)
		k.box(Vector3(0, 0, s * (T / 2 - 0.06)), Vector3(T + 0.02, 0.2, 0.14), Color.WHITE)
	_ring.mesh = k.mesh()
	_ring.visible = false
	add_child(_ring)
	_pointer = Node3D.new()
	var pk := MeshKit.new()
	pk.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.24, 0.36), Vector2(0, 0.36)], 4, Ui.MANGO)
	_pointer.add_child(pk.node())
	_pointer.visible = false
	add_child(_pointer)


## Alun-alun: taman, air mancur, pohon beringin, gerobak, dan roket "Rintis".
func _build_center() -> void:
	var k := MeshKit.new()
	var w := 5 * T
	var d := 9 * T
	k.box(Vector3(0, -0.08, 0), Vector3(w - 0.1, 0.12, d - 0.1), Color("dccfb3"))
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			k.box(Vector3(s * 2.95, 0.0, t * 5.9), Vector3(3.9, 0.12, 6.6), Color("9bdc66"))
			k.box(Vector3(s * 2.95, 0.0, t * 5.9), Vector3(4.1, 0.07, 6.8), Color("fffaf0"))
	# Ubin melingkar mengelilingi roket.
	k.cyl(Vector3(0, 0.0, 0), 3.9, 0.07, Color("fffaf0"), 24)
	k.cyl(Vector3(0, 0.02, 0), 3.6, 0.07, Color("f4a259"), 24)
	k.cyl(Vector3(0, 0.04, 0), 2.9, 0.07, Color("fff3d6"), 24)
	for a in 8:
		k.at(Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 3.25, -a * TAU / 8)
		k.box(Vector3(0, 0.05, 0), Vector3(0.35, 0.08, 0.9), Color("e4533c"))
	k.home()
	# Panggung dan roket.
	k.cyl(Vector3.ZERO, 1.9, 0.45, Color("cfc8ba"), 16)
	k.cyl(Vector3(0, 0.45, 0), 1.45, 0.3, Color("fbf6ec"), 16)
	k.lathe(Vector3(0, 1.25, 0), [Vector2(0, 0), Vector2(0.62, 0), Vector2(0.95, 1.2), Vector2(0.85, 2.6), Vector2(0.45, 3.6)], 14, Color("fbf6ec"))
	k.lathe(Vector3(0, 4.7, 0), [Vector2(0.52, 0), Vector2(0.3, 0.75), Vector2(0, 1.25)], 14, Color("e4533c"))
	k.cyl(Vector3(0, 2.2, 0), 0.99, 0.3, Color("ffc93c"), 14)
	for a in 4:
		k.at(Vector3.ZERO, a * PI / 2 + PI / 4)
		k.box(Vector3(0, 0.7, 1.15), Vector3(0.2, 1.7, 0.9), Color("e4533c"))
		k.hip(Vector3(0, 2.4, 0.9), Vector3(0.2, 0.7, 0.5), Color("e4533c"), 0.2)
		k.home()
		k.at(Vector3.ZERO, a * PI / 2)
		k.dome(Vector3(0, 3.1, 0.78), 0.36, Color("ffc93c"), 1.0, true, 9)
		k.dome(Vector3(0, 3.16, 0.88), 0.3, Color("7fd4f5"), 1.0, true, 9)
	k.home()
	for a in 9:
		var p := Vector3(cos(a * 0.7), 0, sin(a * 0.7)) * 1.55
		k.dome(p + Vector3(0, 0.4, 0), 0.4 + 0.12 * (a % 3), Color("fffdf8"), 0.8, true, 8)
	# Dua kolam teratai.
	for t in [-1.0, 1.0]:
		var c := Vector3(-1.85 * t, 0, 6.0 * t)
		k.cyl(c, 1.35, 0.26, Color("cfc8ba"), 14)
		k.cyl(c + Vector3(0, 0.1, 0), 1.15, 0.18, Color("49c6e8"), 14)
		k.cyl(c, 0.3, 0.7, Color("fbf6ec"), 8)
		k.cyl(c + Vector3(0, 0.7, 0), 0.55, 0.1, Color("fbf6ec"), 10)
		k.dome(c + Vector3(0, 0.75, 0), 0.32, Color("bdf0fb"), 1.3, false, 8)
		for a in 4:
			k.dome(c + Vector3(cos(a * 1.6), 0.27, sin(a * 1.6)) * 0.85 + Vector3(0, 0.1, 0), 0.13, Color("f58fb6"), 0.8, false, 5)
		# Beringin besar.
		var b := Vector3(1.85 * t, 0.1, 5.6 * t)
		k.cyl(b, 0.35, 1.2, Color("8a5a34"), 7, 0.25)
		k.dome(b + Vector3(0, 0.95, 0), 1.3, Color("4fae48"), 0.72, true, 10)
		k.dome(b + Vector3(0.6, 1.45, 0.3), 0.85, Color("6bc455"), 0.8, true, 9)
		k.dome(b + Vector3(-0.7, 1.2, -0.2), 0.8, Color("5cb544"), 0.8, true, 9)
		k.box(b + Vector3(0, -0.02, 1.6 * t), Vector3(1.1, 0.3, 0.35), Color("a8733f"))
		_cart(k, Vector3(2.8 * t, 0.06, 2.9 * t), Color("3f8fd2") if t > 0 else Color("e4533c"))
		_cart(k, Vector3(-2.7 * t, 0.12, 3.3 * t), Color("ffb938") if t > 0 else Color("a45fd6"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var shirts: Array[Color] = [Color("e4533c"), Color("3f8fd2"), Color("ffc93c"), Color("a45fd6"), Color("35a98c"), Color("f58fb6")]
	for j in 26:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(2.3, 3.4), 0.1, sin(a) * rng.randf_range(2.3, 7.4))
		p.x = clampf(p.x, -3.0, 3.0)
		var clear := Vector2(p.x, p.z).length() > 2.4
		for c: Vector2 in [Vector2(-1.85, 6.0), Vector2(1.85, -6.0), Vector2(1.85, 5.6), Vector2(-1.85, -5.6)]:
			clear = clear and Vector2(p.x, p.z).distance_to(c) > 1.6
		if not clear:
			continue
		k.person(p, shirts[j % 6], 1.25)
	# Semak bunga rendah di tepi taman, tidak menghalangi dadu.
	for j in 40:
		var s := -1.0 if j % 2 else 1.0
		k.dome(Vector3(s * 4.75, 0.1, -9.0 + j * 0.46), 0.17, shirts[j % 6] if j % 3 else Color("5cb544"), 0.8, false, 6)
	add_child(k.node())
	var title := _text(self, "PETAK RINTIS", Vector3(0, 0.02, 9.3), 150, Color("e4533c"), 9.0)
	title.rotation = Vector3(-PI / 2, 0, 0)


func _cart(k: MeshKit, p: Vector3, color: Color) -> void:
	k.at(p, p.x, 1.25)
	k.box(Vector3(0, 0.18, 0), Vector3(0.9, 0.42, 0.5), color)
	k.box(Vector3(0, 0.6, 0), Vector3(0.7, 0.28, 0.36), Color("d8f3fb"))
	for x in [-0.4, 0.4]:
		k.box(Vector3(x, 0.6, 0), Vector3(0.05, 0.6, 0.05), Models.WOOD)
		k.cyl(Vector3(x * 0.6, 0.0, 0.26), 0.14, 0.2, Models.DARK, 8)
	for j in 5:
		k.box(Vector3(-0.44 + j * 0.22, 1.2, 0), Vector3(0.22, 0.08, 0.75), color if j % 2 else Color("fffaf0"))
	k.person(Vector3(0.75, 0, 0), color)
	k.home()


func _text(parent: Node3D, text: String, pos: Vector3, fs: int, color: Color, max_w: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Ui.font(700)
	l.font_size = fs
	l.outline_size = 0
	l.modulate = color
	l.pixel_size = 0.0062
	var w := l.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * l.pixel_size
	if w > max_w:
		l.pixel_size *= max_w / w
	l.position = pos
	l.rotation.x = -PI / 2
	parent.add_child(l)
	return l


func _flat(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic_specular = 0.0
		m.roughness = 1.0
		_materials[color] = m
	return _materials[color]


func _startup(level: int, cluster: int) -> ArrayMesh:
	var key := level * 10 + cluster
	if not _startup_cache.has(key):
		_startup_cache[key] = Models.startup(level, Board.CLUSTERS[cluster].color)
	return _startup_cache[key]


func _plate_color(i: int) -> Color:
	match Board.TILES[i].kind:
		Board.Kind.START: return Color("35b46a")
		Board.Kind.SERVER: return Color("7a68c9")
		Board.Kind.REST: return Color("a8663a")
		Board.Kind.HACKED: return Color("e4533c")
		Board.Kind.FEE: return Color("8f7ae0")
		Board.Kind.CARD: return Color("4aa8ea") if Board.TILES[i].deck == "inovasi" else Color("f5a623")
	return Color("46566b")


# --- Keadaan permainan -----------------------------------------------------

func setup(g: RintisGame) -> void:
	game = g
	for t in _tokens:
		t.queue_free()
	_tokens.clear()
	token_tile.clear()
	for p in g.players:
		token_tile.append(p.pos)
	for p in g.players.size():
		var m := MeshInstance3D.new()
		m.mesh = Models.token(g.players[p].token, Ui.PLAYER_COLORS[g.players[p].token])
		m.scale = Vector3.ONE * 1.15
		add_child(m)
		_tokens.append(m)
	for p in _tokens.size():
		_tokens[p].position = _slot(p, token_tile[p])
		_tokens[p].rotation.y = _heading(token_tile[p])
		_tokens[p].visible = not g.players[p].out
	for i in Board.SIZE:
		sync_tile(i, false)
	for d in _dice:
		d.visible = false
	_menu_spin = false
	overview = false
	_follow = g.current
	_snap()


## Mode latar untuk menu: kamera berputar pelan mengelilingi pulau.
func show_menu() -> void:
	game = null
	_menu_spin = true
	highlight = -1
	_pointer.visible = false
	for t in _tokens:
		t.visible = false
	for d in _dice:
		d.visible = false
	for i in Board.SIZE:
		_flags[i].visible = false
		_plates[i].material_override = _flat(_plate_color(i))
		if Board.TILES[i].kind == Board.Kind.CITY:
			_buildings[i].mesh = _startup((i * 7) % 5, Board.TILES[i].cluster)
		if _signs[i]:
			_signs[i].text = "%d jt" % Board.TILES[i].price


func sync_tile(i: int, animate := true) -> void:
	if not Board.is_ownable(i):
		return
	var t := game.tiles[i]
	var def := Board.TILES[i]
	var color := _plate_color(i)
	if t.owner >= 0:
		var pc := Ui.PLAYER_COLORS[game.players[t.owner].token]
		color = pc.darkened(0.45) if t.pawned else pc
		if not _flag_cache.has(pc):
			_flag_cache[pc] = Models.flag(pc)
		_flags[i].mesh = _flag_cache[pc]
	_names[i].modulate = Color.WHITE if t.owner < 0 or t.pawned else Ui.INK
	_signs[i].modulate = Ui.MANGO if t.owner < 0 else (Color.WHITE if t.pawned else Ui.INK)
	_signs[i].text = "%d jt" % def.price if t.owner < 0 else ("Gadai" if t.pawned else "Sewa %d" % game.rent(i))
	_flags[i].visible = t.owner >= 0
	_plates[i].material_override = _flat(color)
	if def.kind == Board.Kind.CITY:
		var m := _startup(t.level, def.cluster)
		if _buildings[i].mesh != m:
			_buildings[i].mesh = m
			if animate:
				_buildings[i].scale = Vector3(1, 0.05, 1)
				create_tween().tween_property(_buildings[i], "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Sewa tiap petak bisa berubah saat kluster berpindah tangan.
func refresh_rents() -> void:
	for i in Board.SIZE:
		if Board.is_ownable(i) and game.tiles[i].owner >= 0:
			sync_tile(i, false)


func hide_token(p: int) -> void:
	_tokens[p].visible = false


func _set_highlight(i: int) -> void:
	highlight = i
	if _ring == null:
		return
	_ring.visible = i >= 0
	if i >= 0:
		_ring.position = tile_pos(i)


static func _heading(i: int) -> float:
	# Bidak menghadap kamera, sedikit menoleh ke arah jalan.
	return lerp_angle(CAM_YAW, side_yaw(i) + PI / 2, 0.4)


func _slot(p: int, i: int) -> Vector3:
	var mates: Array[int] = []
	for k in token_tile.size():
		if (token_tile[k] == i or k == p) and not game.players[k].out:
			mates.append(k)
	var base := tile_pos(i) + Vector3(0, 0.08, 0)
	if mates.size() <= 1:
		return base + Basis(Vector3.UP, side_yaw(i)) * Vector3(0, 0, 0.1)
	var k := mates.find(p)
	return base + Basis(Vector3.UP, side_yaw(i)) * Vector3((k % 2 - 0.5) * 1.05, 0, (k / 2 - 0.5) * 1.05 if mates.size() > 2 else 0.0)


# --- Gerak -----------------------------------------------------------------

## Mengarahkan kamera ke pemain. Kalau bidaknya sudah terlihat nyaman, kamera
## tidak bergerak. Kalau jauh, gambar memudar sebentar lalu berpindah, karena
## menyapu papan dengan cepat adalah pemicu mual.
func follow(p: int) -> void:
	if _whole() or (_pan == Vector3.ZERO and _chase(_anchor, _ground(p)).is_equal_approx(_anchor)):
		_follow = p
		return
	await cut(func() -> void: _follow = p)


## Memudar, menjalankan perubahan, lalu tampil lagi di sudut pandang baru.
func cut(change: Callable) -> void:
	_cuts += 1
	if _unveil:
		_unveil.kill()
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0, 0.16)
	await tw.finished
	change.call()
	_snap()
	_cuts -= 1
	if _cuts == 0:
		_unveil = create_tween()
		_unveil.tween_property(_veil, "color:a", 0.0, 0.24)


func _snap() -> void:
	if _menu_spin:
		return
	_pan = Vector3.ZERO
	# Titik pandang ditarik ke tengah papan supaya lebih banyak papan terlihat.
	_anchor = _chase(_ground(_follow) * (0.8 if _wide() else 0.86), _ground(_follow))
	var goal := _camera_goal()
	_cam_target = goal.target
	_cam_yaw = goal.yaw
	_cam_size = goal.size
	_pitch = goal.pitch
	_vel_target = Vector3.ZERO
	_vel = Vector3.ZERO
	for q in _tokens.size():
		_tokens[q].scale = Vector3.ONE * _piece()


func _whole() -> bool:
	return overview or still


## Bidak dan dadu dibesarkan saat seluruh papan terlihat.
func _piece() -> float:
	return 1.4 if _whole() else 1.15


func _ground(p: int) -> Vector3:
	return _tokens[p].position * Vector3(1, 0, 1)


## Kamera diam selama bidak ada di dalam jendela nyaman di tengah layar, dan
## bergeser secukupnya saat bidak sampai di tepinya.
func _chase(from: Vector3, at: Vector3) -> Vector3:
	var size := _follow_size()
	var vp := get_viewport().get_visible_rect().size
	var half_x := size * vp.x / vp.y * 0.26
	var depth := size / sin(FOLLOW_PITCH)
	var turn := Basis(Vector3.UP, CAM_YAW)
	var d := turn.inverse() * (at - from)
	# Bagian bawah layar tertutup tombol, jadi jendelanya lebih pendek di sana.
	var keep := Vector3(clampf(d.x, -half_x, half_x), 0, clampf(d.z, -depth * 0.2, depth * 0.1))
	return from + turn * (d - keep)


func walk(p: int, from: int, steps: int, step_time: float, on_step: Callable) -> void:
	await follow(p)
	for k in absi(steps):
		var i := posmod(from + (k + 1) * signi(steps), Board.SIZE)
		token_tile[p] = i
		await _hop(p, _slot(p, i), step_time, 0.5)
		on_step.call()
	settle(0.2)


func jump(p: int, i: int, time: float) -> void:
	await follow(p)
	token_tile[p] = i
	var to := _slot(p, i)
	var at := to * Vector3(1, 0, 1)
	if not _whole() and not _chase(_anchor, at).is_equal_approx(_anchor):
		# Tujuannya jauh: kamera pindah dulu, lalu bidak mendarat di sana.
		await cut(func() -> void: _tokens[p].position = to + Basis(Vector3.UP, side_yaw(i)) * Vector3(0, 0, 3.0))
	await _hop(p, to, time, 3.0)
	settle(0.2)


func settle(time: float) -> void:
	for q in _tokens.size():
		if game.players[q].out:
			continue
		var tw := create_tween()
		tw.tween_property(_tokens[q], "position", _slot(q, token_tile[q]), time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _hop(p: int, to: Vector3, time: float, height: float) -> void:
	var node := _tokens[p]
	var from := node.position
	var yaw0 := node.rotation.y
	var yaw1 := _heading(token_tile[p])
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		node.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * height, 0)
		node.rotation.y = lerp_angle(yaw0, yaw1, t)
		var sq := 1.0 + 0.08 * sin(t * PI)
		node.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq)) * _piece(), 0.0, 1.0, time)
	await tw.finished
	node.scale = Vector3.ONE * _piece()


## Dadu dilempar ke sisi dalam papan dekat bidak dan berhenti di angka dari mesin aturan.
func roll_dice(p: int, d1: int, d2: int, time: float) -> void:
	await follow(p)
	var i := token_tile[p]
	var side := Basis(Vector3.UP, side_yaw(i))
	var mid := tile_pos(i) + side * Vector3(0.0, 0, 2.35)
	mid.x = clampf(mid.x, -HX + T + 1.1, HX - T - 1.1)
	mid.z = clampf(mid.z, -HZ + T + 1.1, HZ - T - 1.1)
	var tws: Array[Tween] = []
	for k in 2:
		var die := _dice[k]
		var to := mid + side * Vector3((k - 0.5) * 1.52 * _piece(), 0.626 * _piece(), 0.35 * k)
		var from := to + side * Vector3(-2.5 + k, 6.5, 4.0)
		var final := Basis(Vector3.UP, (_map_yaw() if _whole() else CAM_YAW) + (0.25 if k else -0.2)) * Models.die_basis([d1, d2][k])
		var axis := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
		die.visible = true
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			var fall := minf(t / 0.55, 1.0)
			var bounce := absf(sin((t - 0.55) / 0.45 * PI * 2)) * 1.1 * (1.0 - t) * 2.0 if t > 0.55 else 0.0
			var slide := 1.0 - (1.0 - t) * (1.0 - t)
			die.position = Vector3(lerpf(from.x, to.x, slide), lerpf(from.y, to.y, fall * fall) + bounce, lerpf(from.z, to.z, slide))
			die.basis = (Basis(axis, (1.0 - slide) * 11.0) * final).scaled(Vector3.ONE * _piece()), 0.0, 1.0, time)
		tws.append(tw)
	await tws[1].finished


# --- Kamera ----------------------------------------------------------------

func _wide() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.x > s.y


## Di layar lebar peta diputar supaya sisi panjang papan mendatar.
func _map_yaw() -> float:
	return PI / 2 if _wide() else 0.0


## Tulisan di dua sisi yang dekat kamera dibalik supaya terbaca.
func _orient_labels() -> void:
	if not is_inside_tree():
		return
	var yaw := _map_yaw() if _whole() else CAM_YAW
	for i in _names.size():
		var flip := absf(angle_difference(side_yaw(i), yaw)) > PI / 2 + 0.1
		if _names[i] == null:
			continue
		_names[i].rotation.y = PI if flip else 0.0
		_signs[i].rotation.y = PI if flip else 0.0
		_names[i].position.z = 0.42 if flip else -0.2
		_signs[i].position.z = -0.2 if flip else 0.42
	for m in _marks:
		var flip := absf(angle_difference(m.get_parent().rotation.y, yaw)) > PI / 2 + 0.1
		m.rotation.y = PI if flip else 0.0
		m.position.z = absf(m.position.z) * (-1.0 if (m is Sprite3D) != flip else 1.0)


func _camera_goal() -> Dictionary:
	if _whole() or _follow < 0:
		return {"target": _pan, "yaw": _map_yaw(), "size": _fit_size() * (zoom if still else 1.0), "pitch": 1.08}
	return {"target": _anchor + _pan, "yaw": CAM_YAW, "size": _follow_size(), "pitch": FOLLOW_PITCH}


func _follow_size() -> float:
	return FOLLOW_SIZE * zoom * (0.95 if _wide() else 1.0)


## Ukuran bidang pandang supaya seluruh pulau muat selebar layar.
func _fit_size() -> float:
	var vp := get_viewport().get_visible_rect().size
	if _wide():
		return maxf((ISLAND.y * 2 + 2) * vp.y / vp.x, ISLAND.x * 2 + 8)
	return maxf((ISLAND.x * 2 + 0.6) * vp.y / vp.x, ISLAND.y * 2 + 14)


## Pegas teredam kritis: mulai pelan, berhenti pelan, tanpa hentakan.
## Mengembalikan [nilai, kecepatan].
static func _damp(from: Variant, to: Variant, vel: Variant, dt: float) -> Array:
	var w := 2.0 / CAM_SMOOTH
	var x := w * dt
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var gap: Variant = from - to
	var temp: Variant = (vel + gap * w) * dt
	return [to + (gap + temp) * e, (vel - temp * w) * e]


func _apply_quality() -> void:
	var px := Vector2(DisplayServer.window_get_size())
	var vp := get_viewport()
	vp.scaling_3d_scale = minf(1.0, sqrt(MAX_PIXELS / maxf(px.x * px.y, 1.0))) * _quality
	vp.msaa_3d = Viewport.MSAA_2X if _quality > 0.7 else Viewport.MSAA_DISABLED


## Menurunkan ketajaman 3D kalau perangkat tidak sanggup 50 frame per detik.
## Tulisan dan tombol tetap tajam karena digambar terpisah.
func _watch_speed(dt: float) -> void:
	if dt > 0.5:
		# Tab baru dibuka lagi, bukan tanda perangkat lambat.
		_frames = 0
		_frame_time = 0.0
		return
	_frame_time += dt
	if _frame_time > 0.0:
		_frames += 1
	if _frame_time < 2.0:
		return
	if _frames / _frame_time < 50.0 and _quality > 0.75:
		_quality -= 0.15
		_apply_quality()
	_frames = 0
	_frame_time = 0.0


func _process(dt: float) -> void:
	_watch_speed(dt)
	dt = minf(dt, 0.05)
	_time += dt
	if _menu_spin:
		# Hanya mengayun pelan, tidak berputar.
		_cam_yaw = CAM_YAW + (0.0 if still else sin(_time * 0.12) * 0.14)
		_cam_target = Vector3.ZERO
		_cam_size = 34.0 if _wide() else 46.0
		_pitch = 0.62
	else:
		if not _whole() and _cuts == 0:
			_anchor = _chase(_anchor, _ground(_follow))
		var goal := _camera_goal()
		var r := _damp(_cam_target, goal.target, _vel_target, dt)
		_cam_target = r[0]
		_vel_target = r[1]
		var now := Vector3(_cam_yaw, _cam_size, _pitch)
		r = _damp(now, Vector3(_cam_yaw + angle_difference(_cam_yaw, goal.yaw), goal.size, goal.pitch), _vel, dt)
		_cam_yaw = r[0].x
		_cam_size = r[0].y
		_pitch = r[0].z
		_vel = r[1]
	var dist := _cam_size / (2.0 * tan(deg_to_rad(_cam.fov / 2)))
	var dir := Basis(Vector3.UP, _cam_yaw) * Vector3(0, sin(_pitch), cos(_pitch))
	_cam.position = _cam_target + dir * dist
	_cam.look_at(_cam_target)
	# Menu layar lebar ada di kiri, jadi papan digeser ke kanan.
	var vp := get_viewport().get_visible_rect().size
	_cam.h_offset = -_cam_size * vp.x / vp.y * 0.18 if _menu_spin and _wide() else 0.0
	if _ring.visible:
		_ring.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 5))
	_pointer.visible = game != null and game.phase != RintisGame.Phase.OVER and not _tokens.is_empty()
	if _pointer.visible:
		var a := game.current
		_pointer.position = _tokens[a].position + Vector3(0, 1.75 * _piece() + 0.15 * sin(_time * 4), 0)
		_pointer.rotation.y = _time * 1.6


func pan(screen_delta: Vector2) -> void:
	var k := _cam_size / get_viewport().get_visible_rect().size.y
	var b := Basis(Vector3.UP, _cam_yaw)
	_pan -= b * Vector3(screen_delta.x * k, 0, screen_delta.y * k / sin(_pitch))
	_pan = _pan.limit_length(24)


## Posisi layar tepat di atas bidak pemain.
func token_screen(p: int) -> Vector2:
	return _cam.unproject_position(_tokens[p].position + Vector3(0, 1.6, 0))


## Petak (termasuk lahannya) di bawah titik layar, -1 bila tidak ada.
func pick(screen: Vector2) -> int:
	var o := _cam.project_ray_origin(screen)
	var dir := _cam.project_ray_normal(screen)
	if dir.y >= 0:
		return -1
	var hit := o - dir * (o.y / dir.y)
	for i in Board.SIZE:
		var q := Basis(Vector3.UP, -side_yaw(i)) * (hit - tile_pos(i))
		if absf(q.x) <= T / 2 and q.z <= T / 2 and q.z >= -T / 2 - DEPTH:
			return i
	return -1
