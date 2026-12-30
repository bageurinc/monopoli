extends SceneTree
## godot --headless --fixed-fps 60 -s tests/graphics_view.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := World.new()
	world.set_graphics("tidak dikenal")
	assert(world.graphics == World.DEFAULT_GRAPHICS)
	root.add_child(world)
	world.set_process(false)
	for preset in World.PRESETS:
		world.set_graphics(preset)
		var limits: Vector2 = World.PRESETS[preset]
		assert(world._sun.shadow_enabled == (preset == "Tinggi"))
		assert(world._quality == limits.y)
		for frame in 320:
			world._watch_speed(0.05)
		assert(is_equal_approx(world._quality, limits.x))
		world._watch_speed(3.0)
		for frame in 990:
			world._watch_speed(1.0 / 60)
		assert(world._quality > limits.x and world._quality <= limits.y)
	world.set_graphics("Sedang")
	for id in [Board.MODERN, Board.KINGDOM]:
		var game := RintisGame.new()
		game.start([{"name": "A", "bot": false}, {"name": "B", "bot": false}], 0, "grafis", Board.CLASSIC, id)
		world.setup(game)
		world._follow = 0
		world._cam_size = 21
		world._process(0.016)
		var forest := world._road_trees
		assert(not forest._far and forest.get_child_count() > 0)
		var near := 0
		for batch in forest.get_children():
			near += batch.multimesh.mesh.get_faces().size() * batch.multimesh.instance_count
		world.overview = true
		world._cam_size = 80
		world._process(0.016)
		assert(forest._far)
		var far := 0
		for batch in forest.get_children():
			far += batch.multimesh.mesh.get_faces().size() * batch.multimesh.instance_count
		assert(near > far and far > 0)
		print(id, " pohon tepi papan: ", near / 3, " -> ", far / 3)
		var planes := world._cam.get_frustum()
		assert(Fleet._in_view(planes, world._cam_target))
		assert(not Fleet._in_view(planes, world._cam_target + Vector3.RIGHT * 500))
		for ship in world._scenery.get_children():
			if ship is Fleet:
				ship._process(0.016)
				var count: int = ship._ships.filter(func(s): return s.visible).size()
				assert(count > 0 and count < ship._ships.size())
		await process_frame
	print("Uji grafis lolos")
	quit()
