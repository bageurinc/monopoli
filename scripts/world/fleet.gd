class_name Fleet
extends Node3D
## Kapal yang berlayar mengelilingi pulau, beriringan di jalur persegi bersudut bulat.

const SPEED := 1.25
const COUNT := 7
const TURN := 3.4  ## jari-jari belokan

var _half := Vector2.ZERO  ## setengah ukuran jalur
var _ships: Array[Node3D] = []
var _time := 0.0


func _init(half: Vector2) -> void:
	_half = half


func _ready() -> void:
	var hulls: Array[Color] = [Color("8c4a2a"), Color("a8552f"), Color("6b4a34")]
	var sails: Array[Color] = [Color("fff8ea"), Color("ffe3b0"), Color("f7d3c4")]
	var foam := ShaderMaterial.new()
	foam.shader = preload("res://scripts/world/wake.gdshader")
	var trail := PlaneMesh.new()
	trail.size = Vector2(4.6, 2.0)
	trail.material = foam
	for i in COUNT:
		var ship := Node3D.new()
		var kit := MeshKit.new()
		Models._ship(kit, Vector3.ZERO, [1.7, 1.45, 1.6][i % 3], hulls[i % 3], sails[i % 3], false)
		ship.add_child(kit.node())
		var wake := MeshInstance3D.new()
		wake.mesh = trail
		wake.position = Vector3(-1.35, 0.06, 0)
		wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(wake)
		add_child(ship)
		_ships.append(ship)
	_process(0.0)


func _length() -> float:
	if _half.x == _half.y:
		return TAU * _half.x
	return 4.0 * (_half.x + _half.y - 2.0 * TURN) + TAU * TURN


## Titik dan arah di jalur setelah berlayar sejauh s.
func track(s: float) -> Transform2D:
	if _half.x == _half.y:
		var angle := s / _half.x
		return Transform2D(angle, Vector2.from_angle(angle - PI / 2) * _half.x)
	s = fposmod(s, _length())
	var straight := [2.0 * (_half.x - TURN), 2.0 * (_half.y - TURN)]
	var at := Vector2(-_half.x + TURN, -_half.y)
	var a := 0.0
	for side in 4:
		var run: float = straight[side % 2]
		if s <= run:
			return Transform2D(a, at + Vector2.from_angle(a) * s)
		s -= run
		at += Vector2.from_angle(a) * run
		var center := at + Vector2.from_angle(a + PI / 2) * TURN
		var arc := TURN * PI / 2
		if s <= arc:
			a += s / TURN
			return Transform2D(a, center - Vector2.from_angle(a + PI / 2) * TURN)
		s -= arc
		a += PI / 2
		at = center - Vector2.from_angle(a + PI / 2) * TURN
	return Transform2D(a, at)


func _process(dt: float) -> void:
	_time += minf(dt, 0.05)
	var gap := _length() / COUNT
	for i in COUNT:
		var phase := i * 2.4
		# Jarak antarkapal sedikit berubah-ubah supaya tidak seperti rel kereta.
		var s := i * gap + _time * SPEED + sin(_time * 0.13 + phase) * 2.2
		var here := track(s)
		var drift := sin(_time * 0.21 + phase) * 0.35
		var pos := here.origin + here.y * drift
		var ship := _ships[i]
		ship.position = Vector3(pos.x, 0, pos.y)
		ship.rotation.y = -here.get_rotation() - cos(_time * 0.21 + phase) * 0.06
		# Hanya badan kapal yang mengangguk dan oleng; buihnya tetap rata air.
		var hull := ship.get_child(0) as Node3D
		hull.position.y = 0.05 * sin(_time * 1.5 + phase)
		hull.rotation = Vector3(0.08 * sin(_time * 1.05 + phase), 0, 0.055 * sin(_time * 1.5 + phase + 0.8))
