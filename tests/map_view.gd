extends SceneTree
## godot --headless --fixed-fps 60 -s tests/map_view.gd
## Dunia terpisah agar uji tampilan tidak menyentuh simpanan pemain.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := World.new()
	root.add_child(world)
	var errors := 0
	for mode in Board.MODES:
		for id in [Board.KINGDOM, Board.MODERN]:
			world.preview(Board.of(mode, id))
			await process_frame  # Kamera memperbarui proyeksi di World._process.
			for turn in 4:
				world.drag_preview(Vector2(333, 12))
				await process_frame
				for i in Board.SIZE:
					if world.pick(world.tile_screen(i)) != i:
						printerr("%s %s sudut %d gagal memilih petak %d" % [id, mode, turn, i])
						errors += 1
			var game := RintisGame.new()
			game.start([{"name": "A", "bot": false}, {"name": "B", "bot": false}], 0, "peta", mode, id)
			game.players[0].pos = 31
			world.setup(game)
			await world.walk(0, 31, 1, 0.1)
			if world.token_tile[0] != 0 or world.previewing:
				errors += 1
			await world.jump(0, Board.SERVER_POS, 0.1)
			if world.token_tile[0] != Board.SERVER_POS:
				errors += 1
			errors += await _check_dest(world, game)
			world.show_menu()
	print("Uji petak dan perpindahan pion selesai, %d gagal" % errors)
	quit(1 if errors else 0)


## Petak tujuan ditandai sejak langkah pertama, terlihat di layar bersama
## bidaknya, dan tandanya hilang setelah bidak sampai.
func _check_dest(world: World, game: RintisGame) -> int:
	var errors := 0
	var screen := root.get_visible_rect()
	for from in Board.SIZE:
		for steps: int in [12, -3]:
			game.players[0].pos = from
			world.setup(game)
			var dest := posmod(from + steps, Board.SIZE)
			world.walk(0, from, steps, 0.27)
			for f in (60 if steps > 0 else 30):
				await process_frame
			if not world._pin.visible or not world._spot.visible or world._dest != dest:
				printerr("Tujuan %d dari %d tidak ditandai" % [dest, from])
				errors += 1
			if not screen.has_point(world.tile_screen(dest)) or not screen.has_point(world.token_screen(0)):
				printerr("Tujuan %d atau bidak dari %d di luar layar" % [dest, from])
				errors += 1
			while world._dest >= 0:
				await process_frame
			if world.token_tile[0] != dest:
				errors += 1
	return errors
