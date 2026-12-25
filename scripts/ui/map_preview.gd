extends Control
## Tampilan memakai World yang sama dengan permainan. Gerakan kamera selalu lokal.
signal closed

var world: World
var mode: String
var selected: String
var pick: Callable
var _title: Label
var _info: Label
var _header := Ui.col(6)
var _panel := Ui.card(46, 24)
var _choices := Ui.row(16)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_header)
	_title = Ui.outlined("", 66, Color.WHITE, Ui.INK)
	_header.add_child(_title)
	_info = Ui.outlined("", 33, Ui.CREAM, Ui.INK)
	_header.add_child(_info)
	add_child(_panel)
	_panel.grow_vertical = GROW_DIRECTION_BEGIN
	resized.connect(_layout)
	_layout()
	var v := Ui.col(16)
	_panel.add_child(v)
	v.add_child(Ui.centered(Ui.label("Geser mendatar untuk memutar, naik turun untuk menggeser", 28, Ui.INK_SOFT)))
	v.add_child(_choices)
	var actions := Ui.row(16)
	v.add_child(actions)
	actions.add_child(Ui.button("Kembali", close, "plain"))
	if pick.is_valid():
		actions.add_child(Ui.button("Gunakan peta ini", _confirm, "primary", "check"))
	_select(selected)


func _layout() -> void:
	var safe := Ui.safe_margins(self)
	var wide := size.x >= World.PREVIEW_SPLIT
	var center: float = 540.0 if wide else size.x * 0.5
	_header.position = Vector2(center - 492, size.y * 0.27 if wide else 42 + safe.top)
	_header.size = Vector2(984, 0)
	_panel.size = Vector2(984, 0)
	_panel.position = Vector2(center - 492, (size.y * 0.73 if wide else size.y - 38 - safe.bottom) - _panel.size.y)


func _select(id: String) -> void:
	selected = id
	world.preview(Board.of(mode, id))
	_title.text = Board.MAP_NAMES[id]
	var count := 24 if mode == Board.QUICK else 18
	_info.text = "32 petak • %d kerajaan • 4 gerbang" % count if id == Board.KINGDOM else "32 petak • %d kota" % count
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	if pick.is_valid():
		for key: String in Board.MAP_NAMES:
			var b := Ui.button(Board.MAP_NAMES[key], _select.bind(key), "dark" if id == key else "plain", "check" if id == key else "", 34)
			_choices.add_child(b)
	else:
		_choices.add_child(Ui.centered(Ui.label("Peta dipilih pemilik ruangan", 34, Ui.INK)))


func _gui_input(event: InputEvent) -> void:
	# Sentuhan juga menghasilkan event mouse di proyek ini.
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		world.drag_preview(event.relative)


func _confirm() -> void:
	pick.call(selected)
	close()


func close() -> void:
	closed.emit()
	queue_free()
