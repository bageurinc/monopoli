class_name Crowd
extends Node3D
## Warga di alun-alun. Tiap orang memilih tujuan sendiri: mengitari roket,
## menyusuri jalan setapak, lalu berhenti melihat-lihat sebelum jalan lagi.

enum Mode { RING, OUT, BACK, LOOK }

const PER_SHIRT := 4
const LANE := 3.0  ## jari-jari rata-rata jalur mengitari roket
const HEIGHT := 0.1
## Putaran langkah per satuan jarak, supaya kaki tidak tampak meluncur.
const STRIDE := 11.0

var _meshes: Array[MultiMesh] = []
var _people: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init(shirts: Array[Color]) -> void:
	_rng.seed = 5
	var mat := MeshKit.material().duplicate() as ShaderMaterial
	mat.set_shader_parameter("walker", true)
	for c in shirts.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		# Tanpa warna per orang, perender Compatibility menggambarnya hitam.
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Models.walker(shirts[c])
		mm.instance_count = PER_SHIRT
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		# Batas tetap, karena orang-orangnya berpindah tiap frame.
		node.custom_aabb = AABB(Vector3(-6, 0, -10), Vector3(12, 2, 20))
		add_child(node)
		_meshes.append(mm)
		for k in PER_SHIRT:
			mm.set_instance_color(k, Color.WHITE)
			var j := _people.size()
			var a := TAU * j * 0.381966
			var w := {
				"mm": c, "idx": k, "mode": Mode.RING, "r": LANE + _rng.randf_range(-0.18, 0.45),
				"dir": 1.0 if j % 2 else -1.0, "pace": _rng.randf_range(0.42, 0.68), "speed": 0.0,
				"phase": _rng.randf() * TAU, "side": _rng.randf_range(0.25, 0.6), "wait": 0.0, "wave": 0.0,
				"goal": 0.0, "end": Vector2.ZERO, "face": 0.0, "size": _rng.randf_range(1.12, 1.35),
			}
			w.pos = Vector2.from_angle(a) * w.r
			w.yaw = a + PI / 2 * w.dir
			_people.append(w)
			_stroll(w)
			# Sebagian mulai di jalan setapak supaya alun-alun langsung ramai merata.
			if j % 3 == 0:
				var way := Vector2.from_angle(w.goal)
				_leave(w)
				w.pos = way * _rng.randf_range(4.0, 5.0 if absf(way.x) > 0.5 else 8.0) + way.orthogonal() * w.side
	for j in 60:
		advance(0.05, 0.0)


## Mengitari roket sampai mulut salah satu dari empat jalan setapak.
func _stroll(w: Dictionary) -> void:
	w.mode = Mode.RING
	w.goal = _rng.randi() % 4 * PI / 2
	w.dir = signf(angle_difference((w.pos as Vector2).angle(), w.goal) + 0.001)


func _leave(w: Dictionary) -> void:
	w.mode = Mode.OUT
	var way := Vector2.from_angle(w.goal)
	var far := _rng.randf_range(3.9, 4.3) if absf(way.x) > 0.5 else _rng.randf_range(5.0, 8.4)
	w.end = way * far + way.orthogonal() * w.side


func _pause(w: Dictionary, face: float) -> void:
	w.mode = Mode.LOOK
	w.wait = _rng.randf_range(1.8, 5.0)
	w.face = face
	w.wave = w.wait if _rng.randf() < 0.3 else 0.0


static func breathing(world_time: float, phase: float) -> float:
	return sin(world_time * 2.0 + phase)


func advance(dt: float, world_time: float) -> void:
	for w: Dictionary in _people:
		var pos: Vector2 = w.pos
		var aim := pos
		var want: float = w.pace
		match w.mode:
			Mode.RING:
				var a := pos.angle()
				var left := angle_difference(a, w.goal)
				if absf(left) < 0.16:
					if _rng.randf() < 0.45:
						_pause(w, (-pos).angle())
					else:
						_leave(w)
				aim = Vector2.from_angle(a + w.dir * 0.3) * w.r
			Mode.OUT:
				aim = w.end
				want *= clampf(pos.distance_to(w.end) / 0.5, 0.25, 1.0)
				if pos.distance_to(w.end) < 0.18:
					_pause(w, _rng.randf() * TAU)
			Mode.BACK:
				var way := Vector2.from_angle(w.goal)
				aim = way * w.r - way.orthogonal() * w.side
				if pos.length() < w.r + 0.2:
					_stroll(w)
			Mode.LOOK:
				want = 0.0
				w.wait -= dt
				w.wave = maxf(w.wave - dt, 0.0)
				if w.wait <= 0.0:
					if pos.length() > LANE + 0.8:
						w.mode = Mode.BACK
					elif _rng.randf() < 0.5:
						_leave(w)
					else:
						_stroll(w)
		# Menyingkir sedikit dari orang lain, bukan menembusnya.
		var push := Vector2.ZERO
		for o: Dictionary in _people:
			var d: Vector2 = pos - o.pos
			var n := d.length_squared()
			if n < 0.16 and n > 0.0001:
				push += d.normalized() * (0.4 - sqrt(n))
		var head: float = w.face if w.mode == Mode.LOOK else (aim - pos + push * 1.5).angle()
		var turn := angle_difference(w.yaw, head)
		w.yaw += turn * (1.0 - exp(-4.5 * dt))
		# Melambat saat berbelok tajam, lalu mempercepat pelan-pelan.
		want *= clampf(1.0 - absf(turn) / 2.0, 0.15, 1.0)
		w.speed = move_toward(w.speed, want, 0.9 * dt)
		w.phase += w.speed * dt * STRIDE
		w.pos = pos + Vector2.from_angle(w.yaw) * w.speed * dt + push * dt * 1.2
		# Jaga jarak dari gerbong, termasuk saat berpapasan.
		if w.pos.length_squared() < 2.72 * 2.72:
			w.pos = w.pos.normalized() * 2.72
		var go := clampf(w.speed / 0.45, 0.0, 1.0)
		var breath := breathing(world_time, w.phase * 0.1 + w.side * 20.0) * (1.0 - go)
		var bob := 0.022 * go * (1.0 - cos(w.phase * 2.0)) + 0.006 * breath
		var lean := Basis(Vector3.UP, PI / 2 - w.yaw) * Basis.from_euler(Vector3(0.10 * go, 0.05 * breath, 0.05 * go * sin(w.phase)))
		var mm := _meshes[w.mm]
		mm.set_instance_transform(w.idx, Transform3D(lean.scaled(Vector3.ONE * w.size), Vector3(w.pos.x, HEIGHT + bob, w.pos.y)))
		mm.set_instance_custom_data(w.idx, Color(fposmod(w.phase, TAU), go, smoothstep(0.0, 0.4, w.wave), 0))
