class_name DiceIcon
extends Control
## Gambar dadu isometrik untuk tombol lempar.

const PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	5: [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)],
}


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y) * 0.5
	var c := size / 2
	var right := Vector2(0.86, -0.42) * s
	var left := Vector2(-0.86, -0.42) * s
	var down := Vector2(0, 0.95) * s
	var top := c - Vector2(0, 0.0)
	_face(top + (right + left) * 0.5, right * 0.5, left * 0.5, Color.WHITE, 5)
	_face(top + left * 0.5 + down * 0.5, left * 0.5, down * 0.5, Color("ffe3df"), 3)
	_face(top + right * 0.5 + down * 0.5, right * 0.5, down * 0.5, Color("f7c6bf"), 6)


func _face(c: Vector2, u: Vector2, v: Vector2, color: Color, n: int) -> void:
	var pts := PackedVector2Array([c - u - v, c + u - v, c + u + v, c - u + v])
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, color, size.x * 0.05, true)
	for p: Vector2 in PIPS[n]:
		var ring := PackedVector2Array()
		for j in 14:
			ring.append(c + u * (p.x * 0.52 + cos(TAU * j / 14) * 0.17) + v * (p.y * 0.52 + sin(TAU * j / 14) * 0.17))
		draw_colored_polygon(ring, Color("c93a35"))
