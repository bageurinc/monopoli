class_name Account
extends Node
## Identitas pemain lewat login Google (versi Chrome), memakai Firebase
## Authentication. Hanya nama dan ID akun yang disimpan, dan hanya di perangkat ini.
## Login hanya untuk nama dan simpanan per akun. Ruangan online tidak memercayai
## login ini; tiap kursi dijaga kunci acak dari server. Kalau nanti ada data per
## akun di server, server wajib memeriksa sendiri token login.

signal changed

const PATH := "user://account.json"

var id := ""
var display_name := ""
var _callback: JavaScriptObject


func _ready() -> void:
	if not available() or not FileAccess.file_exists(PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if d is Dictionary:
		id = str(d.get("id", ""))
		display_name = str(d.get("name", ""))


static func available() -> bool:
	return OS.has_feature("web")


func signed_in() -> bool:
	return id != ""


func sign_in() -> void:
	var auth := JavaScriptBridge.get_interface("petakAuth")
	if auth == null:
		return
	_callback = JavaScriptBridge.create_callback(_on_signed_in)
	var firebase: Dictionary = ProjectSettings.get_setting("application/config/firebase", {})
	auth.open(JSON.stringify(firebase), _callback)


func sign_out() -> void:
	var auth := JavaScriptBridge.get_interface("petakAuth")
	if auth:
		auth.signOut()
	id = ""
	display_name = ""
	DirAccess.remove_absolute(PATH)
	changed.emit()


func _on_signed_in(args: Array) -> void:
	id = str(args[0])
	display_name = str(args[1]).left(12)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"id": id, "name": display_name}))
		f.close()
	changed.emit()


## Tiap akun punya simpanan sendiri; tamu memakai simpanan umum.
func save_path() -> String:
	return "user://save.json" if id == "" else "user://save_%s.json" % id.sha256_text().left(16)
