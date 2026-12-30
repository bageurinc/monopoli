extends SceneTree
## Memotret satu model Sculta dari empat sisi dengan shader game ke build/.
## godot --path . --rendering-method gl_compatibility --fixed-fps 60 -s tests/model_view.gd -- cup_bambu


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "res://assets/models/%s.glb" % (args[0] if args else "")
	if not ResourceLoader.exists(path):
		printerr("Model tidak ada atau belum diimpor: " + path)
		quit(1)
		return
	root.size = Vector2i(1200, 1200)
	root.content_scale_size = root.size
	var mesh := Models._sculpted(path)
	var box := mesh.get_aabb()
	var grid := GridContainer.new()
	grid.columns = 2
	root.add_child(grid)
	# Depan, kanan, belakang, kiri. Bingkai pratinjau memuat benda setinggi sekitar 1,8.
	for k in 4:
		var side := Node3D.new()
		var item := MeshInstance3D.new()
		item.mesh = mesh
		item.scale = Vector3.ONE * 1.8 / box.get_longest_axis_size()
		item.position.y = -box.position.y * item.scale.y
		item.rotation.y = PI / 4 - k * PI / 2
		side.add_child(item)
		grid.add_child(Ui._diorama(side, Ui.BLUE, Vector2(590, 590)))
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build")
	var out := "res://build/%s_%s.png" % [args[0], RenderingServer.get_current_rendering_method()]
	var err := root.get_texture().get_image().save_png(out)
	print("%s ukuran %s, %d warna" % [ProjectSettings.globalize_path(out), box.size, mesh.get_surface_count()])
	quit(err)
