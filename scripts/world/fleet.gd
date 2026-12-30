class_name Fleet
extends Node3D
## Perahu kecil yang datang dari tepi meja, menyusuri satu sisi pulau, lalu
## pergi lewat ujung sungai yang lain. Tidak ada yang berputar mengelilingi pulau.

const SPEED := 1.5
const PER_RIVER := 6
const REACH := 72.0  ## perahu muncul dan hilang sejauh ini, di luar layar
const GAP := 2.0 * REACH / PER_RIVER

var _corner := Vector2.ZERO  ## persilangan sungai di sudut pulau
var _ships: Array[Node3D] = []
var _start: Array[float] = []
var _time := 0.0


func _init(corner: Vector2) -> void:
	_corner = corner
	# Di tiap persilangan, perahu dua sungai lewat bergantian berselang setengah
	# jarak antarperahu, jadi tidak pernah bertabrakan.
	var c := corner
	_start = [c.y - c.x - GAP / 2, GAP / 2 - c.x - c.y, 0.0, -2.0 * c.x]


func _ready() -> void:
	var hulls: Array[Color] = [Color("8c4a2a"), Color("a8552f"), Color("6b4a34")]
	var sails: Array[Color] = [Color("fff8ea"), Color("ffe3b0"), Color("f7d3c4")]
	var foam := ShaderMaterial.new()
	foam.shader = preload("res://scripts/world/wake.gdshader")
	var trail := PlaneMesh.new()
	trail.size = Vector2(3.2, 1.4)
	trail.material = foam
	for i in 4 * PER_RIVER:
		var ship := Node3D.new()
		var kit := MeshKit.new()
		Models._ship(kit, Vector3.ZERO, [1.25, 1.05, 1.15][i % 3], hulls[i % 3], sails[i % 3], false)
		ship.add_child(kit.node())
		var wake := MeshInstance3D.new()
		wake.mesh = trail
		wake.position = Vector3(-0.95, 0.06, 0)
		wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(wake)
		add_child(ship)
		_ships.append(ship)
	_process(0.0)


## Kelokan sungai, sama dengan bend di water.gdshader. x simpangan, y kemiringan.
static func bend(past: float, phase: float) -> Vector2:
	return smoothstep(0.0, 14.0, past) * Vector2(
		sin(past * 0.17 + phase) * 2.2 + sin(past * 0.07 + phase * 1.7) * 2.0,
		cos(past * 0.17 + phase) * 0.374 + cos(past * 0.07 + phase * 1.7) * 0.14)


## Titik dan arah di sungai sejauh s dari tengah pulau. Sungai 0 dan 1 mengalir
## ke x+ di sisi z- dan z+; sungai 2 dan 3 mengalir ke z+ di sisi x- dan x+.
func track(river: int, s: float) -> Transform2D:
	var side := 1.0 if river % 2 else -1.0
	var corner := _corner if river < 2 else Vector2(_corner.y, _corner.x)
	var phase := (0.0 if river < 2 else 3.4) + (2.1 if s < 0 else 0.0) + (1.3 if side < 0 else 0.0)
	var b := bend(maxf(absf(s) - corner.x, 0.0), phase)
	var at := Vector2(s, side * (corner.y + b.x))
	var heading := Vector2(1.0, side * signf(s) * b.y)
	if river >= 2:
		at = Vector2(at.y, at.x)
		heading = Vector2(heading.y, heading.x)
	return Transform2D(heading.angle(), at)


func _process(dt: float) -> void:
	_time += minf(dt, 0.05)
	var camera := get_viewport().get_camera_3d()
	var planes := camera.get_frustum() if camera else []
	for i in _ships.size():
		var river := i / PER_RIVER
		var phase := i * 2.4
		var s := wrapf(_start[river] + i % PER_RIVER * GAP + _time * SPEED, -REACH, REACH)
		var here := track(river, s)
		var pos := here.origin + here.y * sin(_time * 0.21 + phase) * 0.2
		var ship := _ships[i]
		ship.position = Vector3(pos.x, 0, pos.y)
		# Sisakan ruang bagi layar perahu dan buih di buritan.
		ship.visible = _in_view(planes, ship.global_position)
		if not ship.visible:
			continue
		ship.rotation.y = -here.get_rotation() - cos(_time * 0.21 + phase) * 0.05
		# Hanya badan perahu yang mengangguk dan oleng; buihnya tetap rata air.
		var hull := ship.get_child(0) as Node3D
		hull.position.y = 0.04 * sin(_time * 1.5 + phase)
		hull.rotation = Vector3(0.08 * sin(_time * 1.05 + phase), 0, 0.055 * sin(_time * 1.5 + phase + 0.8))


static func _in_view(planes: Array, at: Vector3) -> bool:
	for plane: Plane in planes:
		if plane.distance_to(at) > 3.2:
			return false
	return true
