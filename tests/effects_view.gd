extends SceneTree
## godot --fixed-fps 60 -s tests/effects_view.gd
## Layar asli tanpa putaran otomatis, audio, atau simpanan.

class Demo extends GameScreen:
	var settings := {"pace": "normal", "still": false}

	func _run() -> void:
		pass

	func sfx(_id: String) -> void:
		pass

	func say_opening() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _shot(id: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://build/" + id + ".png") == OK)


func _movement(royal: bool) -> void:
	var scene := preload("res://scripts/world/traffic.gd").new(royal)
	var wing := scene._birds[0].get_child(0) as Node3D
	var start := wing.rotation.x
	var lead := scene._dragon[0] if royal else scene._cars[0]
	var origin := lead.position
	var landed := false
	var flying := false
	for i in 640:
		scene._process(0.05)
		if i == 8:
			assert(absf(wing.rotation.x - start) > 0.05)
			assert(lead.position.distance_to(origin) > 0.1)
		if royal:
			for j in range(1, scene._dragon.size()):
				var a := scene._dragon[j - 1]
				var b := scene._dragon[j]
				assert(a.position.distance_to(b.position) < 0.73 * a.scale.x)
		else:
			for car in scene._cars:
				assert(is_equal_approx(Vector2(car.position.x, car.position.z).length(), scene.RAIL))
			if scene._plane.position.y < -0.6:
				landed = true
			if landed and scene._plane.position.y > 4:
				flying = true
	assert(royal or (landed and flying))
	scene.free()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build")
	root.size = Vector2i(720, 1280)
	for id in [Board.MODERN, Board.KINGDOM]:
		_movement(id == Board.KINGDOM)
		var screen := Demo.new()
		screen.main = screen
		screen.game = RintisGame.new()
		screen.game.start([{"name": "Ayu", "bot": false}, {"name": "Bima", "bot": false}], 0, "efek", Board.CLASSIC, id)
		screen.board = World.new()
		root.add_child(screen.board)
		root.add_child(screen)
		screen.game.take_events()
		await create_timer(0.3).timeout
		for transfer in [[-1, 0, "bonus"], [0, 1, "sewa"], [1, -1, "bayar"]]:
			screen.game._cash(transfer[0], transfer[1], 180)
			await screen._play_events()
			assert(screen._fx.get_child_count() > 0)
			await _shot(id + "_" + transfer[2])
			await create_timer(0.95).timeout
			assert(screen._fx.get_child_count() == 0)
			for i in 2:
				assert(screen.shown_cash[i] == screen.game.players[i].cash)
		screen.game._finish(screen.game.ranking()[0], "Aset terbanyak")
		screen._show_results()
		await create_timer(0.88).timeout
		var winner := screen.board._tokens[screen.game.winner]
		assert(winner.head.get_child_count() > 0)
		assert(screen._fx.find_children("*", "CPUParticles2D", true, false).size() > Effects.COLORS.size())
		await _shot(id + "_menang")
		await create_timer(2.0).timeout
		assert(screen._sheet != null and screen._fx.get_child_count() == 0)
		var trophies := screen._sheet.find_children("*", "MeshInstance3D", true, false)
		assert(trophies.size() == 1 and trophies[0].mesh == Models.scenery("piala_juara"))
		var angle: float = trophies[0].rotation.y
		await _shot(id + "_hasil")
		await create_timer(0.12).timeout
		assert(trophies[0].rotation.y != angle)
		screen.board.free()
		screen.free()
	print("Efek kedua peta lolos")
	quit()
