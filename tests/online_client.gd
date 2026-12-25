extends SceneTree
## Memainkan layar online sungguhan tanpa gambar, dengan bot yang menekan tombolnya.
## Dijalankan beberapa kali sekaligus oleh tests/online_client.sh:
## godot --headless --path . -s tests/online_client.gd -- <server> <berkas kode> <buat|gabung>

var main: Node
var code_file: String
var host: bool
var acts := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	ProjectSettings.set_setting("application/config/online_server", args[0])
	code_file = args[1]
	host = args[2] == "buat"
	Engine.time_scale = 12.0
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_drive.call_deferred()


func _drive() -> void:
	await create_timer(1.0).timeout
	main.settings.pace = "cepat"
	main.settings.sound = false
	main.show_online()
	main.screen.player_name = "Ani" if host else "Budi"
	if host:
		main.screen._start_room("")
		while not main.room.connected:
			await process_frame
		FileAccess.open(code_file, FileAccess.WRITE).store_string(main.room.code)
		while main.room.room.get("seats", [null, null])[1] == null:
			await process_frame
		main.screen.request_preview()
		main._preview._select(Board.KINGDOM)
		main._preview._confirm()
		while main.room.room.get("map_id") != Board.KINGDOM:
			await process_frame
		main.room.send({"t": "bot", "slot": 2})
		main.room.send({"t": "limit", "limit": 12})
		main.room.send({"t": "start"})
	else:
		while not FileAccess.file_exists(code_file) or FileAccess.get_file_as_string(code_file).length() < 6:
			await create_timer(1.0).timeout
		main.screen._start_room(FileAccess.get_file_as_string(code_file))
	while not main.screen is GameScreen:
		await process_frame
	var s: GameScreen = main.screen
	# Chat lewat tombol dan kolom ketiknya sendiri.
	var mine := "Halo dari %s" % ("Ani" if host else "Budi")
	s._chat.toggle()
	s._chat._input.text = mine
	s._chat._send_typed()
	s._chat.close()
	while s.game.phase != RintisGame.Phase.OVER or s._sheet == null:
		await process_frame
		if not s.game.board.royal or not s.board.map.royal:
			return _fail("peta kerajaan berubah")
		if s._awaiting:
			for i in s.game.players.size():
				if s.shown_cash[i] != s.game.players[i].cash:
					return _fail("uang di layar berbeda untuk pemain %d" % i)
				if s.board.token_tile[i] != s.game.players[i].pos and not s.game.players[i].out:
					return _fail("bidak %d di petak %d, harusnya %d" % [i, s.board.token_tile[i], s.game.players[i].pos])
			s.act(Bot.choose(s.game))
			acts += 1
			if acts == 12 and not host:
				# Sambungan putus di tengah permainan harus pulih sendiri.
				main.room._ws.close()
	if s.game.rng.seed_hex.sha256_text() != s.game.rng.commitment() or s.game.rng.seed_hex == "":
		return _fail("kunci dadu tidak dibuka")
	# Pesan sebelum sambungan putus masih ada, dan yang belum dibaca terhitung.
	var texts: Array = main.room.chat.map(func(m: Dictionary) -> String: return m.text)
	if not (texts.has("Halo dari Ani") and texts.has("Halo dari Budi")):
		return _fail("isi chat: %s" % [texts])
	s._chat.open()
	if main.room.chat_unread() != 0 or s._chat._messages.get_child_count() != 2 or s._chat._input.text != "":
		return _fail("panel chat tidak sesuai isinya")
	var rolls := s.game.rolls.size()
	var winner: String = s.game.players[s.game.winner].name
	# Main lagi: kembali ke ruang tunggu yang sama, lalu mulai permainan baru.
	s.replay_pressed.emit()
	while main.room.room.state != "lobby" and not main.screen is GameScreen:
		await process_frame
	if host:
		await create_timer(24.0).timeout
		if main.room.room.seats.filter(func(x: Variant) -> bool: return x != null).size() != 3:
			return _fail("isi ruang tunggu berubah")
		main.room.send({"t": "map", "map_id": Board.MODERN})
		main.room.send({"t": "start"})
	while not main.screen is GameScreen or main.screen == s or main.screen.game.rolls.size() > 0:
		await process_frame
	if main.screen.game.board.royal or main.screen.board.map.royal:
		return _fail("permainan baru tidak memakai peta modern")
	print("%s selesai dan main lagi: %d pilihan, %d lemparan, pemenang %s" % ["Ani" if host else "Budi", acts, rolls, winner])
	main.room.stop()
	main.queue_free()
	await process_frame
	await process_frame
	quit()


func _fail(text: String) -> void:
	printerr("GAGAL: " + text)
	quit(1)
