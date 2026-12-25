extends SceneTree
## Suara pembuka hanya berbunyi di awal permainan baru, offline dan online.
## Jalankan: godot --headless --path . -s tests/opening.gd

var main: Node
var failed := false


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	# Suara buatan 10 detik, supaya hasilnya tidak bergantung pada berkas aslinya.
	var tone := AudioStreamWAV.new()
	tone.mix_rate = 8000
	tone.data = PackedByteArray()
	tone.data.resize(80000)
	main._opening.stream = tone
	main.settings.sound = true
	var setup := range(2).map(func(i: int) -> Dictionary: return {"name": "P%d" % i, "bot": false, "token": i, "char": i})

	expect(false, "di menu")
	main.start_new(setup, 12, Board.QUICK)
	expect(true, "permainan baru")
	main.show_menu()
	expect(false, "kembali ke menu")

	main.settings.sound = false
	main.start_new(setup, 12, Board.QUICK)
	expect(false, "suara dimatikan")
	main.settings.sound = true

	var g := RintisGame.new()
	g.start(setup, 12, "uji", Board.QUICK)
	play_online(g)
	expect(true, "permainan online baru")
	g.apply({"do": "roll"})
	main.play(g)
	expect(false, "permainan yang dilanjutkan")
	play_online(g)
	expect(false, "menyambung lagi ke ruangan")
	quit(1 if failed else 0)


func play_online(g: RintisGame) -> void:
	main.room = OnlineRoom.new()
	main.room.queue.append({"state": g.to_dict(), "events": [], "sync": true, "n": 0, "you": 0, "left": -1})
	main._play_online()


func expect(sounding: bool, what: String) -> void:
	if main._opening.playing == sounding:
		print("ok    " + what)
	else:
		failed = true
		printerr("GAGAL " + what)
