class_name Effects
extends Control
## Efek di atas papan: cap kertas, koin terbang, dan konfeti kemenangan.
## Semuanya bergerak di layar saja; kamera tidak pernah ikut bergerak.

const COLORS: Array[Color] = [Color("c8553d"), Color("e9a23b"), Color("5b8e3e"), Color("2a6f97"), Color("7b4b94"), Color("e07a9b"), Color("fbf3e2")]


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## Hasil tetap di layar saat kamera mulai mengikuti pion.
func dice_result(d1: int, d2: int, pace: float) -> void:
	var card := Ui.card(48, 24)
	card.mouse_filter = MOUSE_FILTER_IGNORE
	var row := Ui.row(18)
	card.add_child(row)
	row.add_child(DiceIcon.new(d1))
	if d2 > 0:
		row.add_child(DiceIcon.new(d2))
	var summary := Ui.col(0)
	summary.size_flags_vertical = SIZE_SHRINK_CENTER
	var caption := "Dadu pecah!" if d2 == 0 else ("Kembar!" if d1 == d2 else "Total")
	summary.add_child(Ui.centered(Ui.label(caption, 38, Ui.INK, 700)))
	summary.add_child(Ui.centered(Ui.label(str(d1 + d2), 84, Ui.BLUE, 700)))
	row.add_child(summary)
	add_child(card)
	card.reset_size()
	var anchor := Vector2(0.24, 0.30) if Ui.wide(self) else Vector2(0.5, 0.25)
	card.anchor_left = anchor.x
	card.anchor_right = anchor.x
	card.anchor_top = anchor.y
	card.anchor_bottom = anchor.y
	card.pivot_offset = card.size / 2
	card.position = size * anchor - card.pivot_offset
	card.scale = Vector2.ONE * 0.82
	card.modulate.a = 0.0
	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.85, pace))
	tw.tween_property(card, "modulate:a", 0.0, 0.18)
	tw.tween_callback(card.queue_free)


## Cap karet miring yang mendarat di titik layar at.
func stamp(text: String, at: Vector2, color: Color, hold: float) -> void:
	var p := PanelContainer.new()
	var box := Ui.box(Color(Ui.PAPER, 0.94), 18, 18, 9, color)
	box.content_margin_left = 34
	box.content_margin_right = 34
	p.add_theme_stylebox_override("panel", box)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(Ui.label(text, 74, color, 700))
	add_child(p)
	p.reset_size()
	var room := size - p.size - Vector2(40, 0)
	p.position = Vector2(clampf(at.x - p.size.x / 2, 40, maxf(40, room.x)), clampf(at.y - p.size.y, 330, maxf(330, room.y - 560)))
	p.pivot_offset = p.size / 2
	p.rotation = -0.14
	p.scale = Vector2.ONE * 1.9
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(p, "modulate:a", 0.0, 0.25)
	tw.tween_callback(p.queue_free)


## Satu gambar 3D bergerak dipakai bersama oleh seluruh koin dalam transaksi.
func _prop(host: Node, id: String, pixels: int, spin: float) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i.ONE * pixels
	vp.own_world_3d = true
	vp.transparent_bg = true
	host.add_child(vp)
	var item := MeshInstance3D.new()
	item.mesh = Models.scenery(id)
	vp.add_child(item)
	var box := item.mesh.get_aabb()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = box.get_longest_axis_size() * 1.14
	vp.add_child(cam)
	var center := Vector3.UP * box.get_center().y
	cam.look_at_from_position(center + Vector3(0, 1.8, 8), center)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.72
	cam.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -32, 0)
	vp.add_child(sun)
	item.create_tween().set_loops().tween_property(item, "rotation:y", TAU, spin).from(0.0)
	return vp


func coins(from: Vector2, to: Vector2, count: int, time: float, bonus: bool) -> void:
	var batch := Node2D.new()
	add_child(batch)
	var coin := _prop(batch, "koin_nusantara", 80, time * 0.84)
	if bonus:
		var bag := Sprite2D.new()
		batch.add_child(bag)
		bag.texture = _prop(batch, "kantong_bonus", 164, time * 5.0).get_texture()
		bag.position = (from + Vector2.UP * 158).clamp(Vector2.ONE * 86, size - Vector2.ONE * 86)
		from = bag.position
		var pop := bag.create_tween()
		pop.tween_property(bag, "scale", Vector2.ONE, time * 0.38).from(Vector2.ZERO).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_interval(time * 0.62)
		pop.tween_property(bag, "modulate:a", 0.0, time * 0.4)
	for k in count:
		var c := Sprite2D.new()
		c.texture = coin.get_texture()
		c.scale = Vector2.ONE * 0.75
		c.visible = false
		batch.add_child(c)
		var bend := (from + to) / 2 + Vector2(randf_range(-116, 116), randf_range(-264, -108))
		if maxf(from.y, to.y) < 300:
			bend.y = maxf(from.y, to.y) + randf_range(235, 395)
		var tw := c.create_tween()
		tw.tween_interval((k * 0.085 + (0.28 if bonus else 0.0)) * time)
		tw.tween_callback(c.show)
		tw.tween_method(func(t: float) -> void:
			c.position = from.lerp(bend, t).lerp(bend.lerp(to, t), t)
			c.rotation = sin(t * PI) * 0.42, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(c.hide)
		if k == count - 1:
			tw.tween_callback(batch.queue_free)


func trophy() -> Control:
	var frame := TextureRect.new()
	frame.custom_minimum_size = Vector2(154, 154)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.texture = _prop(frame, "piala_juara", 224, 6.0).get_texture()
	return frame


func fireworks(duration: float) -> void:
	_tint(Color(0.07, 0.05, 0.18, 0.28), duration - 0.65)
	var spark := GradientTexture2D.new()
	spark.width = 7
	spark.height = 36
	spark.fill_to = Vector2.DOWN
	spark.gradient = Gradient.new()
	spark.gradient.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.WHITE])
	for i in 6:
		var p := CPUParticles2D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 30
		p.texture = spark
		p.particle_flag_align_y = true
		p.lifetime = duration * 0.42
		p.position = size * Vector2(0.22 if i % 2 == 0 else 0.78, [0.37, 0.24, 0.48][i / 2])
		p.spread = 180
		p.initial_velocity_min = 245 / p.lifetime
		p.initial_velocity_max = 315 / p.lifetime
		p.gravity = Vector2.DOWN * 210 / (p.lifetime * p.lifetime)
		p.scale_amount_min = 0.75
		p.scale_amount_max = 1.5
		p.color = [Color("ffde54"), Color("ff8975"), Color("76ebe9")][i % 3]
		add_child(p)
		var tw := p.create_tween()
		tw.tween_interval(duration * i * 0.11)
		tw.tween_callback(p.restart)
		tw.tween_property(p, "modulate:a", 0.0, p.lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(p.queue_free)


## Hujan deras untuk tantangan Banjir.
func rain(time: float) -> void:
	_tint(Color(0.12, 0.22, 0.34, 0.35), time)
	var p := CPUParticles2D.new()
	var drop := GradientTexture2D.new()
	drop.width = 4
	drop.height = 46
	drop.gradient = Gradient.new()
	drop.gradient.colors = PackedColorArray([Color(0.85, 0.93, 1.0, 0.75), Color(0.85, 0.93, 1.0, 0.75)])
	p.texture = drop
	p.amount = 160
	p.lifetime = 1.0
	p.preprocess = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x * 0.7, 40)
	p.position = Vector2(size.x / 2, -60)
	p.direction = Vector2(-0.12, 1)
	p.spread = 0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = size.y * 1.1
	p.initial_velocity_max = size.y * 1.6
	p.angle_min = 7
	p.angle_max = 7
	_behind(p)
	var tw := p.create_tween()
	tw.tween_interval(time)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


## Layar meredup untuk tantangan Mati Lampu.
func blackout(time: float) -> void:
	_tint(Color(0.04, 0.05, 0.14, 0.6), time)


## Cuaca berada di atas papan tetapi di bawah kartu dan tombol.
func _behind(n: CanvasItem) -> void:
	get_parent().add_child(n)
	get_parent().move_child(n, 0)


func _tint(color: Color, time: float) -> void:
	var c := ColorRect.new()
	c.color = color
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.modulate.a = 0.0
	_behind(c)
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 1.0, 0.25)
	tw.tween_interval(time)
	tw.tween_property(c, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)


func reveal(panel: Control) -> void:
	panel.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.05, 0.88)
	panel.rotation = -0.045
	var tw := panel.create_tween().set_parallel()
	tw.tween_property(panel, "modulate:a", 1.0, 0.10)
	tw.tween_property(panel, "rotation", 0.0, 0.24)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func card_badge(protection: bool) -> void:
	var badge := Ui.badge("shield-check" if protection else "gift", 164, Ui.GREEN if protection else Ui.BLUE, Color.WHITE)
	add_child(badge)
	badge.reset_size()
	badge.pivot_offset = badge.size / 2
	badge.position = size * Vector2(0.5, 0.38) - badge.pivot_offset
	badge.scale = Vector2.ONE * 0.3
	var tw := badge.create_tween()
	tw.tween_property(badge, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.38)
	tw.tween_property(badge, "modulate:a", 0.0, 0.24)
	tw.parallel().tween_property(badge, "position:y", badge.position.y - 65, 0.24)
	tw.tween_callback(badge.queue_free)


func gust() -> void:
	for i in 24:
		var leaf := ColorRect.new()
		leaf.color = COLORS[i % COLORS.size()]
		leaf.size = Vector2(25, 12)
		leaf.mouse_filter = MOUSE_FILTER_IGNORE
		leaf.position = Vector2(-50, randf_range(size.y * 0.2, size.y * 0.8))
		_behind(leaf)
		var tw := leaf.create_tween()
		tw.tween_interval(i * 0.065)
		tw.tween_property(leaf, "position", leaf.position + Vector2(size.x + 120, -240), 0.85)
		tw.parallel().tween_property(leaf, "rotation", TAU * 2, 0.85)
		tw.tween_callback(leaf.queue_free)


func embers() -> void:
	_tint(Color(0.85, 0.21, 0.06, 0.23), 2.1)
	var p := CPUParticles2D.new()
	p.amount = 90
	p.color = Ui.ORANGE
	p.scale_amount_min = 5
	p.scale_amount_max = 14
	p.lifetime = 1.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x / 2, 20)
	p.position = Vector2(size.x / 2, size.y)
	p.direction = Vector2.UP
	p.gravity = Vector2(0, -180)
	p.initial_velocity_min = size.y * 0.3
	p.initial_velocity_max = size.y * 0.6
	_behind(p)
	var tw := p.create_tween()
	tw.tween_interval(1.3)
	tw.tween_callback(p.set_emitting.bind(false))
	tw.tween_interval(p.lifetime)
	tw.tween_callback(p.queue_free)


func confetti(duration := 6.0) -> void:
	for color in COLORS:
		var p := CPUParticles2D.new()
		p.amount = 22
		p.lifetime = 5.0
		p.preprocess = 0.4
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(size.x / 2, 20)
		p.position = Vector2(size.x / 2, -40)
		p.direction = Vector2.DOWN
		p.spread = 25
		p.gravity = Vector2(0, 160)
		p.initial_velocity_min = 90
		p.initial_velocity_max = 260
		p.angle_max = 360
		p.angular_velocity_min = -220
		p.angular_velocity_max = 220
		p.scale_amount_min = 12
		p.scale_amount_max = 24
		p.color = color
		add_child(p)
		var tw := p.create_tween()
		tw.tween_interval(duration)
		tw.tween_callback(p.set_emitting.bind(false))
		tw.tween_property(p, "modulate:a", 0.0, 0.7)
		tw.tween_callback(p.queue_free)
