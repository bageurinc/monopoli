class_name AccountSheet
extends Sheet
## Lembar yang isinya diambil dari server, dengan keadaan memuat dan gagal.

var account: Account


func _init(p_account: Account, title: String, icon_name: String, icon_bg: Color, icon_fg: Color) -> void:
	super(title, icon_name, icon_bg, icon_fg)
	account = p_account


## Mengambil data lalu mengembalikannya. {} bila gagal; pesannya sudah tampil.
func load_data(path: String, retry: Callable) -> Dictionary:
	clear()
	body.add_child(Ui.centered(Ui.label("Memuat", 36, Ui.INK_SOFT, 600)))
	var d: Dictionary = await account.fetch(path)
	if not is_inside_tree():
		return {}
	clear()
	if d.status == 200:
		return d
	if d.status == 401:
		body.add_child(Ui.label("Sesi login sudah habis. Masuk lagi untuk melihat profilmu.", 34, Ui.INK, 600, true))
		body.add_child(Ui.button("Masuk dengan Google", account.sign_in, "white", "user"))
	else:
		body.add_child(Ui.label(d.get("error", "Tidak bisa tersambung. Periksa internet, lalu coba lagi."), 34, Ui.INK, 600, true))
		body.add_child(Ui.button("Coba lagi", retry, "dark"))
	return {}


func clear() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()


## Kotak kecil berisi satu angka.
static func stat(value: String, text: String, color := Ui.SAND) -> Control:
	var p := Ui.panel(color, 28, 16)
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	var c := Ui.col(-6)
	c.add_child(Ui.centered(Ui.label(value, 52, Ui.INK, 700)))
	c.add_child(Ui.centered(Ui.label(text, 28, Ui.INK, 500)))
	p.add_child(c)
	return p
