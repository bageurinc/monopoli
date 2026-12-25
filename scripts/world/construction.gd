class_name Construction
extends Node3D
## Lokasi pembangunan: perancah bambu, tukang, derek, dan debu. Bangunannya
## dirakit bagian demi bagian oleh World.build_up.

const BAMBOO := Color("d8b25c")
const VESTS: Array[Color] = [Color("e8803a"), Color("2ba39b")]

var _frame: ShaderMaterial
var _workers: Array[Node3D] = []
var _arm: Node3D
var _load: Node3D
var _time := 0.0
var _pace := 1.0


## size: ukuran bangunan yang akan berdiri. big: pakai derek.
func _init(size: Vector3, big: bool, pace: float) -> void:
	_pace = pace
	var h := clampf(size.y * 0.8, 0.7, 2.0)
	var x := size.x / 2 + 0.12
	var z := size.z / 2 + 0.12
	var k := MeshKit.new()
	var floors := maxi(1, roundi(h / 0.6))
	for sx in [-1.0, 0.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if sx == 0.0 and sz > 0.0:
				continue
			k.cyl(Vector3(sx * x, 0, sz * z), 0.035, h + 0.18, BAMBOO, 6)
	for f in floors:
		var y := h * (f + 1) / floors
		k.box(Vector3(0, y, -z), Vector3(x * 2 + 0.2, 0.045, 0.045), BAMBOO)
		for sx in [-1.0, 1.0]:
			k.box(Vector3(sx * x, y, 0), Vector3(0.045, 0.045, z * 2 + 0.2), BAMBOO)
			# Papan pijakan di kedua samping.
			k.box(Vector3(sx * (x + 0.02), y - 0.04, 0), Vector3(0.2, 0.035, z * 2), Models.WOOD)
	# Tumpukan bata dan karung semen di depan.
	for j in 5:
		k.box(Vector3(-x + 0.12 + 0.17 * (j % 3) + (0.08 if j > 2 else 0.0), 0.1 * (j / 3), z + 0.2), Vector3(0.15, 0.09, 0.1), Models.BRICK)
	k.dome(Vector3(x - 0.1, 0, z + 0.2), 0.14, Models.STONE, 0.7)
	var m := MeshInstance3D.new()
	m.mesh = k.mesh(true)
	_frame = World.growing()
	m.material_override = _frame
	add_child(m)
	for w in 2:
		_add_worker(Vector3((x + 0.02) * (1 if w else -1), h * (1.0 if w else 1.0 / floors), 0.12 if w else 0.3), VESTS[w], w)
	if big:
		_add_crane(Vector3(-x - 0.22, 0, -z - 0.05), h + 1.35)


func _add_worker(pos: Vector3, vest: Color, w: int) -> void:
	var k := MeshKit.new()
	k.person(Vector3.ZERO, vest, 1.15)
	k.dome(Vector3(0, 0.5, 0), 0.145, Color("f2c230"), 0.85)
	k.cyl(Vector3(0, 0.5, 0.02), 0.165, 0.025, Color("f2c230"))
	# Palu terangkat ke arah bangunan.
	k.cyl(Vector3(0.14, 0.2, 0.1), 0.02, 0.3, Models.WOOD)
	k.box(Vector3(0.14, 0.47, 0.1), Vector3(0.08, 0.08, 0.17), Models.DARK)
	var n := k.node()
	n.position = pos
	n.rotation.y = -PI / 2 if w else PI / 2
	n.scale = Vector3.ONE * 0.01
	add_child(n)
	_workers.append(n)


func _add_crane(pos: Vector3, h: float) -> void:
	var k := MeshKit.new()
	k.box(Vector3.ZERO, Vector3(0.4, 0.12, 0.4), Models.STONE)
	k.box(Vector3(0, 0.1, 0), Vector3(0.13, h, 0.13), Models.GOLD)
	for j in int(h / 0.3):
		k.box(Vector3(0, 0.25 + j * 0.3, 0), Vector3(0.17, 0.04, 0.17), Models.RED)
	var tower := MeshInstance3D.new()
	tower.mesh = k.mesh(true)
	tower.material_override = _frame
	tower.position = pos
	add_child(tower)
	var a := MeshKit.new()
	a.box(Vector3(0.55, 0, 0), Vector3(1.7, 0.09, 0.09), Models.GOLD)
	a.box(Vector3(-0.32, -0.12, 0), Vector3(0.24, 0.24, 0.2), Models.DARK)
	a.box(Vector3(0, 0.05, 0), Vector3(0.2, 0.24, 0.2), Models.RED)
	_arm = a.node()
	_arm.position = pos + Vector3(0, h + 0.1, 0)
	_arm.scale = Vector3.ONE * 0.01
	add_child(_arm)
	var c := MeshKit.new()
	c.cyl(Vector3.ZERO, 0.012, 1.0, Models.DARK)
	c.box(Vector3(0, -0.16, 0), Vector3(0.24, 0.16, 0.2), Models.BRICK)
	_load = c.node()
	_load.position = Vector3(1.15, -1.0, 0)
	_arm.add_child(_load)


## Perancah berdiri (true) atau dibongkar (false).
func raise(up: bool, time: float) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_method(func(t: float) -> void: _frame.set_shader_parameter("grow", t), 0.0 if up else 0.999, 0.999 if up else 0.0, time)
	for n: Node3D in _workers + ([_arm] if _arm else []):
		tw.tween_property(n, "scale", Vector3.ONE * (1.0 if up else 0.01), time * 0.5).set_delay(time * 0.5 if up else 0.0).set_trans(Tween.TRANS_BACK if up else Tween.TRANS_SINE)
	await tw.finished


func _process(dt: float) -> void:
	_time += dt / _pace
	for w in _workers.size():
		# Mengayun palu: naik pelan, turun cepat.
		var t := fposmod(_time * 1.9 + w * 0.5, 1.0)
		_workers[w].rotation.x = -0.18 * sin(t / 0.7 * PI / 2) if t < 0.7 else lerpf(-0.18, 0.3, (t - 0.7) / 0.3)
	if _arm:
		_arm.rotation.y = -0.35 + 0.45 * sin(_time * 1.5)
		_load.position.y = -1.0 + 0.22 * sin(_time * 2.2)


## Kepulan debu kertas di kaki bangunan.
func dust() -> void:
	var p := CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.22
	s.radial_segments = 8
	s.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("efe2c4")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.material = mat
	p.mesh = s
	p.amount = 12
	p.lifetime = 0.9 * _pace
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.8, 0.02, 0.6)
	p.direction = Vector3.UP
	p.spread = 70
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.6
	var c := Curve.new()
	c.add_point(Vector2(0, 0.2))
	c.add_point(Vector2(0.35, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	add_child(p)
