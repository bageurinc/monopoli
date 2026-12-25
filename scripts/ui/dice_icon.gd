class_name DiceIcon
extends Control
## Sepasang dadu untuk tombol lempar atau satu muka untuk hasil.

const PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	5: [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)],
}


var _value: int


func _init(value := 0) -> void:
	_value = value
	if value > 0:
		custom_minimum_size = Vector2(154, 154)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y) * 0.5
	var c := size / 2
	if _value > 0:
		var face := Ui.box(Color.WHITE, 30, 0, 4, Ui.SAND)
		face.border_width_bottom = 12
		draw_style_box(face, Rect2(c - Vector2.ONE * s, Vector2.ONE * s * 2))
		for pip: Vector2 in PIPS[_value]:
			draw_circle(c + pip * s * 0.5 - Vector2(0, 4), s * 0.16, Ui.CORAL, true, -1, true)
		return
	# Dua dadu bertumpuk, masing-masing dengan tepi tebal dan titik cekung.
	_die(c + Vector2(-36, -12), -0.31, 2)
	_die(c + Vector2(33, 7), 0.24, 5)


func _die(at: Vector2, angle: float, value: int) -> void:
	draw_set_transform(at, angle)
	var rect := Rect2(-46, -46, 92, 92)
	draw_style_box(Ui.box(Color("a3351d"), 21), Rect2(rect.position + Vector2(0, 17), rect.size))
	draw_style_box(Ui.box(Color("f7ba85"), 21), Rect2(rect.position + Vector2(0, 12), rect.size))
	draw_style_box(Ui.box(Ui.CREAM, 21, 0, 4, Color.WHITE), rect)
	for pip: Vector2 in PIPS[value]:
		var point := Vector2(-pip.x, pip.y) * 23
		draw_circle(point, 9, Color("952d20"), true, -1, true)
		draw_circle(point + Vector2(0, 2), 8, Color("db4833"), true, -1, true)
