class_name BoardView
extends Control
## Papan 7 x 11 petak yang pas untuk layar tegak. Ketuk petak untuk detail.

signal tile_tapped(i: int)

const COLS := 7
const ROWS := 11
const GAP := 6.0

var game: RintisGame
var token_pos: Array[Vector2] = []
var token_tile: Array[int] = []
var highlight := -1:
	set(v):
		highlight = v
		queue_redraw()
## Kepemilikan yang sedang ditampilkan; diperbarui saat animasi sampai di kejadiannya.
var shown: Array[Dictionary] = []


func setup(g: RintisGame) -> void:
	game = g
	shown = g.tiles.duplicate(true)
	token_tile.clear()
	for p in g.players:
		token_tile.append(p.pos)
	snap_tokens()


func sync_tile(i: int) -> void:
	shown[i] = game.tiles[i].duplicate()
	queue_redraw()


func cell() -> Vector2:
	return Vector2(size.x / COLS, size.y / ROWS)


func tile_rect(i: int) -> Rect2:
	var g: Vector2
	if i < 6:
		g = Vector2(i, 0)
	elif i < 16:
		g = Vector2(6, i - 6)
	elif i < 22:
		g = Vector2(22 - i, 10)
	else:
		g = Vector2(0, 32 - i)
	return Rect2(g * cell(), cell()).grow(-GAP / 2)


func center_rect() -> Rect2:
	return Rect2(cell(), Vector2(cell().x * 5, cell().y * 9)).grow(-GAP)


func token_target(p: int, i: int) -> Vector2:
	var mates: Array[int] = []
	for k in token_tile.size():
		if (token_tile[k] == i or k == p) and not game.players[k].out:
			mates.append(k)
	# Bidak menutupi ikon petak, bukan namanya.
	var r := tile_rect(i)
	var c := r.position + Vector2(r.size.x / 2, r.size.y * 0.25)
	if mates.size() <= 1:
		return c
	var k := mates.find(p)
	return c + Vector2((k % 2 - 0.5) * 58, (k / 2) * 56.0)


func snap_tokens() -> void:
	token_pos.clear()
	for p in token_tile.size():
		token_pos.append(token_target(p, token_tile[p]))
	queue_redraw()


## Bidak melompat petak demi petak.
func walk(p: int, from: int, steps: int, step_time: float, on_step: Callable) -> void:
	for k in absi(steps):
		var i := posmod(from + (k + 1) * signi(steps), Board.SIZE)
		token_tile[p] = i
		await _hop(p, token_target(p, i), step_time)
		on_step.call()
	await settle(step_time)


func jump(p: int, i: int, time: float) -> void:
	token_tile[p] = i
	await _hop(p, token_target(p, i), time)
	await settle(0.1)


func settle(time: float) -> void:
	var tw := create_tween().set_parallel()
	for q in token_tile.size():
		tw.tween_method(func(v: Vector2) -> void:
			token_pos[q] = v
			queue_redraw(), token_pos[q], token_target(q, token_tile[q]), time)
	await tw.finished


func _hop(p: int, to: Vector2, time: float) -> void:
	var from := token_pos[p]
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		token_pos[p] = from.lerp(to, t) - Vector2(0, sin(t * PI) * 34)
		queue_redraw(), 0.0, 1.0, time)
	await tw.finished


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and game:
		snap_tokens()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in Board.SIZE:
			if tile_rect(i).has_point(e.position):
				tile_tapped.emit(i)
				return


func _draw() -> void:
	if game == null:
		return
	for i in Board.SIZE:
		_draw_tile(i)
	if highlight >= 0:
		draw_style_box(Ui.box(Color.TRANSPARENT, 20, 0, 7, Ui.MANGO), tile_rect(highlight).grow(4))
	for p in token_pos.size():
		if not game.players[p].out and p != game.current:
			_draw_token(p)
	if not game.players[game.current].out:
		_draw_token(game.current)


func _draw_token(p: int) -> void:
	var c := token_pos[p]
	var color := Ui.PLAYER_COLORS[game.players[p].token]
	draw_circle(c + Vector2(0, 7), 34, Color(0, 0, 0, 0.35), true, -1, true)
	draw_circle(c, 34, Color.WHITE if p == game.current else Ui.INK, true, -1, true)
	draw_circle(c, 28, color, true, -1, true)
	_icon(Ui.PLAYER_ICONS[game.players[p].token], c, 36, Ui.INK)


func _draw_tile(i: int) -> void:
	var r := tile_rect(i)
	var def := Board.TILES[i]
	if not Board.is_ownable(i):
		_draw_special(i, r)
		return
	var t := shown[i]
	var color := Board.tile_color(i)
	draw_style_box(Ui.box(Ui.CREAM, 16), r)
	var head := Ui.box(color, 0)
	head.corner_radius_top_left = 16
	head.corner_radius_top_right = 16
	var head_h := r.size.y * 0.42
	draw_style_box(head, Rect2(r.position, Vector2(r.size.x, head_h)))
	_icon(Board.tile_icon(i), r.position + Vector2(r.size.x / 2, head_h / 2), minf(head_h * 0.78, 52), Color.WHITE)
	_text(def.name, r.position.y + head_h + r.size.y * 0.205, r, 25, 800, Ui.INK)
	var foot_h := r.size.y * 0.27
	var foot := Rect2(r.position.x, r.end.y - foot_h, r.size.x, foot_h)
	if t.owner < 0:
		_text("%d jt" % def.price, foot.get_center().y + 7, r, 22, 600, Ui.INK_SOFT)
		return
	var fs := Ui.box(Ui.PLAYER_COLORS[game.players[t.owner].token], 0)
	fs.corner_radius_bottom_left = 16
	fs.corner_radius_bottom_right = 16
	draw_style_box(fs, foot)
	var icons: Array[String] = [Ui.PLAYER_ICONS[game.players[t.owner].token]]
	if t.pawned:
		_text("Gadai", foot.get_center().y + 8, r, 22, 800, Ui.INK)
		return
	if t.level == Board.MAX_LEVEL:
		icons.append("gem")
	else:
		for k in t.level:
			icons.append("house")
	for k in icons.size():
		_icon(icons[k], foot.get_center() + Vector2((k - (icons.size() - 1) / 2.0) * 32, 0), 28, Ui.INK)


func _draw_special(i: int, r: Rect2) -> void:
	var def := Board.TILES[i]
	var bg := Ui.TEAL_MID
	var fg := Ui.MANGO
	match def.kind:
		Board.Kind.START:
			bg = Ui.MANGO
			fg = Ui.INK
		Board.Kind.HACKED:
			bg = Ui.CORAL
			fg = Ui.CREAM
		Board.Kind.REST:
			bg = Color("8c4a22")
	draw_style_box(Ui.box(bg, 16), r)
	var words: PackedStringArray = def.name.split(" ")
	_icon(def.icon, r.position + Vector2(r.size.x / 2, r.size.y * 0.32), 58, fg)
	var text_color := Ui.INK if def.kind == Board.Kind.START else Ui.CREAM
	for k in words.size():
		_text(words[k], r.end.y - r.size.y * (0.11 if words.size() > 1 else 0.18) - (words.size() - 1 - k) * 26, r, 25, 800, text_color)


func _icon(name: String, c: Vector2, s: float, color: Color) -> void:
	draw_texture_rect(Ui.icon(name), Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false, color)


func _text(text: String, y: float, r: Rect2, fs: int, weight: int, color: Color) -> void:
	var f := Ui.font(weight)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > r.size.x - 10:
		fs = int(fs * (r.size.x - 10) / w)
	draw_string(f, Vector2(r.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, color)
