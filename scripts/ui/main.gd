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
var damdas_world: DamdasWorld
var account: Account
var room: OnlineRoom
var _players := {}
var _opening: AudioStreamPlayer
var _last_setup: Array = []
var _last_limit := 0
var _last_mode := Board.QUICK
var _last_game_tab := "rintis"
var _last_damdas_setup: Array = []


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
	var invited := OnlineRoom.invited_code()
	if invited == "":
		show_menu()
	elif OnlineRoom.saved_session().get("code", "") == invited:
		rejoin()
	else:
		show_online(invited)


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
	_opening.stop()
	if screen:
		screen.queue_free()
	screen = s
	add_child(s)


func show_menu() -> void:
	if damdas_world:
		damdas_world.queue_free()
		damdas_world = null
	world.set_active(true)
	world.show_menu()
	if room:
		room.stop()
		room = null
	var m := MenuScreen.new()
	m.account = account
	m.selected_game = _last_game_tab
	m.has_save = GameScreen.load_save(account.save_path()) != null
	m.has_damdas_save = DamdasScreen.has_save()
	m.room_code = str(OnlineRoom.saved_session().get("code", ""))
	m.game_tab_changed.connect(func(tab: String) -> void: _last_game_tab = tab)
	m.play_pressed.connect(show_setup)
	m.online_pressed.connect(show_online)
	m.rejoin_pressed.connect(rejoin)
	m.resume_pressed.connect(func() -> void: play(GameScreen.load_save(account.save_path())))
	m.damdas_play_pressed.connect(show_damdas_setup)
	m.damdas_resume_pressed.connect(func() -> void:
		var saved := DamdasScreen.load_save()
		if saved:
			play_damdas(saved))
	_switch(m)


func _ensure_damdas_world() -> void:
	world.set_active(false)
	if damdas_world == null:
		damdas_world = DamdasWorld.new()
		add_child(damdas_world)
	damdas_world.activate_camera()


func show_damdas_setup() -> void:
	_last_game_tab = "damdas"
	_ensure_damdas_world()
	var s := DamdasSetupScreen.new()
	if account.signed_in():
		s.names[0] = account.display_name
	s.back_pressed.connect(show_menu)
	s.start_pressed.connect(start_damdas)
	_switch(s)


func start_damdas(setup: Array) -> void:
	_last_damdas_setup = setup.duplicate(true)
	var g := DamdasGame.new()
	g.start(setup)
	play_damdas(g)


func play_damdas(g: DamdasGame) -> void:
	_last_game_tab = "damdas"
	if _last_damdas_setup.is_empty():
		_last_damdas_setup = g.players.duplicate(true)
	_ensure_damdas_world()
	var s := DamdasScreen.new()
	s.game = g
	s.main = self
	s.board = damdas_world
	s.exit_pressed.connect(show_menu)
	s.replay_pressed.connect(func() -> void: start_damdas(_last_damdas_setup))
	_switch(s)


func show_setup() -> void:
	var s := SetupScreen.new()
	if account.signed_in():
		s.names[0] = account.display_name
	s.back_pressed.connect(show_menu)
	s.start_pressed.connect(start_new)
	_switch(s)


func show_online(code := "") -> void:
	world.show_menu()
	var s := OnlineScreen.new()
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
	s.board = world
	s.exit_pressed.connect(func() -> void:
		room.leave()
		room = null
		show_menu())
	s.replay_pressed.connect(func() -> void:
		room.send({"t": "again"})
		show_online())
	_switch(s)


func start_new(setup: Array, limit: int, mode: String) -> void:
	_last_setup = setup
	_last_limit = limit
	_last_mode = mode
	var g := RintisGame.new()
	g.start(setup, limit, "", mode)
	play(g)


func play(g: RintisGame) -> void:
	if _last_setup.is_empty():
		_last_limit = g.round_limit
		_last_mode = g.mode
		for p in g.players:
			_last_setup.append({"name": p.name, "bot": p.bot, "token": p.token, "char": p.char})
	var s := GameScreen.new()
	s.game = g
	s.main = self
	s.board = world
	s.exit_pressed.connect(show_menu)
	s.replay_pressed.connect(func() -> void: start_new(_last_setup, _last_limit, _last_mode))
	_switch(s)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen is GameScreen:
			if not screen.close_sheet():
				screen.open_menu()
		elif screen is DamdasScreen:
			if not screen.close_sheet():
				screen.open_menu()
		elif screen is OnlineScreen:
			screen.go_back()
		elif screen is SetupScreen or screen is DamdasSetupScreen:
			show_menu()
		else:
			get_tree().quit()
