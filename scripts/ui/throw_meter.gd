class_name ThrowMeter
extends Control
## Pengukur tenaga lemparan di atas tombol dadu: makin lama ditahan makin
## kencang. Hanya mengubah gerakan dadu; angkanya tetap dari FairRandom.

signal thrown(power: float)

## Ketukan sesingkat ini selalu pelan, dan tenaga penuh setelah FULL detik.
const TAP := 0.15
const FULL := 1.2

var power := 0.0
var held := false
var _button: Button
var _caption: Label
var _idle_text: String
var _shaken: Control
var _time := 0.0


## Memasang pengukur pada tombol. caption berganti selama ditahan, shaken ikut bergetar.
static func attach(button: Button, caption: Label = null, shaken: Control = null) -> ThrowMeter:
	var m := ThrowMeter.new()
	m._button = button
	m._caption = caption
	m._idle_text = caption.text if caption else ""
	m._shaken = shaken
	m.mouse_filter = MOUSE_FILTER_IGNORE
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	button.add_child(m)
	button.button_down.connect(m.begin)
	button.button_up.connect(m.stop)
	button.pressed.connect(func() -> void: m.thrown.emit(m.power))
	return m


static func word(p: float) -> String:
	return "Pelan" if p < 0.34 else "Sedang" if p < 0.75 else "Kencang"


func begin() -> void:
	held = true
	power = 0.0
	_time = 0.0


## Berhenti mengisi. Tenaga terakhir disimpan karena tombol bisa mengirim
## "pressed" sesudahnya; melepas jari di luar tombol membatalkan lemparan.
func stop() -> void:
	held = false
	if _caption:
		_caption.text = _idle_text
	if _shaken:
		_shaken.rotation = 0.0
	queue_redraw()


func _process(dt: float) -> void:
	if not held:
		return
	_time += dt
	power = clampf((_time - TAP) / (FULL - TAP), 0.0, 1.0)
	if _caption:
		_caption.text = word(power)
	if _shaken:
		_shaken.pivot_offset = _shaken.size / 2
		_shaken.rotation = sin(_time * 34.0) * 0.16 * power
	queue_redraw()


func _draw() -> void:
	if not held:
		return
	var color := Ui.GREEN.lerp(Ui.MANGO, minf(power * 2.0, 1.0)).lerp(Ui.CORAL.darkened(0.15), maxf(power * 2.0 - 1.0, 0.0))
	if is_equal_approx(size.x, size.y):
		var r := size.x * 0.5 + 14.0
		draw_arc(size / 2, r, 0.0, TAU, 72, Color(Ui.INK, 0.28), 22.0, true)
		if power > 0.0:
			draw_arc(size / 2, r, -PI / 2, -PI / 2 + TAU * power, 72, color, 22.0, true)
	else:
		var inset := 76.0 if _shaken else 30.0
		var bar := Rect2(inset, size.y - 30, size.x - 2 * inset, 18)
		draw_style_box(Ui.box(Color(Ui.INK, 0.28), 9), bar)
		if power > 0.03:
			bar.size.x *= power
			draw_style_box(Ui.box(Ui.MANGO, 9), bar)
