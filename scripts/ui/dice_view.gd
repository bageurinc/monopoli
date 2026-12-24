class_name DiceView
extends Control
## Dua dadu yang digambar langsung; hasilnya selalu berasal dari mesin aturan.

const S := 124.0
const PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	5: [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)],
}

var faces: Array[int] = [5, 6]
var angles: Array[float] = [-0.09, 0.12]
var lift := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(S * 2 + 60, S + 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play(d1: int, d2: int, duration: float) -> void:
	var steps := maxi(3, int(duration / 0.07))
	for k in steps:
		faces = [randi_range(1, 6), randi_range(1, 6)]
		angles = [randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)]
		lift = sin(PI * k / steps) * 40.0
		queue_redraw()
		await get_tree().create_timer(duration / steps).timeout
	faces = [d1, d2]
	angles = [-0.09, 0.12]
	lift = 0.0
	queue_redraw()


func _draw() -> void:
	for k in 2:
		var c := size / 2 + Vector2((k - 0.5) * (S + 34), -lift)
		draw_set_transform(c + Vector2(0, 12 + lift), angles[k])
		draw_style_box(Ui.box(Color(0, 0, 0, 0.28), 28), Rect2(-S / 2, -S / 2, S, S))
		draw_set_transform(c, angles[k])
		draw_style_box(Ui.box(Color("fffaf0"), 28, 0, 4, Ui.SAND), Rect2(-S / 2, -S / 2, S, S))
		for pip: Vector2 in PIPS[faces[k]]:
			draw_circle(pip * S * 0.26, S * 0.092, Ui.CORAL if faces[k] == 1 else Ui.INK, true, -1, true)
	draw_set_transform(Vector2.ZERO)
