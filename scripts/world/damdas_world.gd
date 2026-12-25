class_name DamdasWorld
extends Node3D
## Papan 3D Damdas 16 Batu di atas meja kayu berbingkai batik.
## Memakai MeshKit dan shader kertas/batik yang sama dengan World.

const STEP := 1.6
const BOARD_W := 9.2
const BOARD_D := 15.6
const TABLE_W := 10.8
const TABLE_D := 17.2
const PITCH := 1.08
const CAM_SMOOTH := 0.35

const P0_COLOR := Color("c8553d")  ## Merah bata (Selatan)
const P1_COLOR := Color("2a6f97")  ## Biru laut (Utara)
const GROUND := Color("8b7254")
const PLATE := Color("f3e6cc")

var _cam: Camera3D
var _cam_yaw := 0.0
var _cam_size := 18.0
var _yaw_step := 0
var _vel_yaw := 0.0
var _vel_size := 0.0
var _time := 0.0

var _pieces := {}            ## node_id -> MeshInstance3D
var _piece_meshes := {}      ## int val (-2,-1,1,2) -> ArrayMesh
var _sel_ring: MeshInstance3D
var _selected_node := -1
var _dest_nodes: Array[MeshInstance3D] = []
var _ndam_nodes: Array[MeshInstance3D] = []
var _move_mesh: ArrayMesh
var _jump_mesh: ArrayMesh
var _ndam_mesh: ArrayMesh


func _ready() -> void:
	DamdasGame._ensure_graph()
	_build_environment()
	_build_table_and_board()
	_build_piece_meshes()
	_build_markers()
	_cam_yaw = _goal_yaw()
	_cam_size = _fit_size()
	_apply_camera()


static func node_pos(i: int) -> Vector3:
	var pt := DamdasGame.POINTS[i]
	return Vector3((pt.x - 2.0) * STEP, 0.0, (pt.y - 4.0) * STEP)


func activate_camera() -> void:
	if _cam:
		_cam.make_current()


func rotate_camera(step := 1) -> void:
	_yaw_step = posmod(_yaw_step + step, 4)


func _wide() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.x > s.y


func _goal_yaw() -> float:
	var base := PI / 2.0 if _wide() else 0.0
	return base + _yaw_step * PI / 2.0


func _fit_size() -> float:
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	var rot_odd := _yaw_step % 2 == 1
	var horiz_long := _wide() != rot_odd
	var span_x := (TABLE_D if horiz_long else TABLE_W) + 2.2
	var span_z := (TABLE_W if horiz_long else TABLE_D) + 3.8
	return maxf(span_x / maxf(aspect, 0.35), span_z * sin(PITCH) + 2.2)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = GROUND
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e0d7ee")
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 128, 0)
	sun.light_color = Color("ffd8ad")
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.65
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.04
	add_child(sun)

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 1.0
	_cam.far = 140.0
	add_child(_cam)
	_cam.make_current()


func _build_table_and_board() -> void:
	var k := MeshKit.new()
	# Alas meja besar di bawah papan.
	k.box(Vector3(0, -1.6, 0), Vector3(44.0, 0.5, 44.0), Color("7a6147"), Color("94785a"))
	# Badan meja kayu papan Damdas.
	k.box(Vector3(0, -1.1, 0), Vector3(TABLE_W, 1.02, TABLE_D), Color("5d3e26"), Color("785234"))
	# Bingkai kertas krem papan utama.
	k.box(Vector3(0, -0.1, 0), Vector3(BOARD_W, 0.12, BOARD_D), Color("d4be94"), PLATE)
	# Area grid 5x5 sedikit kontras.
	k.box(Vector3(0, 0.005, 0), Vector3(4.0 * STEP + 0.9, 0.025, 4.0 * STEP + 0.9), Color("e6d4b0"), Color("f7ecd6"))

	# Aksen segitiga Gunung Utara (Pemain 1) dan Gunung Selatan (Pemain 0).
	var n_top := node_pos(0) + Vector3(-0.35, 0.02, -0.35)
	var n_right := node_pos(2) + Vector3(0.35, 0.02, -0.35)
	var n_tip := node_pos(8) + Vector3(0, 0.02, 0.0)
	k.poly([n_top, n_right, n_tip], Color("dfe9ee"), Vector3(0, -1, 0))
	var s_left := node_pos(34) + Vector3(-0.35, 0.02, 0.35)
	var s_right := node_pos(36) + Vector3(0.35, 0.02, 0.35)
	var s_tip := node_pos(28) + Vector3(0, 0.02, 0.0)
	k.poly([s_left, s_tip, s_right], Color("f4dfd8"), Vector3(0, -1, 0))

	# Garis jalur menghubungkan 37 titik.
	for a in DamdasGame.NODE_COUNT:
		var pa := node_pos(a)
		for b: int in DamdasGame.ADJ[a]:
			if b <= a:
				continue
			var pb := node_pos(b)
			var mid := (pa + pb) * 0.5
			var diff := pb - pa
			var length := diff.length()
			var yaw := atan2(diff.x, diff.z)
			k.at(Vector3(mid.x, 0.015, mid.z), yaw)
			k.box(Vector3.ZERO, Vector3(0.085, 0.04, length), Ui.INK)
			k.home()

	# 37 simpul titik persimpangan.
	for i in DamdasGame.NODE_COUNT:
		var p := node_pos(i)
		var ring_col := Color("c7d8e0") if i in DamdasGame.HOME_NORTH else (Color("e8c4b8") if i in DamdasGame.HOME_SOUTH else Color("dcc7a0"))
		k.cyl(Vector3(p.x, 0.02, p.z), 0.21, 0.04, ring_col, 14)
		k.cyl(Vector3(p.x, 0.045, p.z), 0.09, 0.025, Ui.INK, 10)

	add_child(k.node())

	# Pita batik kawung di keempat tepi meja kayu.
	for side in [-1.0, 1.0]:
		_batik(Vector3(0, -0.05, side * (TABLE_D * 0.5 - 0.35)), Vector2(TABLE_W - 0.2, 0.58))
		_batik(Vector3(side * (TABLE_W * 0.5 - 0.35), -0.05, 0), Vector2(0.58, TABLE_D - 1.36))


func _batik(pos: Vector3, size: Vector2) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	m.mesh = pm
	m.position = pos
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/world/batik.gdshader")
	mat.set_shader_parameter("motif", preload("res://assets/paper/batik_kawung.svg"))
	mat.set_shader_parameter("cloth", Color("5a3a22"))
	mat.set_shader_parameter("thread", Color("eccf9c"))
	mat.set_shader_parameter("size", minf(size.x, size.y))
	m.material_override = mat
	add_child(m)


func _build_piece_meshes() -> void:
	for val: int in [-2, -1, 1, 2]:
		var col := P0_COLOR if val > 0 else P1_COLOR
		var king := absi(val) == 2
		var k := MeshKit.new()
		# Batu dam kayu bubut bertingkat.
		k.lathe(Vector3.ZERO, [
			Vector2(0.46, 0.0), Vector2(0.50, 0.07), Vector2(0.47, 0.22),
			Vector2(0.40, 0.30), Vector2(0.32, 0.27), Vector2(0.0, 0.27),
		], 18, col)
		k.cyl(Vector3(0, 0.26, 0), 0.34, 0.03, col.lightened(0.18), 16)
		if king:
			# Mahkota emas untuk Raja.
			k.cyl(Vector3(0, 0.29, 0), 0.28, 0.09, Ui.MANGO, 14)
			for a in 5:
				var ang := TAU * a / 5.0
				k.cone(Vector3(cos(ang) * 0.17, 0.36, sin(ang) * 0.17), 0.075, 0.18, Ui.MANGO.lightened(0.1), 6)
			k.dome(Vector3(0, 0.38, 0), 0.11, Color("fff3c4"), 0.85, false, 10)
		_piece_meshes[val] = k.mesh()


func _build_markers() -> void:
	_sel_ring = _make_ring(0.58, 0.45, Ui.MANGO)
	_sel_ring.visible = false
	add_child(_sel_ring)

	var mk := MeshKit.new()
	mk.cyl(Vector3.ZERO, 0.34, 0.06, Ui.GREEN, 16)
	mk.cyl(Vector3(0, 0.04, 0), 0.17, 0.03, Color.WHITE, 12)
	_move_mesh = mk.mesh()

	var jk := MeshKit.new()
	jk.cyl(Vector3.ZERO, 0.38, 0.07, Ui.ORANGE, 16)
	jk.cyl(Vector3(0, 0.05, 0), 0.18, 0.03, Color("fff3c4"), 12)
	_jump_mesh = jk.mesh()

	var nk := MeshKit.new()
	nk.cyl(Vector3.ZERO, 0.62, 0.08, Ui.CORAL, 18)
	_ndam_mesh = nk.mesh()


func _make_ring(outer_r: float, inner_r: float, color: Color) -> MeshInstance3D:
	var k := MeshKit.new()
	const N := 20
	for j in N:
		var a0 := TAU * j / N
		var a1 := TAU * (j + 1) / N
		var p0 := Vector3(cos(a0) * outer_r, 0.09, sin(a0) * outer_r)
		var p1 := Vector3(cos(a1) * outer_r, 0.09, sin(a1) * outer_r)
		var q1 := Vector3(cos(a1) * inner_r, 0.09, sin(a1) * inner_r)
		var q0 := Vector3(cos(a0) * inner_r, 0.09, sin(a0) * inner_r)
		k.poly([p0, p1, q1, q0], color, Vector3(0, -1, 0))
	var m := k.node()
	return m


func sync_board(g: DamdasGame) -> void:
	for node_id in _pieces.keys():
		if is_instance_valid(_pieces[node_id]):
			_pieces[node_id].queue_free()
	_pieces.clear()
	for i in DamdasGame.NODE_COUNT:
		var v := g.board[i]
		if v != 0:
			var m := MeshInstance3D.new()
			m.mesh = _piece_meshes[v]
			m.position = node_pos(i) + Vector3(0, 0.06, 0)
			add_child(m)
			_pieces[i] = m
	clear_highlights()
	set_ndam_targets(g.ndam_targets)


func clear_highlights() -> void:
	if _selected_node >= 0 and _pieces.has(_selected_node) and is_instance_valid(_pieces[_selected_node]):
		_pieces[_selected_node].position.y = 0.06
	_selected_node = -1
	_sel_ring.visible = false
	for m in _dest_nodes:
		if is_instance_valid(m):
			m.queue_free()
	_dest_nodes.clear()


func show_selection(from: int, moves: Array[int], jumps: Array) -> void:
	clear_highlights()
	_selected_node = from
	if _pieces.has(from) and is_instance_valid(_pieces[from]):
		var tw := create_tween()
		tw.tween_property(_pieces[from], "position:y", 0.34, 0.14).set_ease(Tween.EASE_OUT)
	_sel_ring.position = node_pos(from) + Vector3(0, 0.04, 0)
	_sel_ring.visible = true
	for to in moves:
		var d := MeshInstance3D.new()
		d.mesh = _move_mesh
		d.position = node_pos(to) + Vector3(0, 0.05, 0)
		add_child(d)
		_dest_nodes.append(d)
	for j: Dictionary in jumps:
		var d := MeshInstance3D.new()
		d.mesh = _jump_mesh
		d.position = node_pos(j.to) + Vector3(0, 0.06, 0)
		add_child(d)
		_dest_nodes.append(d)


func set_ndam_targets(targets: Array[int]) -> void:
	for m in _ndam_nodes:
		if is_instance_valid(m):
			m.queue_free()
	_ndam_nodes.clear()
	for at in targets:
		var r := _make_ring(0.64, 0.50, Ui.CORAL)
		r.position = node_pos(at) + Vector3(0, 0.05, 0)
		add_child(r)
		_ndam_nodes.append(r)


func animate_move(from: int, to: int, new_val: int, promoted: bool, pace := 1.0) -> void:
	clear_highlights()
	if not _pieces.has(from):
		return
	var piece: MeshInstance3D = _pieces[from]
	_pieces.erase(from)
	_pieces[to] = piece
	var p0 := piece.position
	var p1 := node_pos(to) + Vector3(0, 0.06, 0)
	var dur := 0.26 * pace
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		piece.position = p0.lerp(p1, t) + Vector3(0, sin(t * PI) * 0.42, 0), 0.0, 1.0, dur)
	await tw.finished
	if is_instance_valid(piece):
		piece.position = p1
		if promoted:
			piece.mesh = _piece_meshes[new_val]
			_scraps(p1 + Vector3(0, 0.4, 0), Ui.MANGO)


func animate_jump(from: int, over: int, to: int, new_val: int, promoted: bool, pace := 1.0) -> void:
	clear_highlights()
	if not _pieces.has(from):
		return
	var piece: MeshInstance3D = _pieces[from]
	_pieces.erase(from)
	_pieces[to] = piece
	var eaten: MeshInstance3D = _pieces.get(over)
	_pieces.erase(over)

	var p0 := piece.position
	var p1 := node_pos(to) + Vector3(0, 0.06, 0)
	var dur := 0.36 * pace
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		piece.position = p0.lerp(p1, t) + Vector3(0, sin(t * PI) * 1.15, 0), 0.0, 1.0, dur)
	if is_instance_valid(eaten):
		var col := P0_COLOR if new_val < 0 else P1_COLOR
		var etw := create_tween()
		etw.tween_interval(dur * 0.42)
		etw.tween_callback(func() -> void: _scraps(eaten.position + Vector3(0, 0.3, 0), col))
		etw.tween_property(eaten, "scale", Vector3.ONE * 0.01, 0.18 * pace).set_ease(Tween.EASE_IN)
		etw.tween_callback(eaten.queue_free)
	await tw.finished
	if is_instance_valid(piece):
		piece.position = p1
		if promoted:
			piece.mesh = _piece_meshes[new_val]
			_scraps(p1 + Vector3(0, 0.45, 0), Ui.MANGO)


func animate_ndam(at: int, pace := 1.0) -> void:
	set_ndam_targets([])
	var piece: MeshInstance3D = _pieces.get(at)
	if not is_instance_valid(piece):
		return
	_pieces.erase(at)
	_scraps(piece.position + Vector3(0, 0.35, 0), Ui.CORAL)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(piece, "position:y", 1.2, 0.28 * pace).set_ease(Tween.EASE_OUT)
	tw.tween_property(piece, "scale", Vector3.ONE * 0.01, 0.28 * pace).set_ease(Tween.EASE_IN)
	await tw.finished
	if is_instance_valid(piece):
		piece.queue_free()


func _scraps(pos: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.11)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mat
	p.mesh = q
	p.amount = 18
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.75
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 4.4
	p.gravity = Vector3(0, -9.0, 0)
	p.particle_flag_rotate_y = true
	p.angle_max = 360.0
	p.angular_velocity_max = 420.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.5])
	g.colors = PackedColorArray([color, Ui.MANGO])
	p.color_initial_ramp = g
	p.position = pos
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func pick_node(screen: Vector2) -> int:
	if not _cam:
		return -1
	var o := _cam.project_ray_origin(screen)
	var dir := _cam.project_ray_normal(screen)
	if dir.y >= -0.001:
		return -1
	var hit := o - dir * (o.y / dir.y)
	var best := -1
	var best_d2 := 0.72 * 0.72
	for i in DamdasGame.NODE_COUNT:
		var p := node_pos(i)
		var dx := hit.x - p.x
		var dz := hit.z - p.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = i
	return best


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_time += dt
	var r := World._damp(_cam_yaw, _cam_yaw + angle_difference(_cam_yaw, _goal_yaw()), _vel_yaw, dt, CAM_SMOOTH)
	_cam_yaw = r[0]
	_vel_yaw = r[1]
	var s := World._damp(_cam_size, _fit_size(), _vel_size, dt, CAM_SMOOTH)
	_cam_size = s[0]
	_vel_size = s[1]
	_apply_camera()

	var pulse := 1.0 + 0.08 * sin(_time * 6.0)
	if _sel_ring.visible:
		_sel_ring.scale = Vector3.ONE * pulse
	for m in _dest_nodes:
		if is_instance_valid(m):
			m.scale = Vector3.ONE * (1.0 + 0.09 * sin(_time * 5.5))
	for m in _ndam_nodes:
		if is_instance_valid(m):
			m.scale = Vector3.ONE * (1.0 + 0.12 * sin(_time * 8.0))


func _apply_camera() -> void:
	if not _cam:
		return
	_cam.size = _cam_size
	var dir := Basis(Vector3.UP, _cam_yaw) * Vector3(0, sin(PITCH), cos(PITCH))
	_cam.position = dir * 48.0
	_cam.look_at(Vector3.ZERO)
