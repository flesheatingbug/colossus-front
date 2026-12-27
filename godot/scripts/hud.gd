class_name Hud
extends Control
## Armour, heat, radar, orders and messages over the battle.

var battle: Battle
var text := ""
var text_time := 0.0
var bold: Font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
var medium: Font = load("res://assets/fonts/ChakraPetch-Medium.ttf")
var vignette := TextureRect.new()
var red := TextureRect.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for pair: Array in [[vignette, Color(0, 0, 0, 0.62)], [red, Color(0.6, 0.02, 0.0, 0.55)]]:
		var r: TextureRect = pair[0]
		var g := Gradient.new()
		g.set_color(0, Color(pair[1], 0.0))
		g.set_color(1, pair[1])
		g.set_offset(0, 0.55)
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.08, 1.0)
		r.texture = t
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = MOUSE_FILTER_IGNORE
		r.show_behind_parent = true
		add_child(r)
		r.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	battle.message.connect(func(t: String, s: float) -> void:
		text = t
		text_time = s)


func _process(delta: float) -> void:
	text_time -= delta
	var low := battle.me.armour / battle.me.armour_full < 0.25 and battle.me.alive
	red.modulate.a = clampf(battle.pain + ((0.28 + 0.14 * sin(Time.get_ticks_msec() * 0.007)) if low else 0.0), 0.0, 1.0)
	queue_redraw()


func _panel(r: Rect2) -> void:
	draw_rect(r, Color(0.03, 0.035, 0.045, 0.82))
	draw_rect(r, Color(0.42, 0.45, 0.5, 0.7), false, 1.5)


func _bar(at: Vector2, w: float, k: float, c: Color) -> void:
	draw_rect(Rect2(at, Vector2(w, 11)), Color(0, 0, 0, 0.9))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2((w - 2) * clampf(k, 0, 1), 9)), c)


func _draw() -> void:
	var m := battle.me
	var amber := Color("#ffc22e")
	var pale := Color("#c9ced6")
	_panel(Rect2(22, 22, 306, 148))
	draw_string(bold, Vector2(38, 52), m.kind.name + (" (autopilot)" if battle.autopilot else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	draw_string(medium, Vector2(38, 78), "Armour", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, pale)
	var k := m.armour / m.armour_full
	_bar(Vector2(128, 67), 184, k, Color("#6fdc4c") if k > 0.35 else Color("#ff4a2e"))
	var h := m.heat / float(m.kind.heat)
	draw_string(medium, Vector2(38, 102), "Heat", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, pale)
	_bar(Vector2(128, 91), 184, h, amber if h < 0.75 else Color("#ff4a2e"))
	draw_string(medium, Vector2(38, 128), "%s: %d left" % [m.weapon(1).name, m.ammo], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, amber)
	draw_string(medium, Vector2(38, 152), "Shut down, cooling" if m.shut_down else ("Coolant ready" if m.coolant else "Coolant used"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ff6a50") if m.shut_down else pale)
	# clock
	var s := maxi(0, ceili(battle.time_left))
	draw_string(bold, Vector2(0, 50), "%d:%02d" % [s / 60, s % 60], HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color.WHITE)
	draw_string(medium, Vector2(0, 74), "You %d, enemy %d" % [battle.living(0).size(), battle.living(1).size()], HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, pale)
	# radar
	var c := Vector2(size.x - 108, 108)
	draw_circle(c, 86, Color(0.03, 0.035, 0.045, 0.85))
	draw_arc(c, 86, 0, TAU, 64, Color(0.42, 0.45, 0.5, 0.8), 2, true)
	draw_arc(c, 43, 0, TAU, 48, Color(0.3, 0.55, 0.35, 0.35), 1, true)
	draw_line(c - Vector2(86, 0), c + Vector2(86, 0), Color(0.3, 0.55, 0.35, 0.2))
	draw_line(c - Vector2(0, 86), c + Vector2(0, 86), Color(0.3, 0.55, 0.35, 0.2))
	var f := m.forward()
	draw_line(c, c + f * 80, Color(1, 1, 1, 0.25), 1.0, true)
	if battle.base:
		for o: Obstacle in battle.base.turrets + [battle.base.capitol, battle.base.factory]:
			if o and not o.dead:
				var r := 4.0 if o.kind == "turret" else 7.0
				var at := c + ((o.pos - m.pos) * 0.9).limit_length(80)
				draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2), Color("#ffd23c") if o.kind == "capitol" else (Color("#5fae74") if o.team == 0 else Color("#c8452e")))
	for q in battle.mechs:
		var hidden := q.team != 0 and (battle.field.storm > 0.0 or (battle.field.hides_from_radar and q.pos.distance_to(m.pos) > 45.0))
		if q.alive and q != m and not hidden:
			draw_circle(c + ((q.pos - m.pos) * 0.9).limit_length(80), 5, Color("#86f29a") if q.team == 0 else Color("#ff4a2e"))
	draw_circle(c, 5, Color.WHITE)
	# orders
	var names := [["charge", "1 Charge"], ["hold", "2 Hold"], ["escort", "3 Escort"]]
	for i in 3:
		var r := Rect2(size.x * 0.5 - 186 + i * 126, size.y - 60, 120, 38)
		var on: bool = battle.order == names[i][0]
		draw_rect(r, amber if on else Color(0.03, 0.035, 0.045, 0.82))
		draw_rect(r, Color(0.42, 0.45, 0.5, 0.7), false, 1.5)
		draw_string(medium, r.position + Vector2(0, 25), names[i][1], HORIZONTAL_ALIGNMENT_CENTER, 120, 17, Color("#1a1300") if on else Color.WHITE)
	# aiming mark
	if m.alive and not battle.autopilot:
		var p := battle.camera.unproject_position(Vector3(battle.aim_point.x, 1.5, battle.aim_point.y))
		var ready: float = clampf(1.0 - float(m.cooldown[1]) / float(m.weapon(1).cooldown), 0.0, 1.0)
		draw_arc(p, 15, 0, TAU, 32, Color(0, 0, 0, 0.6), 4, true)
		draw_arc(p, 15, -PI / 2, -PI / 2 + TAU * ready, 32, amber, 2, true)
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(p + d * 8, p + d * 22, amber, 2)
	if text_time > 0.0:
		var a := clampf(text_time * 3.0, 0.0, 1.0)
		draw_string_outline(bold, Vector2(0, size.y * 0.29), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 54, 12, Color(0, 0, 0, a * 0.8))
		draw_string(bold, Vector2(0, size.y * 0.29), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 54, Color(1, 1, 1, a))
