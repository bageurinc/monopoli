extends SceneTree
## godot --headless --fixed-fps 60 -s tests/card_view.gd

class TestScreen extends GameScreen:
	func _save() -> void:
		pass  # Jangan menyentuh simpanan pemain.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main := load("res://main.tscn").instantiate() as Control
	root.add_child(main)
	main.settings.sound = false
	main.settings.pace = "cepat"
	main.show_setup()
	var setup: SetupScreen = main.screen
	var high := setup.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Tinggi")
	assert(high.size() == 1)
	high[0].pressed.emit()
	assert(setup.frequency == 3)
	_button(setup, "Misi rahasia").pressed.emit()
	assert(not setup.missions)
	_button(setup, "Misi rahasia").pressed.emit()
	setup.start_pressed.disconnect(main.start_new)
	var choices := []
	setup.start_pressed.connect(func(_a, _b, _c, _d, frequency, missions): choices.append([frequency, missions]))
	setup._start()
	assert(choices == [[3, true]])
	for map_id in [Board.MODERN, Board.KINGDOM]:
		var g := RintisGame.new()
		g.start([{"name": "A", "bot": false}, {"name": "B", "bot": false}], 12, "kartu", Board.QUICK, map_id, 3)
		g.players[0].hand = ["free", "travel", "insurance"]
		g.tiles[1].owner = 0
		g.tiles[1].level = 1
		var screen := TestScreen.new()
		screen.main = main
		screen.game = g
		screen.board = main.world
		main._switch(screen)
		await create_timer(2.0).timeout
		assert(screen._awaiting and screen._hand_btn.text == "Kartu\n3/3")
		screen._mission_btn.pressed.emit()
		assert(screen._sheet.body.get_child_count() == 2)
		_button(screen._sheet, "Lihat misi saya").pressed.emit()
		assert(screen._sheet.body.get_child(1) is ProgressBar)
		_button(screen._sheet, "Tutup misi").pressed.emit()
		await process_frame
		_button(screen, "Bank").pressed.emit()
		_button(screen._sheet, "Pinjam ").pressed.emit()
		await create_timer(2.0).timeout
		assert(g.players[0].loan == 220 and screen._awaiting)
		_button(screen, "Bank").pressed.emit()
		_button(screen._sheet, "Lunasi ").pressed.emit()
		await create_timer(2.0).timeout
		assert(g.players[0].loan == 0 and screen._awaiting)
		screen._hand_btn.pressed.emit()
		var body := screen._sheet.body
		assert(body.get_child(1).text == "Renovasi Gratis" and body.get_child(5).disabled)
		body.get_child(1).pressed.emit()
		screen._sheet.body.get_child(0).pressed.emit()
		await create_timer(5.0).timeout
		assert(g.tiles[1].level == 2 and screen._awaiting)
		screen._hand_btn.pressed.emit()
		screen._sheet.body.get_child(1).pressed.emit()
		assert(screen._sheet.body.get_child_count() == 25)
		screen.close_sheet()
		await process_frame
		await screen._show_card({"deck": "inovasi", "p": 0, "text": "Kartu uji"})
		g.round_no = 3
		for id in [1, 2, 7, 8, 12, 14]:
			g.decks.tantangan = {"order": [id], "next": 0}
			g._new_round()
			assert(g.challenge == id)
			await screen._play_events()
			g.round_no += 1
		assert(g.players[0].hand == ["travel"] and g.tiles[1].level == 0)
		assert(main.world._shake == 0.0)
		assert(main.world._buildings[1].scale.y == 1.0)
		screen.open_tile(1)
		_button(screen._sheet, "Lelang mulai").pressed.emit()
		await create_timer(2.0).timeout
		assert(g.phase == RintisGame.Phase.AUCTION and g.actor() == 1)
		_button(screen.action_box, "Mundur").pressed.emit()
		await create_timer(2.0).timeout
		assert(g.phase == RintisGame.Phase.ROLL and g.actor() == 0)
		g.tiles[3].owner = 0
		g.players[0].cash = 0
		g.players[0].aid = true
		g.payments = [{"from": 0, "to": 1, "amount": g.board.pawn_value(1), "why": "Uji"}] as Array[Dictionary]
		g.phase = RintisGame.Phase.DEBT
		screen._show_actions(0)
		_button(screen.action_box, "Jual otomatis").pressed.emit()
		_button(screen._sheet, "Jaga bangunan").pressed.emit()
		await create_timer(3.0).timeout
		assert(g.payments.is_empty() and g.phase != RintisGame.Phase.DEBT and screen._auto.is_empty())
		assert(g.tiles[1].pawned or g.tiles[3].pawned)
		main.show_menu()
		await process_frame
	print("Uji misi, jual otomatis, bank, lelang, inventori, dan animasi kedua peta lolos")
	quit()


func _button(parent: Node, caption: String) -> Button:
	for b in parent.find_children("*", "Button", true, false):
		if b.text.begins_with(caption) and not b.disabled:
			return b
	assert(false, "Tombol tidak tersedia: " + caption)
	return null
