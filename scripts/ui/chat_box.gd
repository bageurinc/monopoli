class_name ChatBox
extends Control
## Chat satu ruangan: panel berisi pesan, dan cuplikan pesan baru saat panelnya
## tertutup. Panel menempel di atas supaya tidak tertutup papan ketik HP, dan
## tombol permainan di bawah tetap bisa ditekan.

## Harus sama dengan CHAT_LENGTH di cloudflare/room.js.
const MAX_LENGTH := 120
const PHRASES: Array[String] = ["Halo!", "Ayo, giliranmu", "Mahal banget sewanya", "Hoki terus!", "Tunggu sebentar ya", "Seru, main lagi yuk"]
const MAX_TOASTS := 3
const TOAST_TIME := 5.0

var room: OnlineRoom
var toast_top := 40.0  ## jarak cuplikan dari tepi atas, di luar poni kamera
var _ding: Callable
var _panel: PanelContainer
var _scroll: ScrollContainer
var _messages: VBoxContainer
var _note: Label
var _input: LineEdit
var _toasts: VBoxContainer
var _safe_top := 0.0
var _dots: Array[Control] = []
var _wide_buttons: Array[Button] = []


func _init(p_room: OnlineRoom, ding := Callable()) -> void:
	room = p_room
	_ding = ding
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_safe_top = Ui.safe_margins(self).top
	_toasts = Ui.col(10)
	add_child(_toasts)
	_build_panel()
	room.chat_arrived.connect(_on_chat)
	room.chat_refused.connect(_on_refused)
	resized.connect(_fit)
	_fit()
	_refresh_unread()


func _build_panel() -> void:
	_panel = Ui.card(44, 26)
	_panel.visible = false
	add_child(_panel)
	var v := Ui.col(16)
	_panel.add_child(v)
	var head := Ui.row(20)
	head.add_child(Ui.badge("message-circle", 76, Ui.BLUE, Color.WHITE))
	var title := Ui.label("Chat", 46, Ui.INK, 800, true)
	title.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(title)
	head.add_child(_icon_button("x", "plain", close, "Tutup"))
	v.add_child(head)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(_scroll)
	_messages = Ui.col(16)
	_messages.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_messages)
	_note = Ui.label("", 30, Ui.CORAL, 700, true)
	_note.visible = false
	v.add_child(_note)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	for text in PHRASES:
		var b := Ui.button(text, _send.bind(text), "plain", "", 30)
		b.size_flags_horizontal = SIZE_FILL
		b.custom_minimum_size.y = 80
		flow.add_child(b)
	v.add_child(flow)
	var h := Ui.row(14)
	_input = Ui.line_edit(room.chat_draft)
	_input.max_length = MAX_LENGTH
	_input.placeholder_text = "Tulis pesan"
	_input.keep_editing_on_text_submit = true
	_input.text_changed.connect(func(t: String) -> void: room.chat_draft = t)
	_input.text_submitted.connect(func(_t: String) -> void: _send_typed())
	h.add_child(_input)
	h.add_child(_icon_button("arrow-up", "primary", _send_typed, "Kirim"))
	v.add_child(h)


func _icon_button(icon_name: String, kind: String, action: Callable, tip: String) -> Button:
	var b := Ui.button("", action, kind, icon_name)
	b.custom_minimum_size = Vector2(104, 96)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = SIZE_SHRINK_END
	b.tooltip_text = tip
	return b


func _fit() -> void:
	var wide := Ui.wide(self)
	var w := minf(size.x - 48, 860.0 if wide else 1032.0)
	var x := 24.0 if wide else (size.x - w) / 2
	_panel.position = Vector2(x, 24 + _safe_top)
	# Papan ketik HP menutupi hampir separuh bawah layar.
	_panel.size = Vector2(w, size.y * (0.62 if wide else 0.5) - _safe_top)
	_toasts.position = Vector2(x, toast_top + _safe_top)
	_toasts.size.x = w


## Tombol bulat dengan titik jumlah pesan baru, untuk layar permainan.
func round_button(d: float) -> Button:
	var b := Ui.round_button("message-circle", Ui.GREEN, d, toggle)
	b.tooltip_text = "Chat"
	var dot := PanelContainer.new()
	dot.add_theme_stylebox_override("panel", Ui.box(Ui.CORAL, 26, 4, 4, Color.WHITE))
	dot.custom_minimum_size = Vector2(52, 52)
	dot.position = Vector2(d - 44, -10)
	dot.mouse_filter = MOUSE_FILTER_IGNORE
	dot.add_child(Ui.centered(Ui.label("", 28, Color.WHITE, 700)))
	b.add_child(dot)
	_dots.append(dot)
	if is_node_ready():
		_refresh_unread()
	return b


## Tombol selebar daftar, untuk ruang tunggu dan layar hasil.
func wide_button() -> Button:
	var b := Ui.button("Chat", toggle, "plain", "message-circle")
	_wide_buttons.append(b)
	_refresh_unread()
	return b


func toggle() -> void:
	if not close():
		open()


func open() -> void:
	_panel.visible = true
	for c in _toasts.get_children():
		c.queue_free()
	room.chat_read()
	_refresh_unread()
	_rebuild()
	# Di HP, papan ketik baru muncul saat kolomnya diketuk.
	if not ["mobile", "web_android", "web_ios"].any(OS.has_feature):
		_input.grab_focus()


## true bila tadinya terbuka.
func close() -> bool:
	if not _panel.visible:
		return false
	_input.release_focus()
	_panel.visible = false
	_show_note("")
	return true


func _send_typed() -> void:
	if _input.text.strip_edges() != "" and _send(_input.text):
		_input.clear()
		room.chat_draft = ""


func _send(text: String) -> bool:
	if not room.connected:
		_show_note("Sambungan terputus. Coba lagi sebentar.")
		return false
	_show_note("")
	room.send({"t": "chat", "text": text})
	return true


## Pesan yang ditolak dikembalikan ke kolom ketik bila kolomnya masih kosong.
func _on_refused(text: String, note: String) -> void:
	_show_note(note)
	if _input.text == "" and text not in PHRASES:
		_input.text = text
		_input.caret_column = text.length()
		room.chat_draft = text


func _show_note(text: String) -> void:
	_note.text = text
	_note.visible = text != ""


func _on_chat(fresh: Array) -> void:
	if _panel.visible:
		room.chat_read()
		_rebuild()
	else:
		var others := fresh.filter(func(m: Dictionary) -> bool: return not m.mine)
		for m: Dictionary in others:
			_toast(m)
		if not others.is_empty() and _ding.is_valid():
			_ding.call()
	_refresh_unread()


func _refresh_unread() -> void:
	var n := room.chat_unread()
	for dot in _dots:
		dot.visible = n > 0
		(dot.get_child(0) as Label).text = str(n) if n < 10 else "9+"
	# Ruang tunggu disusun ulang tiap ada perubahan, jadi tombol lamanya hilang.
	_wide_buttons.assign(_wide_buttons.filter(func(b: Variant) -> bool: return is_instance_valid(b)))
	for b in _wide_buttons:
		b.text = "Chat, %d pesan baru" % n if n else "Chat"


func _rebuild() -> void:
	for c in _messages.get_children():
		_messages.remove_child(c)
		c.queue_free()
	if room.chat.is_empty():
		_messages.add_child(Ui.label("Belum ada pesan. Sapa temanmu, atau pilih kalimat di bawah.", 34, Ui.INK_SOFT, 500, true))
	for m: Dictionary in room.chat:
		_messages.add_child(_line(m, 64, 34))
	# Tinggi tulisan yang terlipat baru pasti setelah disusun.
	await get_tree().process_frame
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _line(m: Dictionary, icon_size: int, text_size: int) -> Control:
	var h := Ui.row(16)
	var icon := Ui.badge(Ui.char_icon(m.char), icon_size, Ui.PLAYER_COLORS[m.slot])
	icon.size_flags_vertical = SIZE_SHRINK_BEGIN
	h.add_child(icon)
	var c := Ui.col(-4)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.add_child(Ui.label("Kamu" if m.mine else m.name, 26, Ui.INK_SOFT, 600))
	c.add_child(Ui.label(m.text, text_size, Ui.INK, 600, true))
	h.add_child(c)
	return h


func _toast(m: Dictionary) -> void:
	if _toasts.get_child_count() >= MAX_TOASTS:
		var oldest := _toasts.get_child(0)
		_toasts.remove_child(oldest)
		oldest.queue_free()
	var p := Ui.card(34, 16)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.custom_minimum_size.x = minf(_toasts.size.x, 700)
	p.size_flags_horizontal = SIZE_SHRINK_CENTER
	p.add_child(_line(m, 56, 32))
	_toasts.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(TOAST_TIME)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
