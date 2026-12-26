extends MeshInstance3D
## Bidak menghadap +Z. Semua profesi memakai sendi dan waktu langkah yang sama.

const SKIN := Color("dc955e")
const HAIR := Color("382323")
const AMBER := Color("ffbc19")
const BOOT := Color("a65d2e")
const HIP := 0.28
const BASE := 0.17
const NAVY := Color("234469")
const INK := Color("302c3b")
const CORAL := Color("d84332")
const CREAM := Models.WHITE
const GOLD := Models.GOLD

var role: String
var cloth: Color
var accent: Color
var royal: bool
var job: int

var contact := Sprite3D.new()
var torso := Node3D.new()
var head: MeshInstance3D
var arms: Array[MeshInstance3D] = []
var legs: Array[MeshInstance3D] = []
var moving := false
var jumping := false
var foot := 1.0


func _init(id: int, color: Color, kingdom: bool) -> void:
	job = id
	royal = kingdom
	role = Characters.appearance(id, royal).name
	name = role
	mesh = Models.token_base(color)
	cloth = color
	# Warna pemain pada bagian besar, warna profesi pada lapisan dan lis.
	if royal:
		accent = [Color("95462e"), Color("8b3b71"), Color("126957"), NAVY, CREAM, CORAL][job]
	else:
		accent = [Color("176571"), Color("a73656"), INK, NAVY, INK, Color("633f31")][job]
	# Bayangan kontak di atas alas tetap terlihat pada kualitas grafis rendah.
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color("242139bb"), Color("24213900")])
	contact.texture = soft
	contact.axis = Vector3.AXIS_Y
	contact.position.y = BASE + 0.006
	contact.pixel_size = 0.82 / soft.width
	contact.render_priority = -1
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	add_child(torso)
	torso.position.y = BASE + HIP
	torso.add_child(_vest())
	head = _head()
	head.position.y = 0.63
	torso.add_child(head)
	for side in [-1, 1]:
		var arm := _arm(side == -1)
		arm.position = Vector3(side * 0.25, 0.27, 0)
		torso.add_child(arm)
		arms.append(arm)
		var leg := _leg()
		leg.position = Vector3(side * 0.115, BASE + HIP, 0)
		add_child(leg)
		legs.append(leg)
	land()


func _head() -> MeshInstance3D:
	var k := MeshKit.new()
	var brow: float = [0.13, -0.12, 0.03, -0.04, 0.18, 0.08][job]
	k.dome(Vector3(0, -0.32, 0), 0.355, SKIN, 0.92, true, 16)
	k.dome(Vector3(0, -0.27, -0.08), 0.34, HAIR, 0.86, true, 16)
	for s in [-1.0, 1.0]:
		k.dome(Vector3(s * 0.34, -0.12, 0.01), 0.061, SKIN, 1.25, true)
		k.dome(Vector3(s * 0.135, -0.064, 0.311), 0.045, HAIR, 1.38, true)
		k.dome(Vector3(s * 0.135 - 0.009, 0.004, 0.353), 0.013, Models.WHITE, 1.0, true)
		k.xf = Transform3D(Basis(Vector3.UP, s * 0.4) * Basis(Vector3.BACK, s * brow), Vector3(s * 0.134, 0.069, 0.311))
		k.box(Vector3.ZERO, Vector3(0.127, 0.03, 0.026), HAIR)
		k.home()
	if job in [1, 3, 4]:
		# Garis senyum mengikuti lengkungan pipi.
		for s in [-1.0, 1.0]:
			k.xf = Transform3D(Basis(Vector3.BACK, s * 0.29), Vector3(s * 0.039, -0.153, 0.306))
			k.box(Vector3.ZERO, Vector3(0.089, 0.023, 0.031), Color("822e23"))
			if job == 1:
				k.home()
				k.dome(Vector3(s * 0.211, -0.113, 0.256), 0.047, Color("dd7766"), 0.51, true)
		k.home()
	else:
		k.dome(Vector3(0, -0.222, 0.277), 0.088, Color("712f22"), 0.58, true)
		k.box(Vector3(0, -0.18, 0.367), Vector3(0.115, 0.026, 0.014), Models.WHITE)
	if job in [0, 5]:
		for s in [-1.0, 1.0]:
			k.xf = Transform3D(Basis(Vector3.BACK, -s * 0.24), Vector3(s * 0.067, -0.113, 0.328))
			k.dome(Vector3(0, -0.037, 0), 0.079, HAIR, 0.47, true)
		k.home()
	k.dome(Vector3(0, -0.107, 0.36), 0.057, SKIN, 0.83, true)
	if royal:
		_royal_headwear(k)
		return k.node()
	match role:
		"Mandor":
			# Helm dengan bibir lebar dan tiga rusuk timbul.
			k.cyl(Vector3(0, 0.122, 0.035), 0.399, 0.044, cloth.darkened(0.1), 20, 0.388)
			k.dome(Vector3(0, 0.154, -0.016), 0.37, cloth, 0.73, false, 16)
			for s in [-1.0, 0.0, 1.0]:
				var r := 0.39 if s == 0 else 0.349
				k.xf = Transform3D(Basis.from_scale(Vector3(0.09, 1, 1)), Vector3(s * 0.16, 0.155, -0.016))
				k.dome(Vector3.ZERO, r, cloth.lightened(0.22), 0.74, false, 12)
		"Juragan":
			k.dome(Vector3(0, 0.09, -0.02), 0.366, HAIR, 0.79, false, 16)
			k.dome(Vector3(0, 0.26, -0.18), 0.177, HAIR, 0.9, true, 12)
			k.cyl(Vector3(0, 0.36, -0.18), 0.176, 0.066, cloth, 12)
			for i in 5:
				k.xf = Transform3D(Basis(Vector3.BACK, TAU * i / 5), Vector3(0.24, 0.218, 0.232))
				k.dome(Vector3(0, 0.012, 0), 0.054, accent, 1.1, true)
			k.home()
			k.dome(Vector3(0.24, 0.17, 0.28), 0.045, CREAM, 1.0, true)
			for side in [-1, 1]:
				k.dome(Vector3(side * 0.35, -0.154, 0.04), 0.034, GOLD, 1.4, true)
		"Kurir":
			k.dome(Vector3(0, 0.1, 0), 0.37, cloth, 0.8, false, 16)
			k.box(Vector3(0, 0.1, 0.34), Vector3(0.49, 0.052, 0.237), accent)
			k.box(Vector3(0, 0.155, 0.322), Vector3(0.158, 0.102, 0.042), CREAM)
			k.box(Vector3(0, 0.19, 0.349), Vector3(0.115, 0.03, 0.01), CORAL)
			k.dome(Vector3(0, 0.38, 0), 0.052, AMBER, 0.54, true)
			for side in [-1, 1]:
				k.dome(Vector3(side * 0.34, -0.12, 0), 0.074, INK, 1.36, true)
		"Pelaut":
			k.cyl(Vector3(0, 0.11, 0), 0.365, 0.1, NAVY, 16)
			k.cyl(Vector3(0, 0.2, 0), 0.37, 0.133, cloth, 16, 0.415)
			k.dome(Vector3(0, 0.33, 0), 0.415, CREAM.lerp(cloth, 0.36), 0.18, false, 16)
			k.box(Vector3(0, 0.1, 0.315), Vector3(0.48, 0.044, 0.232), NAVY)
			k.dome(Vector3(0, 0.17, 0.38), 0.055, GOLD, 1.18, true)
		"Pengacara":
			k.dome(Vector3(0, 0.115, -0.025), 0.37, HAIR, 0.71, false, 16)
			k.dome(Vector3(-0.12, 0.132, 0.095), 0.247, HAIR, 0.54, true, 12)
			for s in [-1.0, 1.0]:
				k.at(Vector3(s * 0.136, 0, 0.365), s * 0.25)
				for edge in [-1, 1]:
					k.box(Vector3(0, edge * 0.081 - 0.012, 0), Vector3(0.218, 0.024, 0.027), INK)
					k.box(Vector3(edge * 0.098, -0.086, 0), Vector3(0.021, 0.154, 0.027), INK)
			k.home()
			k.box(Vector3(0, 0, 0.39), Vector3(0.075, 0.023, 0.025), INK)
		"Makelar":
			k.cyl(Vector3(0, 0.115, 0), 0.356, 0.232, cloth.darkened(0.19), 16, 0.328)
			k.cyl(Vector3(0, 0.118, 0), 0.361, 0.044, INK, 16)
			k.box(Vector3(0, 0.195, 0.344), Vector3(0.067, 0.061, 0.026), GOLD)
	return k.node()


func _royal_headwear(k: MeshKit) -> void:
	k.cyl(Vector3(0, 0.115, 0), 0.373, 0.153, cloth, 16, 0.337)
	k.dome(Vector3(0, 0.26, 0), 0.34, cloth, 0.43, false, 16)
	k.cyl(Vector3(0, 0.117, 0), 0.378, 0.06, accent, 16)
	k.cyl(Vector3(0, 0.17, 0), 0.374, 0.024, GOLD, 16)
	match role:
		"Undagi":
			# Ikat kepala bersimpul.
			for side in [-1, 1]:
				k.xf = Transform3D(Basis(Vector3.BACK, side * 0.71), Vector3(0, 0.192, 0.297))
				k.box(Vector3.ZERO, Vector3(0.088, 0.232, 0.089), accent)
		"Saudagar":
			k.dome(Vector3(0, 0.306, -0.09), 0.152, accent, 0.74, true, 12)
			k.cyl(Vector3(0, 0.38, -0.09), 0.156, 0.031, GOLD, 12)
			for i in 7:
				k.at(Vector3.ZERO, (i - 3) * 0.28)
				k.dome(Vector3(0, 0.173, 0.352), 0.043, CREAM, 1.0, true)
		"Utusan":
			k.xf = Transform3D(Basis(Vector3.BACK, -0.55), Vector3(0.21, 0.175, 0.234))
			k.dome(Vector3.ZERO, 0.068, accent, 2.18, true)
			k.dome(Vector3(-0.063, 0.013, 0.02), 0.05, CREAM, 2.14, true)
		"Nakhoda":
			k.box(Vector3(0, 0.105, 0.32), Vector3(0.493, 0.041, 0.229), accent)
			k.cyl(Vector3(0, 0.256, 0), 0.337, 0.083, CREAM, 16, 0.392)
		"Patih":
			k.cyl(Vector3(0, 0.251, 0), 0.348, 0.128, cloth, 12, 0.279)
			k.cyl(Vector3(0, 0.363, 0), 0.291, 0.041, GOLD, 12)
			k.dome(Vector3(0, 0.397, 0), 0.267, accent, 0.27, false, 12)
		"Panglima":
			k.xf = Transform3D(Basis.from_scale(Vector3(0.24, 1, 1)), Vector3(0, 0.251, 0))
			k.dome(Vector3.ZERO, 0.387, accent, 0.78, false, 16)
	k.home()
	k.dome(Vector3(0, 0.138, 0.369), 0.063, GOLD, 1.19, true)
	k.dome(Vector3(0, 0.157, 0.413), 0.037, accent, 1.25, true)


func _vest() -> MeshInstance3D:
	var k := MeshKit.new()
	k.cyl(Vector3.ZERO, 0.235, 0.35, cloth, 14, 0.207)
	k.cyl(Vector3(0, -0.034, 0), 0.238, 0.072, GOLD if royal else HAIR, 14)
	k.box(Vector3(0, -0.026, 0.235), Vector3(0.107, 0.06, 0.028), GOLD)
	if royal:
		k.cyl(Vector3(0, -0.11, 0), 0.263, 0.098, accent, 14, 0.232)
		k.cyl(Vector3(0, 0.245, 0), 0.225, 0.058, accent, 14)
		if role in ["Utusan", "Panglima", "Undagi"]:
			k.xf = Transform3D(Basis(Vector3.BACK, -0.78), Vector3(0, 0.154, 0.229))
			k.box(Vector3(0, -0.211, 0), Vector3(0.072, 0.422, 0.028), accent)
			k.home()
		k.dome(Vector3(0, 0.14, 0.234), 0.053, GOLD, 1.15, true)
		return k.node()
	match role:
		"Mandor":
			k.cyl(Vector3(0, 0.117, 0), 0.231, 0.044, CREAM, 14)
			k.box(Vector3(0, 0.04, 0.208), Vector3(0.052, 0.3, 0.035), accent)
			for s in [-1.0, 1.0]:
				k.at(Vector3.ZERO, s * 0.55)
				k.box(Vector3(0, 0.16, 0.21), Vector3(0.045, 0.17, 0.025), CREAM)
		"Kurir":
			k.cyl(Vector3(0, 0.213, 0), 0.222, 0.041, CREAM, 14)
			k.xf = Transform3D(Basis(Vector3.BACK, 0.74), Vector3(0, 0.171, 0.233))
			k.box(Vector3(0, -0.222, 0), Vector3(0.058, 0.444, 0.029), accent)
			k.home()
			k.box(Vector3(0, 0, -0.299), Vector3(0.49, 0.405, 0.298), Color("bc7b41"))
			k.box(Vector3(0, -0.003, -0.299), Vector3(0.085, 0.414, 0.307), cloth)
			k.box(Vector3(-0.113, 0.171, -0.45), Vector3(0.12, 0.096, 0.013), CREAM)
		"Juragan":
			k.box(Vector3(0, 0.014, 0.2), Vector3(0.278, 0.265, 0.062), CREAM)
			k.box(Vector3(0, 0.105, 0.234), Vector3(0.173, 0.069, 0.02), accent)
			k.box(Vector3(0, 0.243, 0.235), Vector3(0.115, 0.041, 0.02), GOLD)
		"Pelaut":
			for i in 3:
				k.cyl(Vector3(0, 0.059 + i * 0.095, 0), 0.235 - i * 0.007, 0.042, accent if i == 1 else CREAM, 14)
			k.box(Vector3(0, 0.155, 0.232), Vector3(0.065, 0.148, 0.029), CORAL)
		"Pengacara":
			for s in [-1, 1]:
				k.box(Vector3(0.115 * s, 0.041, 0.184), Vector3(0.063, 0.266, 0.046), INK)
				k.box(Vector3(0.043 * s, 0.105, 0.218), Vector3(0.07, 0.205, 0.036), CREAM)
		"Makelar":
			k.box(Vector3(0, 0.12, 0.212), Vector3(0.166, 0.195, 0.042), CREAM)
			k.box(Vector3(0, 0.058, 0.24), Vector3(0.062, 0.244, 0.03), CORAL)
			k.box(Vector3(0.155, 0.178, 0.147), Vector3(0.104, 0.062, 0.047), GOLD)
	return k.node()


func _arm(carry: bool) -> MeshInstance3D:
	var k := MeshKit.new()
	var sleeve := cloth.darkened(0.14) if role in ["Juragan", "Makelar", "Saudagar", "Nakhoda"] else accent
	k.dome(Vector3(0, -0.128, 0), 0.094, sleeve, 1.17, true)
	k.cyl(Vector3(0, -0.152, 0), 0.098, 0.052, GOLD if royal else CREAM, 10)
	var grip := Vector3(0, -0.284, 0.125)
	if carry:
		if royal:
			grip = Vector3(-0.075, -0.284, 0.13)
		elif role == "Pengacara":
			grip = Vector3(-0.06, -0.282, 0.209)
		elif role == "Makelar":
			grip = Vector3(-0.084, -0.266, 0.107)
		elif role == "Pelaut":
			grip = Vector3(-0.025, -0.242, 0.164)
	k.dome(Vector3(grip.x * 0.5, -0.268, grip.z * 0.48), 0.083, SKIN, 1.1, true)
	k.dome(grip, 0.082, SKIN, 1.0, true)
	if not carry:
		return k.node()
	if royal:
		k.at(Vector3(-0.09, -0.21, 0.135))
		match role:
			"Undagi":
				k.cyl(Vector3(0, -0.17, 0), 0.028, 0.36, Models.WOOD)
				k.box(Vector3(0, 0.126, 0), Vector3(0.264, 0.119, 0.131), Models.WOOD)
				k.box(Vector3(0, 0.12, 0), Vector3(0.065, 0.132, 0.14), GOLD)
			"Saudagar":
				k.dome(Vector3(0, -0.227, 0.077), 0.137, Models.WOOD, 0.94, true)
				k.cyl(Vector3(0, -0.02, 0.077), 0.069, 0.073, GOLD, 10, 0.11)
				k.cyl(Vector3(0, -0.023, 0.077), 0.085, 0.036, accent)
			"Utusan":
				k.cyl(Vector3(0, -0.209, 0.038), 0.069, 0.382, CREAM)
				k.cyl(Vector3(0, -0.071, 0.038), 0.074, 0.064, CORAL)
				k.dome(Vector3(0, -0.076, 0.107), 0.036, GOLD, 1.0, true)
			"Nakhoda":
				k.xf = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(-0.09, -0.31, -0.06))
				k.cyl(Vector3.ZERO, 0.049, 0.36, NAVY)
				k.cyl(Vector3(0, 0.317, 0), 0.078, 0.105, GOLD)
				k.cyl(Vector3(0, 0.419, 0), 0.052, 0.01, INK)
			"Patih":
				k.cyl(Vector3(0, -0.246, 0), 0.03, 0.69, Models.WOOD)
				k.dome(Vector3(0, 0.415, 0), 0.073, GOLD, 1.3, true)
			"Panglima":
				k.cyl(Vector3(0, -0.235, 0), 0.027, 0.69, Models.WOOD)
				k.cyl(Vector3(0, 0.366, 0), 0.047, 0.082, CORAL)
				k.cone(Vector3(0, 0.444, 0), 0.076, 0.223, CREAM, 6)
		return k.node()
	match role:
		"Mandor":
			k.xf = Transform3D(Basis(Vector3.RIGHT, 1.32), Vector3(-0.026, -0.19, -0.16))
			k.cyl(Vector3.ZERO, 0.081, 0.49, Color("408cca"), 12)
			k.cyl(Vector3(0, 0.49, 0), 0.077, 0.008, Models.WHITE, 12)
			k.cyl(Vector3(0, 0.498, 0), 0.048, 0.004, Models.DARK, 12)
			k.cyl(Vector3(0, 0.37, 0), 0.083, 0.024, Models.WHITE, 12)
		"Juragan":
			k.cyl(Vector3(-0.052, -0.356, 0.217), 0.126, 0.161, Color("bd763b"), 12, 0.182)
			k.cyl(Vector3(-0.052, -0.22, 0.217), 0.19, 0.036, cloth, 12)
			for i in 3:
				k.dome(Vector3(-0.141 + i * 0.087, -0.222, 0.23 + 0.054 * (i % 2)), 0.075, [CORAL, AMBER, Models.LEAF][i], 1.08, true)
		"Pelaut":
			for i in 12:
				k.xf = Transform3D(Basis(Vector3.BACK, TAU * i / 12), Vector3(-0.026, -0.224, 0.245))
				k.box(Vector3(0, 0.103, 0), Vector3(0.099, 0.089, 0.092), CORAL if i % 3 == 0 else CREAM)
		"Pengacara":
			k.cyl(Vector3(-0.075, -0.329, 0.268), 0.022, 0.421, GOLD)
			k.box(Vector3(-0.075, 0.046, 0.268), Vector3(0.376, 0.031, 0.04), GOLD)
			for s in [-1, 1]:
				var x: float = -0.075 + s * 0.158
				k.cyl(Vector3(x, -0.095, 0.268), 0.011, 0.15, GOLD)
				k.cyl(Vector3(x, -0.134, 0.268), 0.036, 0.052, GOLD, 10, 0.081)
		"Makelar":
			k.box(Vector3(-0.098, -0.465, 0.106), Vector3(0.194, 0.234, 0.344), accent)
			k.box(Vector3(-0.098, -0.244, 0.106), Vector3(0.058, 0.058, 0.149), GOLD)
			k.box(Vector3(-0.098, -0.361, 0.28), Vector3(0.06, 0.064, 0.02), GOLD)
	return k.node()


func _leg() -> MeshInstance3D:
	var k := MeshKit.new()
	k.cyl(Vector3(0, -0.2, 0), 0.092, 0.245, Models.DARK, 10, 0.111)
	var shoe := BOOT
	if role in ["Kurir", "Pelaut"]:
		shoe = CREAM
	elif role in ["Pengacara", "Makelar", "Patih", "Panglima"]:
		shoe = INK
	k.box(Vector3(0, -HIP, 0.04), Vector3(0.193, 0.052, 0.274), HAIR)
	k.box(Vector3(0, -HIP + 0.037, 0.045), Vector3(0.19, 0.105, 0.266), shoe)
	k.cyl(Vector3(0, -0.17, 0), 0.103, 0.045, cloth if shoe == CREAM else shoe.lightened(0.15), 10)
	return k.node()


func idle(world_time: float, seat: int) -> void:
	if moving:
		return
	var breath := Crowd.breathing(world_time, seat * 1.4)
	torso.position.y = BASE + HIP + 0.009 * breath
	head.rotation = Vector3(-0.48 + 0.024 * breath, 0.08 * breath, 0)
	arms[1].rotation.x = -0.12 + 0.06 * breath


func hop(jump: bool) -> void:
	moving = true
	jumping = jump
	foot = -foot


func step(progress: float) -> void:
	var lift := sin(PI * progress)
	contact.modulate.a = 1.0 - 0.22 * lift
	var swing := foot * lift
	torso.position.y = BASE + HIP + 0.024 * lift
	torso.rotation = Vector3(0.08 * lift, 0.13 * swing, 0.045 * swing)
	head.rotation = Vector3(-0.48 - 0.1 * lift, -0.08 * swing, 0)
	arms[0].rotation.x = (-0.55 if role == "Kurir" else -0.16) * swing
	arms[1].rotation.x = -0.12 - (1.55 * lift if jumping else -0.62 * swing)
	for i in 2:
		var angle := swing * (0.59 if i == 0 else -0.59)
		legs[i].rotation.x = angle
		legs[i].position.y = BASE + HIP * cos(angle) + (0.179 if angle > 0 else 0.098) * absf(sin(angle)) + 0.024 * lift


func land() -> void:
	moving = false
	jumping = false
	step(0.0)
