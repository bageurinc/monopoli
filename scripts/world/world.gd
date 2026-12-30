class_name World
extends Node3D
## Papan 3D: pulau, lahan, bidak, dadu, dan kamera yang mengikuti giliran.
## Tidak memuat aturan; hanya menampilkan RintisGame.

const Royal := preload("res://scripts/world/royal.gd")
const Avatar := preload("res://scripts/world/avatar.gd")
const RADIUS := 11.5
const SHORE := RADIUS + 5.2
const T := 2.2
const DEPTH := 3.5
const HX := 7 * T / 2
const HZ := 11 * T / 2
const ISLAND := Vector2(HX + DEPTH + 0.7, HZ + DEPTH + 0.7)
## Lebar air di sekeliling pulau, juga lebar sungai yang menyusurinya.
const WATER := 3.2

const FOLLOW_SIZE := 21.0
const FOLLOW_PITCH := 0.68
## Arah kamera saat bermain selalu tetap. Kamera yang ikut berputar di tiap
## sudut papan membuat pusing.
const CAM_YAW := PI / 4
## Batas piksel 3D per frame. Layar besar atau Retina bisa empat kali lebih.
const MAX_PIXELS := 2.6e6
const Groves := preload("res://scripts/world/groves.gd")
const PRESETS := {"Rendah": Vector2(0.45, 0.65), "Sedang": Vector2(0.55, 0.85), "Tinggi": Vector2(0.7, 1.0)}
static var DEFAULT_GRAPHICS := "Sedang" if OS.has_feature("mobile") or OS.has_feature("web") else "Tinggi"
## Waktu redam kamera, dalam detik.
const CAM_SMOOTH := 0.45
## Selama jari menggeser atau mencubit, kamera mengikuti hampir seketika.
const GRAB_SMOOTH := 0.08
const OVERVIEW_SIZE := 56.0

const PUFFS := 16
const GROUND := Color("97603c")
const PRICE := Color("b4541f")
const PLATE := Color("f4e5c8")

## Untuk suara. Berupa sinyal supaya putus sendiri saat layar permainan ditutup.
signal knocked
signal stepped
signal thrown(power: float)

var game: RintisGame
var map: Board
var _scenery: Node3D
var _crowd: Crowd
const PREVIEW_SPLIT := 2100.0
var previewing := false
var preview_yaw := CAM_YAW
var preview_pan := Vector3.ZERO
var token_tile: Array[int] = []
var highlight := -1:
	set = _set_highlight
var overview := false:
	set(v):
		if overview == v:
			return
		overview = v
		_reset_view()
		if is_inside_tree():
			for q in _tokens.size():
				create_tween().tween_property(_tokens[q], "scale", Vector3.ONE * _piece(), 0.35)
## Mode kamera diam: seluruh papan terlihat dan kamera tidak pernah bergerak
## sendiri.
var still := false:
	set(v):
		still = v
		_orient_labels()
## Perbesaran saat kamera mengikuti bidak.
var zoom := 1.0
## Perbesaran saat seluruh papan terlihat. 1 berarti papan penuh.
var map_zoom := 1.0

var _tokens: Array[Avatar] = []
var _plates: Array[MeshInstance3D] = []
var _signs: Array[Label3D] = []
var _names: Array[Label3D] = []
## Ikon dan nama petak yang tidak bisa dibeli.
var _marks: Array[Node3D] = []
var _buildings: Array[MeshInstance3D] = []
var _landmarks: Array[MeshInstance3D] = []
var _plinths: Array[MeshInstance3D] = []
var _band_icons: Array[Sprite3D] = []
## Semua yang bergantung pada papan yang dipakai, diganti saat mode berubah.
var _tiles_root: Node3D
var _flags: Array[MeshInstance3D] = []
var _dice: Array[MeshInstance3D] = []
var _cup: MeshInstance3D
## Skin lemparan pemain di perangkat ini; bot selalu memakai kayu.
var skin := "kayu":
	set(value):
		skin = value
		# Dimuat sekarang supaya lemparan pertama tidak tersendat.
		Models.die(skin)
		Models.dice_cup(skin)
## Skin petak, lihat Models.BOARD_SKINS. Dibaca saat petak ditata.
var board_skin := "kayu"
var _ring: MeshInstance3D
var _pointer: Node3D
## Petak tujuan bidak yang sedang bergerak, -1 bila tidak ada.
var _dest := -1
var _pin: MeshInstance3D
var _spot: MeshInstance3D
var _fountains: Array[MeshInstance3D] = []
var _puffs: MultiMesh
var _rocket: Node3D
var _cam: Camera3D
var _cam_target := Vector3.ZERO
var _cam_yaw := CAM_YAW
var _cam_size := OVERVIEW_SIZE
var _pitch := FOLLOW_PITCH
var _vel_target := Vector3.ZERO
## Kecepatan sudut, ukuran pandang, dan kemiringan kamera.
var _vel := Vector3.ZERO
var _follow := -1
## Lokasi pembangunan yang sedang didekati kamera, INF bila tidak ada.
var _focus := Vector3.INF
var _pan := Vector3.ZERO
var _grab := 0.0
var _yaw_step := 0
var _yaw_drag := 0.0
var _veil: ColorRect
var _cuts := 0
var _unveil: Tween
var _menu_spin := true
var _building_cache := {}
var _flag_cache := {}
var _time := 0.0
var _shake := 0.0
var _sun := DirectionalLight3D.new()
var graphics := DEFAULT_GRAPHICS
var _quality: float = PRESETS[graphics].y
var _fast_windows := 0
var _env := Environment.new()
var _water: ShaderMaterial
var _park: Groves
var _road_trees: Groves
var _frames := 0
var _frame_time := -3.0


func _ready() -> void:
	_build_environment()
	use_board(Board.of(Board.QUICK))
	_build_markers()
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(GROUND, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_veil)
	get_viewport().size_changed.connect(_orient_labels)
	get_viewport().size_changed.connect(_apply_quality)
	_apply_quality()
	_orient_labels()
	# Semua bangunan dibuat di awal supaya tidak tersendat di tengah permainan.
	for level in Board.MAX_LEVEL:
		for cluster in Board.CLUSTERS.size():
			_building(level, cluster)
	for k in 2:
		var d := MeshInstance3D.new()
		d.mesh = Models.die()
		d.visible = false
		d.scale = Vector3.ONE * 1.15
		add_child(d)
		_dice.append(d)
	_cup = MeshInstance3D.new()
	_cup.mesh = Models.dice_cup()
	_cup.visible = false
	add_child(_cup)


# --- Geometri papan --------------------------------------------------------

func tile_pos(i: int) -> Vector3:
	if map.royal:
		return Vector3.FORWARD.rotated(Vector3.UP, side_yaw(i)) * RADIUS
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
func side_yaw(i: int) -> float:
	if map.royal:
		return -TAU * i / Board.SIZE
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
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	var sunset := ProceduralSkyMaterial.new()
	sunset.sky_top_color = Color("39497c")
	sunset.sky_horizon_color = Color("ffab78")
	sunset.sky_curve = 0.23
	sunset.ground_horizon_color = sunset.sky_horizon_color
	sunset.ground_bottom_color = Color("493546")
	sunset.sun_angle_max = 12.0
	sunset.sun_curve = 0.12

	var env := _env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sunset
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("ccdafa")
	env.ambient_light_sky_contribution = 0.35
	env.ambient_light_energy = 0.55 if forward else 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88 if forward else 0.82
	env.glow_intensity = 0.45 if forward else 0.16
	env.glow_hdr_threshold = 1.1
	# Kamera berjarak 75 unit, jadi kabut biasa di web memucatkan seluruh papan.
	if forward:
		env.ssao_radius = 0.52
		env.ssao_intensity = 1.6
		env.volumetric_fog_length = 125.0
		env.volumetric_fog_density = 0.0012
		env.volumetric_fog_albedo = Color("ffcfad")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun.light_energy = 1.42 if forward else 0.65
	_sun.light_angular_distance = 1.5 if forward else 0.0
	_sun.shadow_opacity = 0.74
	_sun.shadow_blur = 1.4
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 130
	_sun.shadow_bias = 0.05
	add_child(_sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 1.0
	_cam.far = 260
	add_child(_cam)
	_cam.make_current()


func _build_scenery() -> void:
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(240, 240)
	sea.mesh = pm
	sea.position.y = -1.1
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/world/water.gdshader")
	_water = sm
	sm.set_shader_parameter("simple", graphics != "Tinggi")
	sm.set_shader_parameter("island", ISLAND)
	sm.set_shader_parameter("width", WATER)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.material_override = sm
	_scenery.add_child(sea)

	if map.royal:
		sm.set_shader_parameter("radius", SHORE)
		_scenery.add_child(Royal.island(SHORE))
		var ships := Fleet.new(Vector2.ONE * (SHORE + WATER / 2))
		ships.position.y = -1.1
		_scenery.add_child(ships)
		return
	var k := MeshKit.new()
	k.coarse = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	# Badan pulau, lalu pita batik di dalam bibirnya yang selebar 0,14.
	_model("pulau_modern")
	for side in [-1.0, 1.0]:
		_batik(Vector3(0, -0.05, side * (ISLAND.y - 0.44)), Vector2(ISLAND.x * 2 - 0.28, 0.6))
		_batik(Vector3(side * (ISLAND.x - 0.44), -0.05, 0), Vector2(0.6, ISLAND.y * 2 - 1.48))
	# Empat tanjung di luar jalur petak. Sisakan ruang untuk ikon sudut.
	for x in [-1, 1]:
		for z in [-1, 1]:
			var tip := Vector3(x * (ISLAND.x - 1.65), 0, z * (ISLAND.y - 1.65))
			k.dome(tip, 1.55, Color("749c39"), 0.54, false, 10)
			if x == -1 and z == -1:
				k.lathe(tip, [Vector2(1.65, 0), Vector2(1.14, 1.1), Vector2(0.54, 3.25), Vector2(0.38, 3.12)], 10, Color("865039"))
				k.cyl(tip + Vector3.UP * 3.10, 0.39, 0.04, Ui.ORANGE, 10)
			for j in 22:
				var angle := TAU * j / 22
				var p := tip + Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(1.05, 1.62)
				p.y = 0.24
				_park.plant(k.xf, p, rng.randf_range(0.6, 1.15), j)
	# Kartu di meja, di luar jalur sungai.
	for side in [-1, 1]:
		for j in 3:
			k.at(Vector3(side * (4 + j * 2.5), -1.1 + j * 0.08, side * (ISLAND.y + 9.2 - j * 0.4)), side * (0.5 - j * 0.25))
			k.box(Vector3.ZERO, Vector3(3.4, 0.08, 4.8), Ui.CREAM)
			k.box(Vector3.UP * 0.08, Vector3(3.05, 0.02, 4.45), [Ui.BLUE, Ui.CORAL, Ui.GREEN][j])
			k.cyl(Vector3.UP * 0.1, 0.91, 0.03, Ui.SAND, 18)
			k.palm(Vector3.UP * 0.13, 0.8)
	_scenery.add_child(k.node())
	var fleet := Fleet.new(ISLAND + Vector2.ONE * WATER / 2)
	fleet.position.y = -1.1
	_scenery.add_child(fleet)


func _model(id: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Models.scenery(id)
	_scenery.add_child(m)
	return m


## Pita batik kawung mendatar.
func _batik(pos: Vector3, size: Vector2, cloth := Color("5a3a22"), thread := Color("eccf9c")) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	m.mesh = pm
	m.position = pos
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/world/batik.gdshader")
	mat.set_shader_parameter("motif", preload("res://assets/paper/batik_kawung.svg"))
	mat.set_shader_parameter("cloth", cloth)
	mat.set_shader_parameter("thread", thread)
	mat.set_shader_parameter("size", minf(size.x, size.y))
	m.material_override = mat
	_scenery.add_child(m)


## Menata ulang petak bila papannya berbeda dari yang sedang tampil.
func use_board(board: Board) -> void:
	if map == board:
		return
	var change_theme := map == null or map.map_id != board.map_id
	map = board
	if change_theme:
		_sun.rotation_degrees = Vector3(-27 if map.royal else -33, 122, 0)
		_sun.light_color = Color("ffbf82") if map.royal else Color("ffdaaa")
		if _scenery:
			_scenery.free()
			_crowd = null
		_scenery = Node3D.new()
		add_child(_scenery)
		_fountains.clear()
		_park = Groves.new()
		_build_scenery()
		_scenery.add_child(preload("res://scripts/world/traffic.gd").new(map.royal))
		if not map.royal:
			_build_center()
		_scenery.add_child(_park)
	if _tiles_root:
		_tiles_root.free()
	_tiles_root = Node3D.new()
	add_child(_tiles_root)
	for list: Array in [_plates, _signs, _names, _marks, _buildings, _landmarks, _plinths, _band_icons, _flags]:
		list.clear()
	_road_trees = Groves.new()
	_build_tiles()
	_tiles_root.add_child(_road_trees)
	_orient_labels()


func _build_tiles() -> void:
	var road := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	var plate_mesh := Models.tile(board_skin, map.map_id)
	for i in Board.SIZE:
		var pos := tile_pos(i)
		var yaw := side_yaw(i)
		var def := map.tiles[i]
		var frame := Node3D.new()
		frame.position = pos
		frame.rotation.y = yaw
		_tiles_root.add_child(frame)
		# Pelat petak; warna mukanya berubah saat dimiliki.
		var plate := MeshInstance3D.new()
		plate.mesh = plate_mesh
		frame.add_child(plate)
		_plates.append(plate)
		_paint(i, _plate_color(i))
		road.at(pos, yaw)
		if map.royal:
			var region := Board.SIDES.find_custom(func(bounds: Vector2i) -> bool: return i >= bounds.x and i <= bounds.y)
			if region >= 0:
				road.box(Vector3(0, 0, 1.24), Vector3(1.95, 0.09, 0.2), Royal.BANNERS[region])
			for sign_x in [-1, 1]:
				_road_trees.plant(road.xf, Vector3(1.19 * sign_x, 0, -3.5), rng.randf_range(0.6, 1.15), i + sign_x + 1)
		elif is_corner(i):
			for j in 6:
				var p := Vector3(-1.6 - j * 0.55, 0, -0.54)
				_road_trees.plant(road.xf, p, rng.randf_range(0.6, 1.15), j)
				_road_trees.plant(road.xf, Vector3(p.z, 0, p.x), rng.randf_range(0.6, 1.15), j + 2)
		else:
			_road_trees.plant(road.xf, Vector3(-0.86, 0, -4.27), rng.randf_range(0.6, 1.15), i)
			_road_trees.plant(road.xf, Vector3(0.75, 0, -4.19), 0.75, 2)
		if map.is_ownable(i):
			# Pita kluster di sisi luar petak.
			road.box(Vector3(0, 0.05, -0.8), Vector3(1.98, 0.05, 0.38), map.tile_color(i))
			var mark := _icon(frame, map.tile_icon(i), Vector3(0, 0.115, -0.8), 0.36)
			_band_icons.append(mark)
			_names.append(_text(frame, def.name, Vector3(0, 0.11, -0.2), 66, Ui.INK, 1.85))
			var price := _text(frame, "%d %s" % [def.price, map.unit], Vector3(0, 0.11, 0.42), 74, PRICE, 1.8)
			_signs.append(price)
		else:
			_names.append(null)
			_signs.append(null)
			_marks.append(_icon(frame, def.icon, Vector3(0, 0.1, -0.18), 1.35))
			_marks.append(_text(frame, def.name, Vector3(0, 0.11, 0.76), 52, Color.WHITE, 1.8))
		# Lahan di luar petak.
		var lot := MeshInstance3D.new()
		lot.mesh = Royal.landmark(def.name) if map.royal else Models.landmark(def.name)
		if map.royal and is_corner(i):
			lot.position = Vector3(0, 0, -2.86)
		elif is_corner(i):
			# Sudut menghadap diagonal ke dalam papan.
			lot.position = Vector3(-T / 2 - 1.55, 0, -T / 2 - 1.55)
			lot.rotation.y = PI / 4
			lot.scale = Vector3.ONE * 1.05
		else:
			lot.position = Vector3(0, 0, -T / 2 - 0.92)
			lot.scale = Vector3.ONE * 1.02
			road.box(Vector3(0, -0.06, -T / 2 - DEPTH / 2), Vector3(T - 0.12, 0.08, DEPTH - 0.1), Color("a7c755"))
		frame.add_child(lot)
		_landmarks.append(lot)
		var base := MeshInstance3D.new()
		base.position = lot.position
		base.visible = false
		frame.add_child(base)
		_plinths.append(base)
		var b := MeshInstance3D.new()
		b.position = Vector3(0, 0, -T / 2 - 2.68)
		frame.add_child(b)
		_buildings.append(b)
		if def.kind == Board.Kind.CITY:
			base.mesh = Models.plinth(map.tile_color(i))
			_show_level(i, 0)
		elif not is_corner(i) and not map.royal:
			_road_trees.plant(road.xf, Vector3(-0.55, 0, -T / 2 - 2.6), 1.2, 3)
			_road_trees.plant(road.xf, Vector3(0.4, 0, -T / 2 - 2.9), 1.1, 1)
		var f := MeshInstance3D.new()
		f.position = Vector3(0.92, 0, -T / 2 - 0.2)
		f.visible = false
		frame.add_child(f)
		_flags.append(f)
	road.home()
	_tiles_root.add_child(road.node())


func _build_markers() -> void:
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
	_spot = MeshInstance3D.new()
	_spot.visible = false
	add_child(_spot)
	_pin = MeshInstance3D.new()
	_pin.visible = false
	add_child(_pin)


## Alun-alun: taman, air mancur, pohon beringin, gerobak, dan roket "Rintis".
func _build_center() -> void:
	var k := MeshKit.new()
	var w := 5 * T
	var d := 9 * T
	k.box(Vector3(0, -0.08, 0), Vector3(w - 0.1, 0.12, d - 0.1), Color("96b266"))
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			k.box(Vector3(s * 2.95, 0.0, t * 5.9), Vector3(3.9, 0.12, 6.6), Color("91ab57"))
			k.box(Vector3(s * 2.95, 0.0, t * 5.9), Vector3(4.1, 0.07, 6.8), Color("f8efdc"))
	# Ubin melingkar mengelilingi roket.
	k.cyl(Vector3(0, 0.0, 0), 3.9, 0.07, Color("f8efdc"), 24)
	k.cyl(Vector3(0, 0.02, 0), 3.6, 0.07, Color("d98e4a"), 24)
	k.cyl(Vector3(0, 0.04, 0), 2.9, 0.07, Color("f6e8c8"), 24)
	for a in 8:
		k.at(Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 3.25, -a * TAU / 8)
		k.box(Vector3(0, 0.05, 0), Vector3(0.35, 0.08, 0.9), Color("c8553d"))
	k.home()
	_model("panggung_rintis")
	_rocket = _model("roket_rintis")
	# Uap di kaki roket dipisah ke MultiMesh supaya bisa bergulung dan naik.
	var puff_kit := MeshKit.new()
	puff_kit.dome(Vector3.ZERO, 1.0, Color("fffdf8"), 0.8, true, 8)
	_puffs = MultiMesh.new()
	_puffs.transform_format = MultiMesh.TRANSFORM_3D
	_puffs.mesh = puff_kit.mesh()
	_puffs.instance_count = PUFFS
	var puffs_node := MultiMeshInstance3D.new()
	puffs_node.multimesh = _puffs
	_scenery.add_child(puffs_node)
	# Dua kolam teratai dengan air mancur yang menyembur naik-turun.
	var spout_kit := MeshKit.new()
	spout_kit.dome(Vector3.ZERO, 0.32, Color("cfe6e2"), 1.3, false, 8)
	var spout_mesh := spout_kit.mesh()
	for t in [-1.0, 1.0]:
		var c := Vector3(-1.85 * t, 0, 6.0 * t)
		k.cyl(c, 1.35, 0.26, Color("cfc8ba"), 14)
		k.cyl(c + Vector3(0, 0.1, 0), 1.15, 0.18, MeshKit.POND, 14)
		k.cyl(c, 0.3, 0.7, Color("fbf6ec"), 8)
		k.cyl(c + Vector3(0, 0.7, 0), 0.55, 0.1, Color("fbf6ec"), 10)
		var spout := MeshInstance3D.new()
		spout.mesh = spout_mesh
		spout.position = c + Vector3(0, 0.75, 0)
		_scenery.add_child(spout)
		_fountains.append(spout)
		_fountain_spray(c + Vector3(0, 1.05, 0))
		for a in 4:
			k.dome(c + Vector3(cos(a * 1.6), 0.27, sin(a * 1.6)) * 0.85 + Vector3(0, 0.1, 0), 0.13, Color("e07a9b"), 0.8, false, 5)
		# Beringin besar.
		var b := Vector3(1.85 * t, 0.1, 5.6 * t)
		k.cyl(b, 0.35, 1.2, Color("8a5a34"), 7, 0.25)
		k.tag = MeshKit.LEAFY
		k.dome(b + Vector3(0, 0.95, 0), 1.3, Color("6f9f45"), 0.72, true, 10)
		k.dome(b + Vector3(0.6, 1.45, 0.3), 0.85, Color("86b257"), 0.8, true, 9)
		k.dome(b + Vector3(-0.7, 1.2, -0.2), 0.8, Color("7aa84c"), 0.8, true, 9)
		k.tag = 0.0
		k.box(b + Vector3(0, -0.02, 1.6 * t), Vector3(1.1, 0.3, 0.35), Color("a8733f"))
		_cart(k, Vector3(2.8 * t, 0.06, 2.9 * t), Color("2a6f97") if t > 0 else Color("c8553d"))
		_cart(k, Vector3(-2.7 * t, 0.12, 3.3 * t), Color("e9a23b") if t > 0 else Color("7b4b94"))
	# Kampung di kedua ujung taman, jauh dari jalur pejalan kaki.
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for side in [-1, 1]:
		for j in 6:
			var x := (j - 2.5) * 1.32
			k.at(Vector3(x, 0.12, side * rng.randf_range(7.95, 8.4)), (PI if side > 0 else 0.0) + rng.randf_range(-0.22, 0.22))
			k.box(Vector3.ZERO, Vector3(0.89, 0.56, 0.83), Ui.SAND)
			k.hip(Vector3.UP * 0.56, Vector3(1.12, 0.43, 1.06), [Ui.CORAL, Color("ad5131"), Color("368d92")][j % 3], 0.32)
			k.box(Vector3(0, 0, 0.42), Vector3(0.25, 0.4, 0.06), Ui.INK)
		k.home()
		for j in 14:
			var p := Vector3(rng.randf_range(3.65, 4.56), 0.12, side * rng.randf_range(4.15, 8.9))
			_park.plant(k.xf, p, rng.randf_range(0.6, 1.15), j)
			_park.plant(k.xf, Vector3(-p.x, p.y, p.z), rng.randf_range(0.6, 1.15), j)
	var shirts: Array[Color] = [Color("c8553d"), Color("2a6f97"), Color("e9a23b"), Color("7b4b94"), Color("2ba39b"), Color("e07a9b")]
	_crowd = Crowd.new(shirts)
	_scenery.add_child(_crowd)
	# Semak bunga rendah di tepi taman, tidak menghalangi dadu.
	for j in 40:
		var s := -1.0 if j % 2 else 1.0
		k.dome(Vector3(s * 4.75, 0.1, -9.0 + j * 0.46), 0.17, shirts[j % 6] if j % 3 else Color("7aa84c"), 0.8, false, 6)
	_scenery.add_child(k.node())
	for side in [-1.0, 1.0]:
		_batik(Vector3(0, 0.05, side * (d / 2 - 0.35)), Vector2(w - 0.1, 0.5), Color("9c3f2c"))
		_batik(Vector3(side * (w / 2 - 0.35), 0.05, 0), Vector2(0.5, d - 1.2), Color("9c3f2c"))
	_animate_center()


## Percikan kecil air mancur di kedua kolam alun-alun.
func _fountain_spray(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := SphereMesh.new()
	q.radius = 0.055
	q.height = 0.14
	q.radial_segments = 6
	q.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mat
	p.mesh = q
	p.amount = 34
	p.lifetime = 0.95
	p.preprocess = 0.95
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 2.4
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0, -6.5, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	g.colors = PackedColorArray([Color("f4fcfb"), Color("a6dce2"), Color("5fb0bd")])
	p.color_ramp = g
	p.position = pos
	_scenery.add_child(p)


func _animate_center() -> void:
	for i in _fountains.size():
		# Dua irama yang tidak sefase, supaya semburannya tidak seperti memompa.
		var pulse := 0.6 * sin(_time * 1.7 + i * 2.0) + 0.4 * sin(_time * 2.9 + i)
		_fountains[i].scale = Vector3(1.0 - 0.05 * pulse, 0.95 + 0.13 * pulse, 1.0 - 0.05 * pulse)
	# Roket melayang pelan seperti menunggu berangkat.
	var lift := 0.5 + 0.5 * sin(_time * 0.9)
	_rocket.position.y = 0.1 + 0.32 * lift
	_rocket.rotation = Vector3(0.018 * sin(_time * 0.7), 0.10 * sin(_time * 0.31), 0.018 * sin(_time * 0.93 + 1.0))
	for a in PUFFS:
		var f := fposmod(_time * 0.16 + a / float(PUFFS), 1.0)
		# Muncul dari kaki roket, mengembang sambil naik, lalu menyusut habis.
		var out := 1.0 - (1.0 - f) * (1.0 - f)
		var ang := a * 2.399 + f * 0.7
		var pos := Vector3(cos(ang), 0, sin(ang)) * (0.65 + 1.25 * out) + Vector3(0, 0.45 + 0.9 * f * f + 0.15 * out, 0)
		var s := (0.42 + 0.1 * (a % 3)) * smoothstep(0.0, 0.3, f) * (1.0 - smoothstep(0.55, 1.0, f))
		var squash := 1.0 + 0.08 * sin(_time * 1.6 + a)
		_puffs.set_instance_transform(a, Transform3D(Basis(Vector3.UP, a + f).scaled(Vector3(s, s / squash, s) * squash + Vector3.ONE * 0.001), pos))


func _cart(k: MeshKit, p: Vector3, color: Color) -> void:
	k.at(p, p.x, 1.25)
	k.box(Vector3(0, 0.18, 0), Vector3(0.9, 0.42, 0.5), color)
	k.box(Vector3(0, 0.6, 0), Vector3(0.7, 0.28, 0.36), Color("dbe9e2"))
	for x in [-0.4, 0.4]:
		k.box(Vector3(x, 0.6, 0), Vector3(0.05, 0.6, 0.05), Models.WOOD)
		k.cyl(Vector3(x * 0.6, 0.0, 0.26), 0.14, 0.2, Models.DARK, 8)
	for j in 5:
		k.box(Vector3(-0.44 + j * 0.22, 1.2, 0), Vector3(0.22, 0.08, 0.75), color if j % 2 else Color("f8efdc"))
	k.person(Vector3(0.75, 0, 0), color)
	k.home()


func _icon(parent: Node3D, icon_name: String, pos: Vector3, size: float) -> Sprite3D:
	var icon := Sprite3D.new()
	icon.texture = Ui.icon(icon_name)
	icon.axis = Vector3.AXIS_Y
	icon.pixel_size = size / 96
	icon.position = pos
	parent.add_child(icon)
	return icon


func _text(parent: Node3D, text: String, pos: Vector3, fs: int, color: Color, max_w: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Ui.font(700)
	l.font_size = fs
	l.outline_size = 0
	l.modulate = color
	_fit_text(l, max_w)
	l.position = pos
	l.rotation.x = -PI / 2
	parent.add_child(l)
	return l


func _fit_text(l: Label3D, max_w: float) -> void:
	var w := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x
	l.pixel_size = minf(0.0062, max_w / maxf(w, 1.0))


## Hanya muka petak yang berganti warna; bingkainya milik skin.
func _paint(i: int, color: Color) -> void:
	var plate := _plates[i]
	plate.set_surface_override_material((plate.mesh as ArrayMesh).surface_find_by_name("muka"), MeshKit.material(color))


func _building(level: int, cluster: int) -> ArrayMesh:
	var key := [map.map_id, level, cluster]
	if not _building_cache.has(key):
		var accent: Color = Board.CLUSTERS[cluster].color
		_building_cache[key] = Royal.building(level, accent) if map.royal else Models.building(level, accent)
	return _building_cache[key]


## Landmark kota berupa maket polos sampai pemiliknya membangunnya.
func _show_level(i: int, level: int) -> void:
	var done := level >= Board.MAX_LEVEL
	_buildings[i].mesh = _building(mini(level, Board.MAX_LEVEL - 1), map.tiles[i].cluster)
	_landmarks[i].material_override = null if done or map.royal else MeshKit.material(Color.WHITE, true)
	_landmarks[i].position.y = 0.18 if done else 0.0
	_landmarks[i].scale = Vector3.ONE * (1.12 if done else 0.95)
	_plinths[i].visible = done


func _plate_color(i: int) -> Color:
	match map.tiles[i].kind:
		Board.Kind.START: return Color("5b8e3e")
		Board.Kind.SERVER: return Color("6a5a9c")
		Board.Kind.REST: return Color("9a6238")
		Board.Kind.HACKED: return Color("b8442f")
		Board.Kind.FEE: return Color("7d6bab")
		Board.Kind.CARD: return Color("2f86ad") if map.tiles[i].deck == "inovasi" else Color("dd8f27")
	return PLATE.lerp(map.tile_color(i), 0.32) if map.is_ownable(i) else PLATE


# --- Keadaan permainan -----------------------------------------------------

func setup(g: RintisGame) -> void:
	previewing = false
	_unmark()
	highlight = -1
	game = g
	use_board(g.board)
	for t in _tokens:
		t.queue_free()
	_tokens.clear()
	token_tile.clear()
	for p in g.players:
		token_tile.append(p.pos)
	for p in g.players.size():
		var player: Dictionary = g.players[p]
		var m := Avatar.new(player.char, Ui.PLAYER_COLORS[player.token], map.royal)
		m.idle(_time, p)
		m.scale = Vector3.ONE * _piece()
		add_child(m)
		_tokens.append(m)
	for p in _tokens.size():
		_tokens[p].position = _slot(p, token_tile[p])
		_tokens[p].rotation.y = _heading(p)
		_tokens[p].visible = not g.players[p].out
	_focus = Vector3.INF
	for i in Board.SIZE:
		sync_tile(i)
	for d in _dice:
		d.visible = false
	_cup.visible = false
	_menu_spin = false
	overview = false
	_follow = g.current
	_yaw_step = 0
	_yaw_drag = 0.0
	_reset_view()
	_orient_labels()
	_snap()


## Mode latar untuk menu: kamera berputar pelan mengelilingi pulau.
func show_menu(board := Board.of(Board.QUICK)) -> void:
	game = null
	previewing = false
	use_board(board)
	_menu_spin = true
	_unmark()
	highlight = -1
	_pointer.visible = false
	for t in _tokens:
		t.visible = false
	for d in _dice:
		d.visible = false
	_cup.visible = false
	for i in Board.SIZE:
		_flags[i].visible = false
		_paint(i, _plate_color(i))
		if map.tiles[i].kind == Board.Kind.CITY:
			_show_level(i, (i * 7) % 5)
		if _signs[i]:
			_names[i].modulate = Ui.INK
			_signs[i].modulate = PRICE
			_signs[i].text = "%d %s" % [map.tiles[i].price, map.unit]


func sync_tile(i: int) -> void:
	if not map.is_ownable(i):
		return
	var t := game.tiles[i]
	var def := map.tiles[i]
	var color := _plate_color(i)
	if t.owner >= 0:
		var pc := Ui.PLAYER_COLORS[game.players[t.owner].token]
		color = pc.darkened(0.45) if t.pawned else pc
		if not _flag_cache.has(pc):
			_flag_cache[pc] = Models.flag(pc)
		_flags[i].mesh = _flag_cache[pc]
	_names[i].modulate = Color.WHITE if t.pawned else Ui.INK
	_signs[i].modulate = PRICE if t.owner < 0 else (Color.WHITE if t.pawned else Ui.INK)
	_signs[i].text = "%d %s" % [def.price, map.unit] if t.owner < 0 else ("Gadai" if t.pawned else "Sewa %d" % game.rent(i))
	_fit_text(_signs[i], 1.8)
	_flags[i].visible = t.owner >= 0
	_paint(i, color)
	if def.kind == Board.Kind.CITY:
		_show_level(i, t.level)


## Kertas yang bisa dirakit: atur parameter grow dari 0 sampai 1.
static func growing(blank := false) -> ShaderMaterial:
	var m := MeshKit.material(Color.WHITE, blank).duplicate() as ShaderMaterial
	m.set_shader_parameter("grow", 0.0)
	return m


func _assemble(node: MeshInstance3D, blank: bool, from: float, to: float, time: float) -> void:
	var m := growing(blank)
	m.set_shader_parameter("grow", from)
	node.material_override = m
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: m.set_shader_parameter("grow", t), from, to, time)
	await tw.finished


func quake() -> void:
	if not still:
		_shake = 1.45


func flood() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * SHORE * 2 if map.royal else ISLAND * 2
	water.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.08, 0.58, 0.78, 0.54)
	mat.roughness = 0.12
	water.material_override = mat
	water.position.y = -1.1
	_scenery.add_child(water)
	var tw := water.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(water, "position:y", 0.34, 1.0)
	tw.tween_property(water, "position:y", 0.24, 0.5)
	tw.tween_property(water, "position:y", 0.38, 0.45)
	tw.tween_property(water, "position:y", -1.1, 0.9)
	tw.tween_callback(water.queue_free)


## Kota naik dari tingkat old ke tingkatnya sekarang: perancah berdiri, bangunan
## lama dibongkar, bangunan baru dirakit dari bawah, lalu perancah diturunkan.
## close mendekatkan kamera; sinyal knocked dikirim tiap palu berbunyi.
func build_up(i: int, old: int, pace: float, close: bool, ruined := false) -> void:
	var g := game
	var level: int = g.tiles[i].level
	var landmark := level == Board.MAX_LEVEL
	var node := _landmarks[i] if landmark else _buildings[i]
	var was := 0 if landmark else mini(old, Board.MAX_LEVEL - 1)
	if not landmark:
		node.mesh = _building(was, map.tiles[i].cluster)
	await visit(node.global_position, close and level > old)
	if game != g:
		return
	highlight = i
	if level < old:
		if ruined:
			_scraps(node.global_position + Vector3.UP * 0.5, map.tile_color(i))
			var tw := node.create_tween()
			tw.tween_property(node, "rotation:z", 0.14, 0.12 * pace)
			tw.tween_property(node, "scale:y", 0.04, 0.36 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await tw.finished
			if is_instance_valid(node):
				node.scale.y = 1.0
				node.rotation.z = 0.0
			if game == g:
				sync_tile(i)
			return
		# Dijual: bagiannya dilepas satu per satu.
		if old == Board.MAX_LEVEL:
			node = _landmarks[i]
		await _assemble(node, false, 0.999, 0.0, 0.6 * pace)
		if game != g:
			return
		node.material_override = null
		sync_tile(i)
		return
	var next: Mesh = node.mesh if landmark else _building(level, map.tiles[i].cluster)
	var site := Construction.new(next.get_aabb().size, level >= 3, pace)
	node.get_parent().add_child(site)
	site.position = node.position * Vector3(1, 0, 1)
	site.raise(true, 0.5 * pace)
	await _assemble(node, landmark, 0.999, 0.0, 0.5 * pace)
	if game != g:
		_abandon(site)
		return
	site.dust()
	sync_tile(i)
	var time := (2.0 if landmark else 1.3) * pace
	var knocks := create_tween()
	for k in 3:
		knocks.tween_callback(knocked.emit)
		knocks.tween_interval(time / 3)
	await _assemble(node, false, 0.0, 0.999, time)
	if game != g:
		_abandon(site)
		return
	node.material_override = null
	_scraps(node.global_position + Vector3(0, 0.6, 0), map.tile_color(i))
	await site.raise(false, 0.35 * pace)
	_abandon(site)
	if game == g and _focus.is_finite():
		await get_tree().create_timer(0.5 * pace).timeout
		if game == g:
			await follow(_follow)


## Papan bisa sudah diganti kalau pemain keluar di tengah pembangunan.
func _abandon(site: Variant) -> void:
	if is_instance_valid(site):
		site.queue_free()


## Serpihan kertas saat bangunan berdiri.
func _scraps(pos: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.13)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mat
	p.mesh = q
	p.amount = 26
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 1.1
	p.direction = Vector3.UP
	p.spread = 55
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -9, 0)
	p.particle_flag_rotate_y = true
	p.angle_max = 360
	p.angular_velocity_max = 500
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66])
	g.colors = PackedColorArray([color, PLATE, Ui.MANGO])
	p.color_initial_ramp = g
	p.position = pos
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Bendera lama roboh, lalu bendera pemilik baru berdiri.
func swap_flag(i: int) -> void:
	var tw := create_tween()
	tw.tween_property(_flags[i], "rotation:x", -PI / 2, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func() -> void:
		sync_tile(i)
		_flags[i].rotation.x = 0.0
		_flags[i].scale = Vector3(1, 0.05, 1))
	tw.tween_property(_flags[i], "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished


## Sewa tiap petak bisa berubah saat kluster berpindah tangan.
func refresh_rents() -> void:
	for i in Board.SIZE:
		if map.is_ownable(i) and game.tiles[i].owner >= 0:
			sync_tile(i)


func hide_token(p: int) -> void:
	_tokens[p].visible = false


func _set_highlight(i: int) -> void:
	highlight = i
	if _ring == null:
		return
	_ring.visible = i >= 0
	if i >= 0:
		_ring.position = tile_pos(i)
		_ring.rotation.y = side_yaw(i)


## Menandai petak tempat bidak p akan berhenti: bingkai dan panah berwarna
## pemainnya, dibuat lebih pekat supaya menonjol di atas petak.
func _mark_dest(p: int, i: int) -> void:
	var c: Color = Ui.PLAYER_COLORS[game.players[p].token]
	c = Color.from_hsv(c.h, minf(c.s * 1.5 + 0.1, 1.0), c.v * 0.88)
	var k := MeshKit.new()
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * (T / 2 - 0.02), 0, 0), Vector3(0.14, 0.24, T + 0.1), Color.WHITE)
		k.box(Vector3(0, 0, s * (T / 2 - 0.02)), Vector3(T + 0.1, 0.24, 0.14), Color.WHITE)
		k.box(Vector3(s * (T / 2 - 0.17), 0, 0), Vector3(0.17, 0.2, T - 0.16), c)
		k.box(Vector3(0, 0, s * (T / 2 - 0.17)), Vector3(T - 0.16, 0.2, 0.17), c)
	_spot.mesh = k.mesh()
	var a := MeshKit.new()
	a.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.62, 0.72), Vector2(0.62, 0.84), Vector2(0.27, 0.84), Vector2(0.27, 1.3), Vector2(0, 1.3)], 12, c)
	a.cyl(Vector3(0, 1.3, 0), 0.31, 0.16, Color.WHITE, 12)
	_pin.mesh = a.mesh()
	_dest = i
	highlight = -1
	_spot.position = tile_pos(i)
	_spot.rotation.y = side_yaw(i)
	_spot.visible = true
	_pin.visible = true


func _unmark() -> void:
	_dest = -1
	_spot.visible = false
	_pin.visible = false


func _heading(p: int) -> float:
	# Bidak menghadap kamera, sedikit menoleh ke arah jalan.
	return lerp_angle(CAM_YAW, side_yaw(token_tile[p]) + PI / 2, 0.18)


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

func crown_winner(p: int) -> void:
	var head := _tokens[p].head
	var crown := MeshInstance3D.new()
	crown.mesh = Models.scenery("mahkota_juara")
	head.add_child(crown)
	var height := head.mesh.get_aabb().end.y + 0.09
	crown.position.y = height + 1.2
	crown.create_tween().tween_property(crown, "position:y", height, 0.44).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Mengarahkan kamera ke pemain secara halus tanpa memutar sudut isometrik.
func follow(p: int) -> void:
	_focus = Vector3.INF
	_follow = p
	_pan = Vector3.ZERO
	if _whole():
		return
	await _arrive(_follow_target())


## Mendekat ke lokasi pembangunan secara halus. Tanpa close, kamera hanya
## berpindah kalau lokasinya di luar layar.
func visit(site: Vector3, close: bool) -> void:
	if _whole():
		return
	var at := _cam.unproject_position(site)
	var vp := get_viewport().get_visible_rect().size
	if not close and at.x > vp.x * 0.14 and at.x < vp.x * 0.86 and at.y > vp.y * 0.2 and at.y < vp.y * 0.74:
		return
	_focus = site * Vector3(1, 0, 1)
	_pan = Vector3.ZERO
	await _arrive(_focus)


## Titik pandang mode ikuti: ditarik sedikit ke tengah papan supaya geseran lebih pendek.
func _follow_target() -> Vector3:
	if _focus.is_finite():
		return _focus
	var at := _ground(_follow)
	if _dest >= 0:
		at = (at + tile_pos(_dest)) / 2
	var pull := at * (0.78 if _wide() else 0.84)
	# Geser sedikit ke bawah layar supaya bidak tidak tertutup tombol aksi.
	return pull + Basis(Vector3.UP, _iso_yaw()) * Vector3(0, 0, 1.4)


func _arrive(target: Vector3) -> void:
	var limit := _time + 0.85
	while _time < limit and is_inside_tree() and not _whole() and _cam_target.distance_to(target) > 2.0:
		await get_tree().process_frame


## Memudar, menjalankan perubahan, lalu tampil lagi di sudut pandang baru.
func cut(change: Callable) -> void:
	await _fade(func() -> void:
		_reset_view()
		change.call())


## Mendekat ke pemain yang sedang jalan, atau kembali ke papan penuh.
func toggle_map_zoom() -> void:
	var change := func() -> void:
		map_zoom = 0.45 if map_zoom > 0.95 else 1.0
		_pan = _clamp_pan(_ground(game.current))
	if still:
		await _fade(change)
	else:
		change.call()


func _reset_view() -> void:
	_pan = Vector3.ZERO
	map_zoom = 1.0


func _fade(change: Callable) -> void:
	_cuts += 1
	if _unveil:
		_unveil.kill()
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0, 0.22)
	await tw.finished
	change.call()
	_snap()
	_cuts -= 1
	if _cuts == 0:
		_unveil = create_tween()
		_unveil.tween_property(_veil, "color:a", 0.0, 0.34)


func _snap() -> void:
	if _menu_spin:
		return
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


## Bidak dibesarkan saat seluruh papan terlihat.
func _piece() -> float:
	return 1.6 if _whole() else 1.38


func _die_size() -> float:
	return 1.4 if _whole() else 1.15


func _ground(p: int) -> Vector3:
	return _tokens[p].position * Vector3(1, 0, 1)


func walk(p: int, from: int, steps: int, step_time: float) -> void:
	await follow(p)
	_mark_dest(p, posmod(from + steps, Board.SIZE))
	var count := absi(steps)
	for k in count:
		var i := posmod(from + (k + 1) * signi(steps), Board.SIZE)
		token_tile[p] = i
		var last := k == count - 1
		if last:
			_pin.visible = false
		await _hop(p, _slot(p, i), step_time, 0.5, not last)
		_pulse_tile(i, last, step_time)
		stepped.emit()
	_unmark()
	settle(0.2)


func jump(p: int, i: int, time: float) -> void:
	await follow(p)
	_mark_dest(p, i)
	token_tile[p] = i
	await _hop(p, _slot(p, i), time, 3.0)
	_pulse_tile(i, true, time * 0.3)
	_unmark()
	settle(0.2)


func _pulse_tile(i: int, destination: bool, step_time: float) -> void:
	var plate := _plates[i]
	var pulse := MeshInstance3D.new()
	pulse.mesh = plate.mesh
	pulse.position.y = 0.008
	pulse.scale = Vector3(0.995, 1.0, 0.995)
	pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.render_priority = -1
	light.albedo_color = Color(1.0, 0.83, 0.37, 0.7) if destination else Color(1.0, 0.97, 0.84, 0.6)
	pulse.material_override = light
	plate.add_child(pulse)

	var fade := pulse.create_tween()
	var duration := maxf(0.22, step_time * 2.0) if destination else maxf(0.12, step_time)
	fade.tween_property(light, "albedo_color:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(pulse.queue_free)


func settle(time: float) -> void:
	for q in _tokens.size():
		if game.players[q].out:
			continue
		var tw := _tokens[q].create_tween()
		tw.tween_property(_tokens[q], "position", _slot(q, token_tile[q]), time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _hop(p: int, to: Vector3, time: float, height: float, continuing := false) -> void:
	var node := _tokens[p]
	var from := node.position
	node.hop(height > 1.0)
	var yaw0 := node.rotation.y
	var yaw1 := _heading(p)
	var tw := node.create_tween()
	tw.tween_method(func(t: float) -> void:
		node.step(t)
		node.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * height, 0)
		node.rotation.y = lerp_angle(yaw0, yaw1, t)
		var sq := 1.0 + 0.08 * sin(t * PI)
		node.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq)) * _piece(), 0.0, 1.0, time)
	await tw.finished
	if not continuing:
		node.land()
	node.scale = Vector3.ONE * _piece()


## Dadu dikocok di dalam gelas lalu ditumpahkan ke sisi dalam papan.
## Bila d2 == 0, satu dadu pecah di dalam gelas sehingga hanya d1 yang keluar.
func roll_dice(p: int, d1: int, d2: int, time: float, power := 0.5) -> void:
	await follow(p)
	thrown.emit(power)
	var broken := d2 <= 0
	var count := 1 if broken else 2
	var ds := _die_size()
	var look := "kayu" if game.players[p].bot else skin
	_cup.mesh = Models.dice_cup(look)
	for d in _dice:
		d.mesh = Models.die(look)
	var i := token_tile[p]
	var side := Basis(Vector3.UP, side_yaw(i))
	var mid := tile_pos(i) + side * Vector3(0.0, 0, 2.35)
	if map.royal:
		mid += side * Vector3.BACK * 0.55
	else:
		mid.x = clampf(mid.x, -HX + T + 1.1, HX - T - 1.1)
		mid.z = clampf(mid.z, -HZ + T + 1.1, HZ - T - 1.1)
	# Fase 1: gelas muncul dan mengocok dadu sesuai tenaga lemparan.
	var cup_pos := mid + side * Vector3(0.0, 1.8 * ds, 2.0)
	var cup_scale := ds * 1.15
	var shake_time := maxf(0.32, time * lerpf(0.40, 0.62, power))
	# Batasi frekuensi saat mode cepat agar ayunan masih terbaca.
	var rise_time := maxf(0.18, shake_time * 0.26)
	var cycles := minf(lerpf(1.2, 2.2, power), shake_time * 4.0)
	var amp := lerpf(0.16, 0.42, power)
	for d in _dice:
		d.visible = false
	_cup.transform = Transform3D(side.scaled(Vector3.ONE * cup_scale * 0.05), cup_pos)
	_cup.visible = true
	var shake_tw := create_tween()
	shake_tw.tween_method(func(t: float) -> void:
		var pop := lerpf(0.05, 1.0, smoothstep(0.0, rise_time, t * shake_time))
		var envelope := smoothstep(0.0, 0.28, t) * (1.0 - smoothstep(0.72, 1.0, t))
		var swing := sin(t * TAU * cycles) * envelope
		var offset := Vector3(swing, swing * swing * 0.65, 0.0) * amp
		var rotation_basis := side * Basis(Vector3.BACK, -swing * amp * 0.72)
		_cup.transform = Transform3D(rotation_basis.scaled(Vector3.ONE * cup_scale * pop), cup_pos + side * offset)
		, 0.0, 1.0, shake_time)
	# Tunggu sampai gelas miring sebelum melepas dadu.
	var pour_pos := cup_pos + side * Vector3(0.0, 0.35 * ds, -0.5)
	var pour_basis := side * Basis(Vector3.RIGHT, -2.15)
	shake_tw.tween_method(func(t: float) -> void:
		var tilt := smoothstep(0.0, 1.0, t)
		var rotation_basis := side * Basis(Vector3.RIGHT, -tilt * 2.15)
		_cup.transform = Transform3D(rotation_basis.scaled(Vector3.ONE * cup_scale), cup_pos.lerp(pour_pos, tilt))
		, 0.0, 1.0, maxf(0.18, time * 0.25))
	await shake_tw.finished
	var mouth := pour_pos + pour_basis * Vector3.UP * (1.72 * cup_scale)
	var exit_tw := create_tween()
	exit_tw.tween_method(func(t: float) -> void:
		var vanish := smoothstep(0.0, 1.0, t)
		var size := cup_scale * lerpf(1.0, 0.01, vanish)
		_cup.transform = Transform3D(pour_basis.scaled(Vector3.ONE * size), pour_pos + Vector3.UP * vanish * 1.2)
		, 0.0, 1.0, maxf(0.16, time * 0.24))
	exit_tw.tween_callback(func() -> void: _cup.visible = false)
	if broken:
		_scraps(mouth, (_dice[0].mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter("tint"))
	# Fase 3: dadu meluncur dari mulut gelas dan memantul ke papan.
	var roll_time := time * lerpf(0.65, 1.2, power)
	var land := lerpf(0.55, 0.38, power)
	var bounces := roundi(lerpf(1.0, 4.0, power))
	var height := lerpf(0.45, 2.2, power)
	var spin := lerpf(4.0, 21.0, power)
	var tws: Array[Tween] = []
	for k in count:
		var die := _dice[k]
		var offset_x := 0.0 if broken else (k - 0.5) * 1.52 * ds
		var to := mid + side * Vector3(offset_x, 0.626 * ds, 0.35 * k)
		var from := mouth + side * Vector3.RIGHT * offset_x * 0.55
		var final := Basis(Vector3.UP, (_map_yaw() if still else _iso_yaw()) + (0.25 if k else -0.2)) * Models.die_basis([d1, d2][k])
		var axis := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
		die.transform = Transform3D((Basis(axis, spin) * final).scaled(Vector3.ONE * ds), from)
		die.visible = true
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			var fall := minf(t / land, 1.0)
			var after := maxf((t - land) / (1.0 - land), 0.0)
			var bounce := absf(sin(after * PI * bounces)) * height * (1.0 - after) * (1.0 - after)
			var slide := 1.0 - (1.0 - t) * (1.0 - t)
			die.position = Vector3(lerpf(from.x, to.x, slide), lerpf(from.y, to.y, fall * fall) + bounce, lerpf(from.z, to.z, slide))
			die.basis = (Basis(axis, (1.0 - slide) * spin) * final).scaled(Vector3.ONE * ds), 0.0, 1.0, roll_time)
		tws.append(tw)
	await tws[-1].finished


# --- Kamera ----------------------------------------------------------------

func _wide() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.x > s.y


## Di layar lebar peta diputar supaya sisi panjang papan mendatar.
func _map_yaw() -> float:
	return PI / 2 if _wide() else 0.0


func _iso_yaw() -> float:
	return CAM_YAW + _yaw_step * PI / 2.0


func rotate_camera(step: int) -> void:
	if still:
		return
	_yaw_step += step
	_orient_labels()


func drag_yaw(delta_rad: float) -> void:
	if still:
		return
	_grab = 0.25
	_yaw_drag += delta_rad


func end_drag_yaw() -> void:
	if is_zero_approx(_yaw_drag):
		return
	_yaw_step += roundi(_yaw_drag / (PI / 2.0))
	_yaw_drag = 0.0
	_orient_labels()


## Tulisan di dua sisi yang dekat kamera dibalik supaya terbaca.
func _orient_labels() -> void:
	if not is_inside_tree():
		return
	var yaw := preview_yaw if previewing else (_map_yaw() if still else _iso_yaw())
	for i in _names.size():
		var flip := absf(angle_difference(side_yaw(i), yaw)) > PI / 2 + 0.1
		if _names[i] == null:
			continue
		_names[i].rotation.y = PI if flip else 0.0
		_signs[i].rotation.y = PI if flip else 0.0
		_names[i].position.z = 0.42 if flip else -0.2
		_signs[i].position.z = -0.2 if flip else 0.42
	for m in _band_icons:
		m.rotation.y = PI if absf(angle_difference(m.get_parent().rotation.y, yaw)) > PI / 2 + 0.1 else 0.0
	for m in _marks:
		var flip := absf(angle_difference(m.get_parent().rotation.y, yaw)) > PI / 2 + 0.1
		m.rotation.y = PI if flip else 0.0
		m.position.z = absf(m.position.z) * (-1.0 if (m is Sprite3D) != flip else 1.0)


func preview(board: Board) -> void:
	show_menu(board)
	previewing = true
	preview_yaw = CAM_YAW
	preview_pan = Vector3.ZERO
	_orient_labels()


func drag_preview(delta: Vector2) -> void:
	preview_yaw -= delta.x * 4.0 / get_viewport().get_visible_rect().size.x
	preview_pan = (preview_pan - _on_ground(Vector2(0, delta.y), _cam_size)).limit_length(6.0)
	_orient_labels()


func _camera_goal() -> Dictionary:
	if still:
		return {"target": _pan, "yaw": _map_yaw(), "size": _fit_size() * map_zoom, "pitch": 1.08}
	var yaw := _iso_yaw() + _yaw_drag
	if overview or _follow < 0:
		return {"target": _pan, "yaw": yaw, "size": _fit_size() * map_zoom, "pitch": 0.88 if map.royal else FOLLOW_PITCH}
	return {"target": _follow_target() + _pan, "yaw": yaw, "size": _follow_size(), "pitch": 0.88 if map.royal else FOLLOW_PITCH}


func _follow_size() -> float:
	var size := FOLLOW_SIZE * (0.68 if _focus.is_finite() else zoom * (0.95 if _wide() else 1.0))
	if _dest < 0 or _focus.is_finite():
		return size
	# Selama bidak berjalan, bidak dan petak tujuannya sama-sama terlihat.
	var vp := get_viewport().get_visible_rect().size
	var need := size
	for at: Vector3 in [_ground(_follow), tile_pos(_dest)]:
		var off := Basis(Vector3.UP, -_iso_yaw()) * (at - _follow_target())
		need = maxf(need, 2 * maxf((absf(off.x) + 2.6) * vp.y / vp.x, absf(off.z) * sin(_pitch) + 6.0))
	return maxf(size, minf(need, _fit_size()))


## Ukuran bidang pandang supaya seluruh pulau muat selebar layar.
func _fit_size() -> float:
	var vp := get_viewport().get_visible_rect().size
	if map.royal:
		return maxf((2 * SHORE + 1.8) * vp.y / vp.x, 2 * SHORE + 12)
	if not still:
		var span := (ISLAND.x + ISLAND.y) * 1.4142
		return maxf((span + 4.0) * vp.y / vp.x, span * sin(FOLLOW_PITCH) + 12.0)
	if _wide():
		return maxf((ISLAND.y * 2 + 2) * vp.y / vp.x, ISLAND.x * 2 + 8)
	return maxf((ISLAND.x * 2 + 0.6) * vp.y / vp.x, ISLAND.y * 2 + 14)


## Pegas teredam kritis: mulai pelan, berhenti pelan, tanpa hentakan.
## Mengembalikan [nilai, kecepatan].
static func _damp(from: Variant, to: Variant, vel: Variant, dt: float, smooth: float) -> Array:
	var w := 2.0 / smooth
	var x := w * dt
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var gap: Variant = from - to
	var temp: Variant = (vel + gap * w) * dt
	return [to + (gap + temp) * e, (vel - temp * w) * e]


func set_graphics(value: Variant) -> void:
	graphics = value if value is String and value in PRESETS else DEFAULT_GRAPHICS
	_quality = PRESETS[graphics].y
	_frames = 0
	_frame_time = -1.0
	_fast_windows = 0
	if is_node_ready():
		_apply_quality()


func _apply_quality() -> void:
	var px := Vector2(DisplayServer.window_get_size())
	var vp := get_viewport()
	vp.scaling_3d_scale = minf(1.0, sqrt(MAX_PIXELS / maxf(px.x * px.y, 1.0))) * _quality
	var high := graphics == "Tinggi"
	vp.msaa_3d = Viewport.MSAA_2X if high and _quality > 0.85 else Viewport.MSAA_DISABLED
	_sun.shadow_enabled = high
	_env.glow_enabled = high
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		_env.ssao_enabled = high
		_env.volumetric_fog_enabled = high
	_water.set_shader_parameter("simple", not high)


## Turun setelah satu jendela lambat, naik hanya setelah tiga jendela lancar.
## Hanya resolusi dunia 3D yang berubah. UI dan koordinat sentuh tetap.
func _watch_speed(dt: float) -> void:
	if dt > 0.5:
		_frames = 0
		_frame_time = 0.0
		_fast_windows = 0
		return
	_frame_time += dt
	if _frame_time > 0.0:
		_frames += 1
	if _frame_time < 2.0:
		return
	var fps := _frames / _frame_time
	var limits: Vector2 = PRESETS[graphics]
	var next := _quality
	_fast_windows = _fast_windows + 1 if fps > 57.0 else 0
	if fps < 45.0:
		next = maxf(limits.x, _quality - 0.1)
	elif _fast_windows >= 3:
		next = minf(limits.y, _quality + 0.05)
		_fast_windows = 0
	if not is_equal_approx(next, _quality):
		_quality = next
		_apply_quality()
	_frames = 0
	_frame_time = 0.0


func _process(dt: float) -> void:
	_watch_speed(dt)
	dt = minf(dt, 0.05)
	_time += dt
	if _crowd:
		_crowd.advance(dt, _time)
	for p in _tokens.size():
		if _tokens[p].visible:
			_tokens[p].idle(_time, p)
	if previewing:
		var screen := get_viewport().get_visible_rect().size
		var span := 42.0 if map.royal else 43.0
		if screen.x >= PREVIEW_SPLIT:
			_cam_size = maxf(span * screen.y / (screen.x - 1080), span * 0.9)
		else:
			_cam_size = maxf(span * screen.y / screen.x, span * 0.8 * screen.y / (screen.y - 620))
		_cam_yaw = preview_yaw
		_cam_target = preview_pan
		_pitch = 0.84
	elif _menu_spin:
		# Hanya mengayun pelan, tidak berputar.
		_cam_yaw = CAM_YAW + (0.0 if still else sin(_time * 0.12) * 0.14)
		_cam_target = Vector3.ZERO
		_cam_size = 34.0 if _wide() else 46.0
		_pitch = 0.62
	else:
		var goal := _camera_goal()
		_grab = maxf(_grab - dt, 0.0)
		var smooth := GRAB_SMOOTH if _grab > 0.0 else CAM_SMOOTH
		var r := _damp(_cam_target, goal.target, _vel_target, dt, smooth)
		_cam_target = r[0]
		_vel_target = r[1]
		var now := Vector3(_cam_yaw, _cam_size, _pitch)
		r = _damp(now, Vector3(_cam_yaw + angle_difference(_cam_yaw, goal.yaw), goal.size, goal.pitch), _vel, dt, smooth)
		_cam_yaw = r[0].x
		_cam_size = r[0].y
		_pitch = r[0].z
		_vel = r[1]
	# Kamera ortografis: ukuran benda di layar mengikuti bentang kamera.
	var far := graphics == "Rendah" or _cam_size > (52.0 if graphics == "Tinggi" else 35.0)
	_park.detail(far)
	_road_trees.detail(far)
	_cam.size = _cam_size
	var dir := Basis(Vector3.UP, _cam_yaw) * Vector3(0, sin(_pitch), cos(_pitch))
	_cam.position = _cam_target + dir * 75.0
	_cam.look_at(_cam_target)
	# Menu layar lebar ada di kiri, jadi papan digeser ke kanan.
	var vp := get_viewport().get_visible_rect().size
	_cam.v_offset = 3.6 if _menu_spin and not previewing and not _wide() else 0.0
	_cam.h_offset = -_cam_size * vp.x / vp.y * 0.18 if _menu_spin and not previewing and _wide() else 0.0
	if previewing:
		if vp.x >= PREVIEW_SPLIT:
			_cam.h_offset = -_cam_size * 540 / vp.y
		else:
			_cam.v_offset = -_cam_size * 95 / vp.y
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt) if game != null and not still else 0.0
		_cam.h_offset += 0.18 * _shake * sin(_time * 47.0)
		_cam.v_offset += 0.09 * _shake * sin(_time * 59.0)
	if _ring.visible:
		_ring.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 5))
	_pointer.visible = game != null and game.phase != RintisGame.Phase.OVER and not _tokens.is_empty()
	if _pointer.visible:
		var a := game.current
		var clearance := 1.85 + 0.95 * maxf(_pitch - FOLLOW_PITCH, 0.0)
		_pointer.position = _tokens[a].position + Vector3(0, clearance * _piece() + 0.15 * sin(_time * 4), 0)
		_pointer.rotation.y = _time * 1.6
	if _spot.visible:
		_spot.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 5))
	if _pin.visible:
		# Ikut membesar saat kamera menjauh supaya tetap mudah dilihat.
		_pin.scale = Vector3.ONE * clampf(_cam_size / FOLLOW_SIZE, 1.0, 2.0)
		_pin.position = tile_pos(_dest) + Vector3(0, 0.75 + 0.35 * absf(sin(_time * 5)), 0)
	if not map.royal:
		_animate_center()


func pan(screen_delta: Vector2) -> void:
	_grab = 0.3
	_pan = _clamp_pan(_pan - _on_ground(screen_delta, _cam_size))


## Memperbesar dengan titik di bawah jari tetap di tempatnya. Jari berpindah
## dari titik layar from ke to; factor di bawah 1 berarti mendekat.
func zoom_at(from: Vector2, to: Vector2, factor: float) -> void:
	_grab = 0.3
	if not _whole():
		zoom = clampf(zoom * factor, 0.6, 1.8)
		if from != to:
			pan(to - from)
		return
	var mid := get_viewport().get_visible_rect().size / 2
	var before := _fit_size() * map_zoom
	map_zoom = clampf(map_zoom * factor, 0.28, 1.0)
	_pan = _clamp_pan(_pan + _on_ground(from - mid, before) - _on_ground(to - mid, _fit_size() * map_zoom))


## Jarak di layar menjadi jarak di permukaan papan.
func _on_ground(screen: Vector2, view: float) -> Vector3:
	var k := view / get_viewport().get_visible_rect().size.y
	return Basis(Vector3.UP, _cam_yaw) * Vector3(screen.x * k, 0, screen.y * k / sin(_pitch))


## Papan tidak bisa digeser sampai hilang dari layar.
func _clamp_pan(at: Vector3) -> Vector3:
	if not _whole():
		return at.limit_length(24)
	var room := 1.0 - map_zoom
	if map.royal:
		return at.limit_length(SHORE * room)
	return Vector3(clampf(at.x, -ISLAND.x * room, ISLAND.x * room), 0, clampf(at.z, -ISLAND.y * room, ISLAND.y * room))


## Posisi layar di atas petak.
func tile_screen(i: int) -> Vector2:
	return _cam.unproject_position(tile_pos(i) + Vector3(0, 0.6, 0))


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
	if map.royal:
		if absf(hit.length() - RADIUS) <= T / 2 or (hit.length() > RADIUS and hit.length() < SHORE):
			return posmod(roundi(atan2(hit.x, -hit.z) * Board.SIZE / TAU), Board.SIZE)
		return -1
	for i in Board.SIZE:
		var q := Basis(Vector3.UP, -side_yaw(i)) * (hit - tile_pos(i))
		if absf(q.x) <= T / 2 and q.z <= T / 2 and q.z >= -T / 2 - DEPTH:
			return i
	return -1
