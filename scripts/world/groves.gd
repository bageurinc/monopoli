extends Node3D
## Pisahkan per kuadran agar Godot bisa memangkas kelompok di luar kamera.
enum Kind { PALM, PINE, TREE }
const TINTS := [Color("85c979"), Color("7ab9a2"), Color("d1f095")]
static var _meshes := {}
var _groups := {}
var _batches := {}
var _far := false


func plant(frame: Transform3D, pos: Vector3, size: float, j: int) -> void:
	var kind := mini(j % 5, Kind.TREE)
	if kind == Kind.PALM:
		size *= 1.34
	var at := frame * pos
	var key := Vector3i(int(at.x > 0), int(at.z > 0), kind)
	if not _groups.has(key):
		_groups[key] = []
	var tint: Color = TINTS[j % 3] if kind == Kind.TREE else Color.WHITE
	_groups[key].append([Transform3D(frame.basis.scaled(Vector3.ONE * size), at), tint])


func _ready() -> void:
	for key: Vector3i in _groups:
		var trees: Array = _groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _mesh(key.z, _far)
		mm.instance_count = trees.size()
		for i in trees.size():
			mm.set_instance_transform(i, trees[i][0])
			mm.set_instance_color(i, trees[i][1])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.extra_cull_margin = 0.2
		add_child(batch)
		_batches[mm] = key.z
	_groups.clear()


func detail(far: bool) -> void:
	if far == _far:
		return
	_far = far
	for mm: MultiMesh in _batches:
		mm.mesh = _mesh(_batches[mm], far)


static func _mesh(kind: int, far: bool) -> ArrayMesh:
	var key := Vector2i(kind, int(far))
	if _meshes.has(key):
		return _meshes[key]
	var k := MeshKit.new()
	k.coarse = true
	if far:
		k.cyl(Vector3.ZERO, 0.08, 1.15 if kind == Kind.PALM else 0.54, Color("8a5a34"), 4)
		k.tag = MeshKit.LEAFY
		match kind:
			Kind.PALM: k.lathe(Vector3.ZERO, [Vector2(0, 1.1), Vector2(0.53, 1.04), Vector2(0, 1.27)], 6, Color("50944b"))
			Kind.PINE: k.cone(Vector3.UP * 0.3, 0.49, 1.4, Color("327342"), 6)
			Kind.TREE: k.lathe(Vector3.ZERO, [Vector2(0, 0.4), Vector2(0.44, 0.68), Vector2(0.31, 1.02), Vector2(0, 1.16)], 6, Color("98bf78"))
	else:
		match kind:
			Kind.PALM: k.palm(Vector3.ZERO)
			Kind.PINE: k.pine(Vector3.ZERO, 1, Color("327342"))
			Kind.TREE: k.tree(Vector3.ZERO, 1, Color("98bf78"))
	_meshes[key] = k.mesh()
	return _meshes[key]
