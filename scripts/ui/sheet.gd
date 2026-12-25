class_name Sheet
extends Control
## Lembar yang muncul dari bawah layar, dengan judul dan tombol tutup.

signal closed

var body: VBoxContainer
var _panel: PanelContainer
var _scroll: ScrollContainer


func _init(title: String, icon_name := "", icon_bg := Ui.MANGO, icon_fg := Ui.INK, closable := true) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.12, 0.07, 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if closable:
		dim.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				close())
	add_child(dim)
	_panel = PanelContainer.new()
	var s := Ui.box(Ui.PAPER, 0, 40)
	s.corner_radius_top_left = 48
	s.corner_radius_top_right = 48
	_panel.add_theme_stylebox_override("panel", s)
	_panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(_panel)
	var outer := Ui.col(28)
	_panel.add_child(outer)
	var head := Ui.row(24)
	if icon_name != "":
		head.add_child(Ui.badge(icon_name, 88, icon_bg, icon_fg))
	var tl := Ui.label(title, 50, Ui.INK, 800, true)
	tl.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(tl)
	if closable:
		var x := Ui.button("", close, "plain", "x")
		x.custom_minimum_size = Vector2(104, 100)
		x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.size_flags_horizontal = SIZE_SHRINK_END
		head.add_child(x)
	outer.add_child(head)
	outer.add_child(Ui.batik(26, icon_bg if icon_bg != Ui.MANGO else Ui.CORAL))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)
	body = Ui.col(22)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(body)
	body.minimum_size_changed.connect(_fit)


func _ready() -> void:
	resized.connect(_fit)
	(_panel.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 40 + Ui.safe_margins(self).bottom
	_fit()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func _fit() -> void:
	if is_inside_tree():
		_scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, size.y * 0.72)
		_dock.call_deferred()


func _dock() -> void:
	_panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE)
	var side := maxf(0.0, (size.x - 1080) / 2)
	_panel.offset_left = side
	_panel.offset_right = -side


func close() -> void:
	closed.emit()
	queue_free()
