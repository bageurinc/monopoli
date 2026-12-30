extends Node3D
## Miniatur Blender menghadap +X. Jalur dan gerak sendi dihitung dalam waktu lokal peta.
const RAIL := 2.23
const LINKS := 13

var _time := 0.0
var _birds: Array[Node3D] = []
var _cars: Array[Node3D] = []
var _plane: Node3D
var _propeller: Node3D
var _dragon: Array[Node3D] = []


func _init(royal: bool) -> void:
	var scene := preload("res://assets/animated/naga.gltf") if royal else preload("res://assets/animated/wisata.gltf")
	var parts := scene.instantiate()
	add_child(parts)
	for part: MeshInstance3D in parts.get_children():
		part.material_override = MeshKit.material()
	if royal:
		_dragon.append(parts.get_node("Naga"))
		var link := parts.get_node("Sisik")
		_dragon.append(link)
		for i in range(2, LINKS):
			var copy := link.duplicate()
			parts.add_child(copy)
			_dragon.append(copy)
	else:
		_cars.append(parts.get_node("Lokomotif"))
		_cars.append(parts.get_node("Gerbong"))
		var car := _cars[1].duplicate()
		parts.add_child(car)
		_cars.append(car)
		for wagon in _cars:
			wagon.scale = Vector3.ONE * 0.71
		_plane = parts.get_node("Pesawat")
		_propeller = parts.get_node("Baling")
		_propeller.owner = null
		_propeller.reparent(_plane, false)
		_propeller.position.x = 1.145
		_rails()
	_flock()
	_process(0.0)


func _rails() -> void:
	var k := MeshKit.new()
	for i in 40:
		var angle := i * TAU / 40
		k.at(Vector3.FORWARD.rotated(Vector3.UP, angle) * RAIL, angle)
		k.box(Vector3.UP * 0.11, Vector3(0.088, 0.036, 0.46), Color("915132"))
	k.home()
	for r in [RAIL - 0.14, RAIL + 0.14]:
		k.lathe(Vector3.ZERO, [Vector2(r - 0.024, 0.125), Vector2(r - 0.024, 0.17),
			Vector2(r + 0.024, 0.17), Vector2(r + 0.024, 0.125)], 28, Color("424555"))
	add_child(k.node())


func _flock() -> void:
	var body := MeshKit.new()
	body.dome(Vector3.ZERO, 0.11, Color("fff8df"), 0.78, true, 6)
	body.box(Vector3(0.105, 0, 0), Vector3(0.1, 0.04, 0.054), Ui.MANGO)
	var bird := body.node()
	for side in [-1, 1]:
		var wing := MeshKit.new()
		var outline := [Vector3(-0.086, 0, 0), Vector3(0.067, 0, 0),
			Vector3(0.052, 0.08, 0.24 * side), Vector3(-0.15, 0.05, 0.52 * side)]
		for normal in [Vector3.UP, Vector3.DOWN]:
			wing.poly(outline, Color("fff8df"), normal)
		bird.add_child(wing.node())
	for i in 5:
		var copy := bird if i == 0 else bird.duplicate()
		add_child(copy)
		_birds.append(copy)


func _process(delta: float) -> void:
	_time += minf(delta, 0.05)
	for i in _birds.size():
		var a := _time * 0.26 - ((i + 1) / 2) * 0.1
		var bird := _birds[i]
		var r := 8.4 + (i if i % 2 else -i) * 0.38
		bird.position = Vector3(r * sin(a), 5.1 + 0.32 * sin(2 * a), -r * cos(a))
		bird.rotation.y = -a
		var flap := 0.22 + 0.56 * sin(_time * 11 + i) * smoothstep(-0.85, 0.2, sin(_time * 1.8 + i))
		bird.get_child(0).rotation.x = flap
		bird.get_child(1).rotation.x = -flap
	if _plane:
		for i in _cars.size():
			var a := _time * 0.71 - i * 0.36
			_cars[i].position = Vector3(RAIL * sin(a), 0.164, -RAIL * cos(a))
			_cars[i].rotation.y = -a
		_flight()
	else:
		_serpent()


func _flight() -> void:
	# Menyentuh air di sela dua perahu di sungai selatan, sekali tiap selang perahu.
	var period := Fleet.GAP / Fleet.SPEED
	var a := TAU * (fposmod(_time - 5.0 + period / 2, period) / period - 0.5)
	var lift := smoothstep(0.08, 0.55, absf(a))
	_plane.position = Vector3(14.5 * sin(a), -0.61 + 5.2 * lift, 18.0 * cos(a))
	_plane.rotation = Vector3(-0.29 * lift, atan2(18.0 * sin(a), 14.5 * cos(a)), 0)
	_plane.rotate_object_local(Vector3.BACK, signf(a) * 0.45 * sin(PI * lift))
	_propeller.rotation.x = _time * 35.0


func _serpent() -> void:
	# Tiap ruas menempuh jejak kepala. Jarak mengecil mengikuti lebar ekor.
	var a := _time * 0.23
	var previous := Vector3.ZERO
	for i in _dragon.size():
		var part := _dragon[i]
		var s := 1.0 - 0.73 * pow(float(i) / (_dragon.size() - 1), 2)
		var radius := 16.8 + 0.44 * sin(a * 6)
		part.position = Vector3(radius * sin(a), 3.7 + 0.59 * sin(a * 9), -radius * cos(a))
		var direction := previous - part.position if i else Vector3(cos(a), 0.31 * cos(a * 9), sin(a))
		part.rotation = Vector3(0, atan2(-direction.z, direction.x), asin(direction.normalized().y))
		part.scale = Vector3.ONE * s
		previous = part.position
		a -= (0.59 if i == 0 else 0.426 * s) / radius
