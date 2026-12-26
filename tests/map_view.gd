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
			for job in Characters.LIST.size():
				game.players[0].pos = 31
				game.players[0].char = job
				var token := (job + 1) % Ui.PLAYER_COLORS.size()
				game.players[0].token = token
				game.players[1].token = (token + 1) % Ui.PLAYER_COLORS.size()
				world.setup(game)
				var avatar := world._tokens[0]
				if avatar.cloth != Ui.PLAYER_COLORS[token]:
					errors += 1
				if avatar.role != Characters.appearance(job, id == Board.KINGDOM).name:
					errors += 1
				var initial := avatar.head.rotation
				var base := avatar.position
				for tick in 12:
					await process_frame
				if avatar.head.rotation == initial or avatar.moving or avatar.position != base:
					errors += 1
				world.set_process(false)
				var frozen := avatar.head.rotation
				for tick in 5:
					await process_frame
				world.set_process(true)
				if avatar.head.rotation != frozen:
					errors += 1
				var poses := []
				world.stepped.connect(func(): poses.append(avatar.moving), CONNECT_ONE_SHOT)
				await world.walk(0, 31, 2, 0.1)
				if poses != [true] or avatar.moving or world.token_tile[0] != 1 or world.previewing:
					errors += 1
				await world.jump(0, Board.SERVER_POS, 0.1)
				if avatar.moving or avatar.legs[0].rotation.x != 0.0 or world.token_tile[0] != Board.SERVER_POS:
					errors += 1
			game.players[0].pos = 31
			world.setup(game)
			await world.walk(0, 31, 1, 0.1)
			if world.token_tile[0] != 0 or world.previewing:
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
