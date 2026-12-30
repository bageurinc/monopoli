extends SceneTree
## godot --headless --fixed-fps 60 -s tests/progress_view.gd

class TestAccount extends Account:
	var talent := 0

	func fetch(_path: String, body: Variant = null) -> Dictionary:
		await get_tree().process_frame
		if body != null:
			talent = body.talent
			return {"status": 200}
		return {"status": 200, "name": "Ani", "total": null, "month": null, "history": [],
			"talent": talent, "progress": {"level": 2, "xp": 135, "next": 200, "title": "Perintis",
			"modes": {"cepat": {"games": 25, "wins": 9}}, "talentWins": [2, 0, 7], "mastery": [5, 0, 20], "missions": [{"name": "Main", "count": 1, "target": 1, "reward": 15}]}}


func _initialize() -> void:
	_run.call_deferred()


func _press(parent: Node, text: String, index := 0) -> void:
	for b in parent.find_children("*", "Button", true, false):
		if b.text == text:
			if index == 0:
				b.pressed.emit()
				return
			index -= 1
	assert(false, "Tidak ada tombol " + text)


func _run() -> void:
	var setup := SetupScreen.new()
	root.add_child(setup)
	_press(setup, "Proteksi I")
	_press(setup, "II · 2 × 6", 2)
	assert(setup.talents == [5, 0, 0, 0])
	var chosen := []
	setup.start_pressed.connect(func(players, _limit, _mode, _map, _freq, _missions): chosen.append(players[0].talent))
	setup._start()
	assert(chosen == [5])
	setup.queue_free()
	var account := TestAccount.new()
	root.add_child(account)
	var profile := ProfileSheet.new(account)
	root.add_child(profile)
	await create_timer(0.3).timeout
	assert(profile.find_children("*", "ProgressBar", true, false)[0].value == 35)
	_press(profile, "Bawaan online · Proteksi I")
	_press(profile, "I · 1 × 10", 1)
	await create_timer(0.3).timeout
	assert(account.talent == 2)
	_press(profile, "Bawaan online · Tabungan I")
	print("Uji profil, misi harian dan pilihan talent lolos")
	quit()
