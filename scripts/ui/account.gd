class_name Account
extends Node
## Akun pemain lewat login Google (Chrome dan Android), memakai Firebase Authentication,
## dan permintaan data akun ke server. Server memeriksa sendiri token login di
## setiap permintaan; ID di perangkat ini hanya memilih simpanan yang dipakai.

signal changed
signal name_changed
signal _token_arrived(token: String)

const PATH := "user://account.json"

var id := ""
var display_name := ""
var guest_talent := 0
## Skin dadu di perangkat ini, lihat Models.SKINS.
var skin := "kayu"
var _signed_in_callback: JavaScriptObject
var _token_callback: JavaScriptObject


func _ready() -> void:
	if not available():
		return
	if _android():
		_android().connect("login_success", func(uid: String, title: String) -> void: _on_signed_in([uid, title]))
		_android().connect("token_ready", func(t: String) -> void: _token_arrived.emit(t))
	else:
		_signed_in_callback = JavaScriptBridge.create_callback(_on_signed_in)
		_token_callback = JavaScriptBridge.create_callback(func(args: Array) -> void: _token_arrived.emit(str(args[0])))
	if not FileAccess.file_exists(PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if d is Dictionary:
		restore(d)


func restore(d: Dictionary) -> void:
	id = str(d.get("id", ""))
	display_name = str(d.get("name", ""))
	var saved := str(d.get("skin", ""))
	skin = saved if Models.SKINS.has(saved) else "kayu"


func to_dict() -> Dictionary:
	return {"id": id, "name": display_name, "skin": skin}


func _store() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))
		f.close()


static func available() -> bool:
	return OS.has_feature("web") or _android() != null


## Plugin tools/firebase/java/PetakAuth.java, hanya ada di versi Android.
static func _android() -> Object:
	return Engine.get_singleton("PetakAuth") if Engine.has_singleton("PetakAuth") else null


func signed_in() -> bool:
	return id != ""


func sign_in() -> void:
	if _android():
		_android().login()
		return
	var auth := JavaScriptBridge.get_interface("petakAuth")
	if auth:
		auth.open(_config(), _signed_in_callback)


func sign_out() -> void:
	if _android():
		_android().logout()
	else:
		var auth := JavaScriptBridge.get_interface("petakAuth")
		if auth:
			auth.signOut(_config())
	id = ""
	display_name = ""
	skin = "kayu"
	DirAccess.remove_absolute(PATH)
	changed.emit()


func set_display_name(text: String) -> void:
	display_name = text
	_store()
	name_changed.emit()


func set_skin(value: String) -> void:
	skin = value
	_store()


## Token login untuk server. "" bila belum masuk atau sesinya sudah habis.
func token() -> String:
	if not signed_in() or not available():
		return ""
	if _android():
		_android().requestToken()
		return await _token_arrived
	var auth := JavaScriptBridge.get_interface("petakAuth")
	if auth == null:
		return ""
	auth.token(_config(), _token_callback)
	return await _token_arrived


## Meminta data ke server. Hasilnya selalu punya "status": kode HTTP, 0 bila
## server tidak terjangkau, atau 401 bila harus masuk lagi.
func fetch(path: String, body: Variant = null) -> Dictionary:
	var headers: PackedStringArray = []
	if signed_in():
		var t: String = await token()
		if t != "":
			headers.append("Authorization: Bearer " + t)
	var http := HTTPRequest.new()
	http.timeout = 15
	# Di Chrome isinya sudah dibuka oleh browser.
	http.accept_gzip = not OS.has_feature("web")
	add_child(http)
	var method := HTTPClient.METHOD_GET if body == null else HTTPClient.METHOD_PUT
	var sent := http.request(OnlineRoom.server().replace("ws", "http") + path, headers, method, "" if body == null else JSON.stringify(body))
	var answer: Array = await http.request_completed if sent == OK else [sent, 0, [], PackedByteArray()]
	http.queue_free()
	var text := (answer[3] as PackedByteArray).get_string_from_utf8()
	var d: Variant = JSON.parse_string(text) if text != "" else null
	var out: Dictionary = OnlineRoom.whole_numbers(d) if d is Dictionary else {}
	out.status = answer[1] if d is Dictionary else 0
	return out


func _config() -> String:
	return JSON.stringify(ProjectSettings.get_setting("application/config/firebase", {}))


func _on_signed_in(args: Array) -> void:
	if id != str(args[0]):
		skin = "kayu"
	id = str(args[0])
	set_display_name(str(args[1]).left(12))
	changed.emit()


## Tiap akun punya simpanan sendiri; tamu memakai simpanan umum.
func save_path() -> String:
	return "user://save.json" if id == "" else "user://save_%s.json" % id.sha256_text().left(16)
