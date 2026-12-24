extends Control
## Berpindah antar layar, menyimpan pengaturan, dan memutar suara.

const SETTINGS_PATH := "user://settings.json"
const SOUNDS: Array[String] = ["step", "cash", "build", "card", "bad", "win", "turn", "dice"]

var settings := {"sound": true, "fast": false, "still": false}
var screen: Control
var world: World
var account: Account
var _players := {}
var _last_setup: Array = []
var _last_limit := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH)) if FileAccess.file_exists(SETTINGS_PATH) else null
	# Pemain yang mengurangi gerakan di perangkatnya langsung mendapat kamera diam.
	if OS.has_feature("web"):
		settings.still = bool(JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches", true))
	if raw is Dictionary:
		settings.merge(raw, true)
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
		a.volume_db = -8
		add_child(a)
		_players[s] = a
	show_menu()


## Layar lebar memakai kanvas lebih pendek supaya tulisan tetap besar.
func _fit_window() -> void:
	var win := get_window()
	var base := Vector2i(1080, 1400) if win.size.x > win.size.y else Vector2i(1080, 1920)
	if win.content_scale_size != base:
		win.content_scale_size = base
		if screen is MenuScreen:
			show_menu.call_deferred()


func sfx(sound: String) -> void:
	if settings.sound:
		_players[sound].play()


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func _switch(s: Control) -> void:
	if screen:
		screen.queue_free()
	screen = s
	add_child(s)


func show_menu() -> void:
	world.show_menu()
	var m := MenuScreen.new()
	m.account = account
	m.has_save = GameScreen.load_save(account.save_path()) != null
	m.play_pressed.connect(show_setup)
	m.resume_pressed.connect(func() -> void: play(GameScreen.load_save(account.save_path())))
	_switch(m)


func show_setup() -> void:
	var s := SetupScreen.new()
	if account.signed_in():
		s.names[0] = account.display_name
	s.back_pressed.connect(show_menu)
	s.start_pressed.connect(start_new)
	_switch(s)


func start_new(setup: Array, limit: int) -> void:
	_last_setup = setup
	_last_limit = limit
	var g := RintisGame.new()
	g.start(setup, limit)
	play(g)


func play(g: RintisGame) -> void:
	if _last_setup.is_empty():
		_last_limit = g.round_limit
		for p in g.players:
			_last_setup.append({"name": p.name, "bot": p.bot, "token": p.token})
	var s := GameScreen.new()
	s.game = g
	s.main = self
	s.board = world
	s.exit_pressed.connect(show_menu)
	s.replay_pressed.connect(func() -> void: start_new(_last_setup, _last_limit))
	_switch(s)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen is GameScreen:
			if not screen.close_sheet():
				screen.open_menu()
		elif screen is SetupScreen:
			show_menu()
		else:
			get_tree().quit()
