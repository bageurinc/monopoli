class_name OnlineRoom
extends Node
## Sambungan ke satu ruangan online. Server yang menjalankan aturan; di sini
## hanya pengiriman pilihan dan antrean keadaan yang akan ditampilkan.

signal joined
signal room_changed
signal failed(text: String)
signal game_arrived
signal points_arrived
signal chat_arrived(fresh: Array)  ## kosong bila seluruh isi chat disamakan ulang
signal chat_refused(text: String, note: String)

const SESSION := "user://online.json"
const NATIVE_SERVER := "wss://petak-rintis.bageur-inc.workers.dev"
## Harus sama dengan PROTOCOL di cloudflare/room.js.
const PROTOCOL := 2
const PING_MS := 20000
const MAX_RETRY_MS := 8000
const CHAT_KEPT := 40

var code := ""
var room := {}  ## {state, limit, seats: [{name, bot, host, away, online} atau null], you}
var me := -1  ## urutan main pemain ini di RintisGame.players
var step := 0
var connected := false
var queue: Array[Dictionary] = []
var points := -1  ## poin peringkat dari permainan yang baru selesai, -1 bila tidak ada
var chat: Array = []  ## {id, slot, name, char, text, mine}
var chat_seen := 0  ## id pesan terakhir yang sudah dibaca
var chat_draft := ""  ## ketikan yang belum dikirim, bertahan saat berpindah layar
var _key := ""
var _name := ""
var _ws: WebSocketPeer
var _greeted := false
var _next_ping := 0
var _waiting_pong := false
var _retry_at := 0
var _retry_ms := 1000
var _deadline := -1


static func server() -> String:
	var custom := str(ProjectSettings.get_setting("application/config/online_server", ""))
	if custom != "":
		return custom
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("location.origin.replace(/^http/, 'ws')", true))
	return NATIVE_SERVER


## Kode dari link undangan (?ruang=123456), hanya di versi Chrome.
static func invited_code() -> String:
	if not OS.has_feature("web"):
		return ""
	var c := str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('ruang') || '')", true))
	return c if c.length() == 6 and c.is_valid_int() else ""


## Ruangan yang bisa dimasuki lagi, {} bila tidak ada.
static func saved_session() -> Dictionary:
	if not FileAccess.file_exists(SESSION):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SESSION))
	return d if d is Dictionary and d.has_all(["code", "key"]) else {}


static func forget_session() -> void:
	DirAccess.remove_absolute(SESSION)


func open(p_code: String, p_name: String, key := "") -> void:
	code = p_code
	_name = p_name
	_key = key
	_connect()


func invite_link() -> String:
	return "%s/?ruang=%s" % [server().replace("ws", "http"), code]


func send(message: Dictionary) -> void:
	if connected:
		_ws.send_text(JSON.stringify(message))


func act(a: Dictionary) -> void:
	send({"t": "act", "n": step, "a": a})


## Keluar dari ruangan. Di tengah permainan, bot menggantikan dan pemain masih
## bisa kembali lewat menu.
func leave() -> void:
	send({"t": "leave"})
	if room.get("state", "") != "play":
		forget_session()
	stop()


func stop() -> void:
	set_process(false)
	connected = false
	if _ws:
		_ws.close()
		_ws.poll()  # mengirim pesan terakhir sebelum dilepas
	queue_free()


func seat_of(token: int) -> Dictionary:
	var s: Variant = room.seats[token] if room.has("seats") else null
	return s if s is Dictionary else {"away": true, "bot": false}


func my_seat() -> Dictionary:
	return seat_of(room.you) if room.get("you", -1) >= 0 else {}


func is_host() -> bool:
	return my_seat().get("host", false)


func chat_unread() -> int:
	return chat.filter(func(m: Dictionary) -> bool: return m.id > chat_seen and not m.mine).size()


func chat_read() -> void:
	if not chat.is_empty():
		chat_seen = chat.back().id


## Sisa detik untuk keputusan yang sedang ditunggu, -1 bila tidak ada batas.
func seconds_left() -> int:
	return maxi(0, ceili((_deadline - Time.get_ticks_msec()) / 1000.0)) if _deadline >= 0 else -1


func _connect() -> void:
	_ws = WebSocketPeer.new()
	# Tab yang tersembunyi tidak membaca pesan, jadi antreannya dibuat lapang.
	_ws.inbound_buffer_size = 1 << 22
	_ws.max_queued_packets = 4096
	_greeted = false
	_waiting_pong = false
	_next_ping = Time.get_ticks_msec() + PING_MS
	if _ws.connect_to_url("%s/api/rooms/%s/ws" % [server(), code if code != "" else "new"]) != OK:
		_lost()


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if _ws == null:
		if now >= _retry_at and _retry_at > 0:
			_connect()
		return
	_ws.poll()
	var state := _ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and not _greeted:
		_greeted = true
		_ws.send_text(JSON.stringify({"t": "join", "v": PROTOCOL, "name": _name, "key": _key}))
	while _ws != null and _ws.get_available_packet_count() > 0:
		_receive(_ws.get_packet().get_string_from_utf8())
	if _ws == null:
		return
	if state == WebSocketPeer.STATE_CLOSED:
		_lost()
	elif now >= _next_ping:
		_next_ping = now + PING_MS
		if _waiting_pong or state != WebSocketPeer.STATE_OPEN:
			_ws.close()
			_lost()
		else:
			_waiting_pong = true
			_ws.send_text("ping")


func _lost() -> void:
	_ws = null
	connected = false
	if _key == "":
		_fail("Tidak bisa tersambung. Periksa internet, lalu coba lagi.")
		return
	_retry_at = Time.get_ticks_msec() + _retry_ms
	_retry_ms = mini(_retry_ms * 2, MAX_RETRY_MS)
	room_changed.emit()


func _fail(text: String) -> void:
	_ws = null
	_retry_at = 0
	connected = false
	set_process(false)
	failed.emit(text)


func _receive(text: String) -> void:
	_waiting_pong = false
	if text == "pong":
		return
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var m: Dictionary = whole_numbers(parsed)
	match m.t:
		"joined":
			code = m.code
			_key = m.key
			connected = true
			_retry_ms = 1000
			var f := FileAccess.open(SESSION, FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify({"code": code, "key": _key}))
				f.close()
			joined.emit()
		"room":
			room = m
			if m.state == "lobby":
				points = -1
			room_changed.emit()
		"game":
			queue.append(m)
			game_arrived.emit()
		"points":
			points = m.points
			points_arrived.emit()
		"chat":
			chat = (m.list if m.sync else chat + m.list).slice(-CHAT_KEPT)
			chat_arrived.emit([] if m.sync else m.list)
		"chat_no":
			chat_refused.emit(m.text, m.note)
		"error":
			if m.reason != "replaced":
				forget_session()
			_fail(m.text)


## Mengambil keadaan berikutnya. Bila tertinggal jauh, misalnya karena tab lama
## tersembunyi, langsung melompat ke keadaan terakhir.
func next_update() -> Dictionary:
	var m: Dictionary = queue.pop_front()
	if queue.size() > 5:
		m = queue.pop_back()
		queue.clear()
		m.sync = true
	step = m.n
	me = m.you
	_deadline = Time.get_ticks_msec() + m.left if m.left >= 0 else -1
	return m


## JSON hanya mengenal pecahan, sedangkan semua angka di permainan ini bulat.
static func whole_numbers(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v)
		TYPE_ARRAY:
			return (v as Array).map(whole_numbers)
		TYPE_DICTIONARY:
			for k: Variant in v:
				v[k] = whole_numbers(v[k])
	return v
