extends Control
## Berpindah antar layar, menyimpan pengaturan, dan memutar suara.

const SETTINGS_PATH := "user://settings.json"
const VOLUME := -8.0  ## desibel
const SOUNDS: Array[String] = ["step", "cash", "build", "card", "bad", "win", "turn", "dice"]
## Suara pembuka permainan: "Kemenangan tidak bisa dibeli. Ayo main!"
const OPENING := "res://assets/vo/mulai.mp3"

var settings := {"sound": true, "pace": "santai", "still": false}
var screen: Control
var world: World
var account: Account
var room: OnlineRoom
var _players := {}
var _opening: AudioStreamPlayer
var _preview: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH)) if FileAccess.file_exists(SETTINGS_PATH) else null
	# Pemain yang mengurangi gerakan di perangkatnya langsung mendapat kamera diam.
	if OS.has_feature("web"):
		settings.still = bool(JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches", true))
	if raw is Dictionary:
		settings.merge(raw, true)
		if not GameScreen.PACES.has(settings.pace):
			settings.pace = "santai"
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	await _boot_step(2)
	account = Account.new()
	account.changed.connect(show_menu)
	add_child(account)
	get_viewport().msaa_3d = Viewport.MSAA_2X if OS.has_feature("mobile") or OS.has_feature("web") else Viewport.MSAA_4X
	world = World.new()
	world.still = settings.still
	add_child(world)
	for s in SOUNDS:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://assets/sfx/%s.wav" % s)
		a.volume_db = VOLUME
		add_child(a)
		_players[s] = a
	_opening = AudioStreamPlayer.new()
	_opening.stream = load(OPENING)
	add_child(_opening)
	await _boot_step(3)
	var invited := OnlineRoom.invited_code()
	if invited == "":
		show_menu()
	elif OnlineRoom.saved_session().get("code", "") == invited:
		rejoin()
	else:
		show_online(invited)
	if OS.has_feature("web"):
		# Gambar pertama paling lama, jadi layar pemuatan ditutup setelahnya.
		await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("petakLoading.done()", true)


## Melaporkan langkah ke layar pemuatan di web/shell.html, lalu memberi browser
## waktu menggambarnya sebelum pekerjaan berat berikutnya.
func _boot_step(step: int) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("petakLoading.step(%d)" % step, true)
		for i in 2:
			await get_tree().process_frame


## Layar lebar memakai kanvas lebih pendek supaya tulisan tetap besar.
func _fit_window() -> void:
	var win := get_window()
	var base := Vector2i(1080, 1400) if win.size.x > win.size.y else Vector2i(1080, 1920)
	if win.content_scale_size != base:
		win.content_scale_size = base
		if screen is MenuScreen:
			show_menu.call_deferred()


func sfx(sound: String, louder := 0.0) -> void:
	if settings.sound:
		_players[sound].volume_db = VOLUME + louder
		_players[sound].play()


## Diputar GameScreen sekali di awal permainan baru.
func say_opening() -> void:
	if settings.sound:
		_opening.play()


func save_settings() -> void:
	if not settings.sound:
		_opening.stop()
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func _switch(s: Control) -> void:
	if is_instance_valid(_preview):
		_preview.queue_free()
		_preview = null
	_opening.stop()
	if screen:
		screen.queue_free()
	screen = s
	add_child(s)


func show_menu() -> void:
	world.show_menu()
	if room:
		room.stop()
		room = null
	var m := MenuScreen.new()
	m.account = account
	m.has_save = GameScreen.load_save(account.save_path()) != null
	m.room_code = str(OnlineRoom.saved_session().get("code", ""))
	m.play_pressed.connect(show_setup)
	m.online_pressed.connect(show_online)
	m.rejoin_pressed.connect(rejoin)
	m.resume_pressed.connect(func() -> void: play(GameScreen.load_save(account.save_path())))
	_switch(m)


func _preview_map(mode: String, map_id: String, pick: Callable) -> void:
	if is_instance_valid(_preview):
		_preview.queue_free()
	var view := preload("res://scripts/ui/map_preview.gd").new()
	_preview = view
	view.world = world
	view.mode = mode
	view.selected = map_id
	view.pick = pick
	screen.hide()
	view.closed.connect(func() -> void:
		_preview = null
		screen.show()
		world.show_menu(Board.of(mode, screen.map_id)))
	add_child(view)


func show_setup(previous: RintisGame = null) -> void:
	var s := SetupScreen.new()
	s.preview_requested.connect(_preview_map)
	if previous:
		s.game_mode = previous.mode
		s.map_id = previous.map_id
		s.limit = previous.round_limit
		s.frequency = previous.frequency
		s.missions = previous.missions
		s.mode.fill("off")
		for player in previous.players:
			var slot: int = player.token
			s.mode[slot] = "bot" if player.bot else "human"
			s.names[slot] = player.name
			s.chars[slot] = player.char
			s.talents[slot] = player.get("talent", 0)
		world.show_menu(previous.board)
	elif account.signed_in():
		s.names[0] = account.display_name
	else:
		s.talents[0] = account.guest_talent
	s.back_pressed.connect(show_menu)
	s.start_pressed.connect(start_new)
	_switch(s)


func show_online(code := "") -> void:
	world.show_menu()
	var s := OnlineScreen.new()
	s.preview_requested.connect(_preview_map)
	s.lobby_map_changed.connect(func() -> void:
		if screen != s:
			return
		if not s.room:
			if is_instance_valid(_preview):
				_preview.close()
			world.show_menu()
		elif is_instance_valid(_preview):
			s.request_preview()
		else:
			world.show_menu(Board.of(s.room.room.mode, s.map_id)))
	s.room = room
	s.typed = code
	if code != "":
		s._page = OnlineScreen.Page.CODE
	s.player_name = account.display_name if account.signed_in() else str(settings.get("name", ""))
	s.open_room = func(c: String, player_name: String) -> void:
		settings.name = player_name
		save_settings()
		_open_room(c, player_name)
	s.back_pressed.connect(func() -> void:
		room = null
		show_menu())
	s.game_started.connect(_play_online)
	_switch(s)


func rejoin() -> void:
	var saved := OnlineRoom.saved_session()
	show_online()
	_open_room(saved.code, "", saved.key)


func _open_room(code: String, player_name: String, key := "") -> void:
	room = OnlineRoom.new()
	add_child(room)
	(screen as OnlineScreen).watch(room)
	room.joined.connect(_introduce.bind(room))
	room.open(code, player_name, key)


## Memberi tahu server akun pemain, supaya hasilnya masuk riwayat dan peringkat.
func _introduce(to: OnlineRoom) -> void:
	var token: String = await account.token()
	if token != "" and is_instance_valid(to):
		to.send({"t": "auth", "token": token})


func _play_online() -> void:
	var s := GameScreen.new()
	s.online = room
	s.main = self
	# Skin belum dikirim antar pemain, jadi semua melihat dadu yang sama.
	world.skin = "kayu"
	s.board = world
	s.exit_pressed.connect(func() -> void:
		room.leave()
		room = null
		show_menu())
	s.replay_pressed.connect(func() -> void:
		room.send({"t": "again"})
		show_online())
	_switch(s)


func start_new(setup: Array, limit: int, mode: String, map_id := Board.MODERN, frequency := 2, missions := true) -> void:
	var g := RintisGame.new()
	g.start(setup, limit, "", mode, map_id, frequency, missions)
	play(g)


func play(g: RintisGame) -> void:
	var s := GameScreen.new()
	s.game = g
	s.main = self
	world.skin = account.skin
	s.board = world
	s.exit_pressed.connect(show_menu)
	s.replay_pressed.connect(show_setup.bind(g))
	_switch(s)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(_preview):
			_preview.close()
		elif screen is GameScreen:
			if not screen.close_sheet():
				screen.open_menu()
		elif screen is OnlineScreen:
			screen.go_back()
		elif screen is SetupScreen:
			show_menu()
		else:
			get_tree().quit()
