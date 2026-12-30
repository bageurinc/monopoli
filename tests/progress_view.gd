extends SceneTree
## godot --headless --fixed-fps 60 -s tests/progress_view.gd

class TestAccount extends Account:
	var talent := 0
	var offline := false
	var level := 2

	func _store() -> void:
		pass  # Jangan menyentuh simpanan pemain.

	func fetch(_path: String, body: Variant = null) -> Dictionary:
		await get_tree().process_frame
		if offline:
			return {"status": 0}
		if body != null:
			talent = body.talent
			return {"status": 200}
		return {"status": 200, "name": "Ani", "total": null, "month": null, "history": [],
			"talent": talent, "progress": {"level": level, "xp": 135, "next": 200, "title": "Perintis",
			"modes": {"cepat": {"games": 25, "wins": 9}}, "talentWins": [2, 0, 7], "mastery": [5, 0, 20], "missions": [{"name": "Main", "count": 1, "target": 1, "reward": 15}]}}


## Pengganti plugin Android tools/firebase/java/PetakAuth.java.
class FakeAuth extends Object:
	signal login_success(uid: String, title: String)
	signal token_ready(token: String)

	func login() -> void:
		login_success.emit("google", "Linna")

	func requestToken() -> void:
		token_ready.emit.call_deferred("token")


## Pengganti plugin Android tools/firebase/java/PetakUpdate.java.
class FakeUpdate extends Object:
	signal update_ready
	var downloaded := false
	var checks := 0
	var installs := 0

	func isReady() -> bool:
		return downloaded

	func check() -> void:
		checks += 1

	func install() -> void:
		installs += 1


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


## Tulisan dan keadaan terkunci tiap tombol skin.
func _skin_buttons(view: ProfileSheet) -> Array:
	return view.body.find_children("*", "Button", true, false).map(func(b: Button) -> Array: return [b.text, b.disabled])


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
	account.id = "test"
	account.display_name = "Ani"
	var home := MenuScreen.new()
	home.account = account
	root.add_child(home)
	await create_timer(0.3).timeout
	assert(home._bar.value == 35 and home._xp.text == "35 / 100 XP")
	assert(home._initial.text == "A")
	assert(ProfileSheet.level_percent({"xp": 4932, "next": null}) == 100)
	account.offline = true
	await home._load_xp()
	assert(home._xp.text == "Coba lagi")
	account.offline = false
	var hit := home.find_child("Progress", true, false) as Button
	hit.pressed.emit()
	await create_timer(0.1).timeout
	assert(home._bar.value == 35 and not home._xp_failed)
	hit.pressed.emit()
	await create_timer(0.1).timeout
	var profile := home.get_child(-1) as ProfileSheet
	assert(profile._page == "profile")
	profile.close()
	await process_frame
	home._avatar.pressed.emit()
	var menu := home.get_child(-1) as Sheet
	for page in ProfileSheet.PAGES:
		_press(menu, ProfileSheet.PAGES[page][0])
		await create_timer(0.3).timeout
		var view := home.get_child(-1) as ProfileSheet
		assert(view._page == page and not menu.visible)
		match page:
			"profile":
				assert(view.find_children("*", "ProgressBar", true, false)[0].value == 35)
				assert(view.find_children("*", "LineEdit", true, false).size() == 1)
			"missions":
				assert(view.body.get_child(1).get_child(0).text.contains("Selesai"))
			"history":
				assert(view.body.get_child(0).text.begins_with("Belum ada"))
			"talent":
				_press(view, "I · 1 × 10", 1)
				await create_timer(0.3).timeout
				assert(account.talent == 2)
				assert(view.body.get_child(0).text.ends_with("Tabungan I"))
			"skin":
				assert(_skin_buttons(view) == [["Dipakai", true], ["Level 5", true], ["Level 10", true]])
				account.level = 5
				view._load()
				await create_timer(0.1).timeout
				_press(view, "Pakai")
				await process_frame
				assert(account.skin == "bambu")
				assert(_skin_buttons(view) == [["Pakai", false], ["Dipakai", true], ["Level 10", true]])
		view.close()
		await process_frame
		assert(menu.visible)
	menu.close()
	home.queue_free()
	await process_frame
	account.id = ""
	var guest := ProfileSheet.new(account, "talent")
	root.add_child(guest)
	_press(guest, "II · 2 × 6", 2)
	assert(account.guest_talent == 5 and account.talent == 2)
	account.skin = "kayu"  # Seperti setelah sign_out.
	var locked := ProfileSheet.new(account, "skin")
	root.add_child(locked)
	assert(_skin_buttons(locked).slice(1, 3) == [["Level 5", true], ["Level 10", true]])
	var auth := FakeAuth.new()
	Engine.register_singleton("PetakAuth", auth)
	var player := TestAccount.new()
	root.add_child(player)
	player.id = ""
	var welcome := MenuScreen.new()
	welcome.account = player
	root.add_child(welcome)
	assert(welcome._login.visible and not welcome._note.visible)
	_press(welcome, "Masuk dengan Google")
	assert(player.id == "google" and player.display_name == "Linna")
	assert(await player.token() == "token")
	welcome._show_login()
	assert(not welcome._login.visible and welcome._note.visible)
	Engine.unregister_singleton("PetakAuth")
	await process_frame  # Sinyal token masih berjalan di frame ini.
	auth.free()
	var updater := FakeUpdate.new()
	Engine.register_singleton("PetakUpdate", updater)
	for downloaded in [false, true]:
		updater.downloaded = downloaded
		var screen := MenuScreen.new()
		screen.account = player
		root.add_child(screen)
		assert(screen._update.visible == downloaded)
		updater.update_ready.emit()
		assert(screen._update.visible)
		_press(screen, "Pasang pembaruan")
		screen.free()
	updater.update_ready.emit()  # Layar yang sudah ditutup tidak ikut dipanggil.
	assert(updater.checks == 2 and updater.installs == 2)
	Engine.unregister_singleton("PetakUpdate")
	updater.free()
	print("Uji beranda, login dan pembaruan Android, profil, misi harian, riwayat, pilihan talent dan skin lolos")
	quit()
