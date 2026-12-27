class_name MapView
extends Control
## Draws the continent and its markers, and turns clicks into countries.

signal picked(country: int) ## -1 for the sea.
signal cancelled

const PLAIN := 0
const CHOSEN := 1
const ATTACK := 2
const MOVE := 3
const HOVER := 4

var campaign: Campaign
var selected := -1
var aims := {} ## Where the chosen machines could go: country to "attack" or "move".
var margin := Rect2(0, 72, 372, 0) ## Space other panels cover: top as y, right as width.
var zoom := 1.0
var origin := Vector2.ZERO
var hovered := -1
var ground := ColorRect.new()
var marks := Control.new()
var _shade := ShaderMaterial.new()
var _info: ImageTexture
var _press := Vector2.INF
var _dragged := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip_contents = true
	for c: Control in [ground, marks]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	marks.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	marks.draw.connect(_draw_marks)
	_shade.shader = load("res://shaders/map.gdshader")
	_shade.set_shader_parameter("ids", ImageTexture.create_from_image(campaign.map.id_image))
	_shade.set_shader_parameter("land", ImageTexture.create_from_image(campaign.map.land_image))
	_shade.set_shader_parameter("noise", Mats.picture("noise"))
	for id: String in ["snow", "grass", "sand", "rock"]:
		_shade.set_shader_parameter(id, Mats.picture(id + "_albedo"))
	ground.material = _shade
	resized.connect(_fit)
	mouse_exited.connect(func() -> void: _hover(-1))
	_fit()
	refresh()


func _open() -> Rect2:
	return Rect2(0, margin.position.y, size.x - margin.size.x, size.y - margin.position.y)


func _least() -> float:
	var open := _open()
	return minf(open.size.x / WorldMap.SIZE.x, open.size.y / WorldMap.SIZE.y)


func _fit() -> void:
	zoom = _least() * 1.06
	origin = _open().get_center() - WorldMap.SIZE * zoom * 0.5
	_moved()


func _moved() -> void:
	# keep some of the continent in view
	var open := _open()
	var span := WorldMap.SIZE * zoom
	for axis in 2:
		var middle := open.get_center()[axis]
		origin[axis] = clampf(origin[axis], minf(open.end[axis] - span[axis], middle - span[axis] * 0.5), maxf(open.position[axis], middle - span[axis] * 0.5))
	_shade.set_shader_parameter("offset", origin)
	_shade.set_shader_parameter("zoom", zoom)
	_shade.set_shader_parameter("view_size", size)
	marks.queue_redraw()


func to_screen(p: Vector2) -> Vector2:
	return origin + p * zoom


## Call after anything on the map changes.
func refresh() -> void:
	var img := Image.create(256, 2, false, Image.FORMAT_RGBA8)
	for c in campaign.map.countries:
		var owner: int = campaign.lands[c.index].owner
		var tint: Color = GameData.empire(owner).color
		img.set_pixel(c.index, 0, Color(tint, 1.0 if owner >= 0 else 0.0))
		var mark := PLAIN
		if c.index == selected:
			mark = CHOSEN
		elif aims.has(c.index):
			mark = ATTACK if aims[c.index] == "attack" else MOVE
		elif c.index == hovered:
			mark = HOVER
		img.set_pixel(c.index, 1, Color8(c.terrain, 255 if campaign.sees(c.index) else 0, mark, 255))
	if _info == null:
		_info = ImageTexture.create_from_image(img)
		_shade.set_shader_parameter("info", _info)
	else:
		_info.update(img)
	marks.queue_redraw()


func _hover(c: int) -> void:
	if c == hovered:
		return
	hovered = c
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if c >= 0 else CURSOR_ARROW
	refresh()


func zoom_at(factor: float, at: Vector2) -> void:
	var next := clampf(zoom * factor, _least() * 0.95, 4.0)
	origin = at - (at - origin) * next / zoom
	zoom = next
	_moved()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var e := event as InputEventMouseButton
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(1.12, e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(1 / 1.12, e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			cancelled.emit()
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			if e.pressed:
				_press = e.position
				_dragged = false
			else:
				if not _dragged and _press != Vector2.INF and e.button_index == MOUSE_BUTTON_LEFT:
					picked.emit(campaign.map.country_at((e.position - origin) / zoom))
				_press = Vector2.INF
		accept_event()
	elif event is InputEventMouseMotion:
		var e := event as InputEventMouseMotion
		if _press != Vector2.INF:
			if _dragged or e.position.distance_to(_press) > 7.0:
				_dragged = true
				origin += e.relative
				_moved()
		else:
			_hover(campaign.map.country_at((e.position - origin) / zoom))


# ----- markers -----

func _draw_marks() -> void:
	for ends in campaign.map.bridges:
		var a := to_screen(ends[0])
		var b := to_screen(ends[1])
		marks.draw_line(a, b, Color("#07090c"), 9 * zoom, true)
		marks.draw_line(a, b, Color("#5b616a"), 6.2 * zoom, true)
		marks.draw_dashed_line(a, b, Color("#c8a040"), maxf(1.0, 0.8 * zoom), 4 * zoom)
	_draw_orders()
	var z := clampf(zoom * 0.9, 0.72, 1.5)
	for c in campaign.map.countries:
		var at := to_screen(c.pos)
		if not Rect2(-80, -80, size.x + 160, size.y + 160).has_point(at):
			continue
		var l: Dictionary = campaign.lands[c.index]
		var seen := campaign.sees(c.index)
		var tint: Color = GameData.empire(l.owner).color
		var icons: Array[String] = []
		if l.capitol:
			icons.append("capitol")
		if seen and not l.bays.is_empty():
			icons.append("factory")
		if seen and l.fort > 0:
			icons.append("fort")
		var units: Array = l.units if seen else []
		var unknown: bool = not seen and l.owner >= 0
		var up := 15.0 if not units.is_empty() or unknown else 0.0
		for i in icons.size():
			_icon(icons[i], at + Vector2((i - (icons.size() - 1) * 0.5) * 25, -up) * z, z, tint, l.fort)
		if not units.is_empty():
			_army(at + Vector2(0, 13 if icons.size() else 0) * z, z, units, l.owner, tint)
		elif unknown:
			_words("?", at + Vector2(0, 16 if icons.size() else 6) * z, int(20 * z), tint)
		if zoom > 1.35 or c.index == selected or c.index == hovered:
			_words(c.name, at + Vector2(0, 46 if not units.is_empty() else 28) * z, int(15 * z), Color.WHITE)


func _words(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var from := at - Vector2(100, 0)
	marks.draw_string_outline(Kit.bold(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 200, font_size, 6, Color(0, 0, 0, 0.9))
	marks.draw_string(Kit.bold(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 200, font_size, color)


## The army's strongest machine beside a count.
func _army(at: Vector2, z: float, units: Array, owner: int, tint: Color) -> void:
	var best: int = units.map(func(u: Dictionary) -> int: return u.kind).max()
	var face := Portraits.of(best, owner)
	var r := Rect2(at - Vector2(27, 15) * z, Vector2(54, 30) * z)
	marks.draw_rect(r.grow(2 * z), Color(0, 0, 0, 0.75))
	marks.draw_rect(r, Color(0.055, 0.062, 0.078))
	marks.draw_rect(Rect2(r.position, Vector2(r.size.x, 3 * z)), tint)
	if face:
		marks.draw_texture_rect(face, Rect2(r.position + Vector2(-3, -6) * z, Vector2(37, 37) * z), false)
	marks.draw_string(Kit.bold(), r.position + Vector2(31, 23) * z, str(units.size()), HORIZONTAL_ALIGNMENT_CENTER, 21 * z, int(18 * z), Kit.AMBER)


func _icon(kind: String, at: Vector2, z: float, tint: Color, fort: int) -> void:
	var pts := PackedVector2Array()
	var fill := Color("#dfe3e8")
	match kind:
		"capitol":
			for i in 10:
				pts.append(Vector2.from_angle(i * PI / 5 - PI / 2) * (4.8 if i % 2 else 11.0))
			fill = Color("#ffd23c")
		"factory":
			pts = PackedVector2Array([Vector2(-9, 8), Vector2(-9, -3), Vector2(-4, 0), Vector2(-4, -3), Vector2(1, 0), Vector2(1, -9), Vector2(8, -9), Vector2(8, 8)])
		"fort":
			pts = PackedVector2Array([Vector2(-9, -9), Vector2(9, -9), Vector2(9, 1), Vector2(6, 7), Vector2(0, 11), Vector2(-6, 7), Vector2(-9, 1)])
			fill = tint.lightened(0.15)
	for i in pts.size():
		pts[i] = pts[i] * z + at
	marks.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	marks.draw_polyline(pts, Color("#0a0c10"), 2.4 * z, true)
	if kind == "fort":
		marks.draw_string(Kit.bold(), at + Vector2(-10, 5) * z, str(fort), HORIZONTAL_ALIGNMENT_CENTER, 20 * z, int(14 * z), Color("#0a0c10"))


func _draw_orders() -> void:
	for i in campaign.size:
		if campaign.lands[i].owner != campaign.me:
			continue
		var going := {}
		for u: Dictionary in campaign.lands[i].units:
			if u.order >= 0:
				going[u.order] = int(going.get(u.order, 0)) + 1
		for to: int in going:
			var a := to_screen(campaign.map.countries[i].pos)
			var b := to_screen(campaign.map.countries[to].pos)
			var d := (b - a).normalized()
			var n := d.orthogonal()
			a += d * 24
			b -= d * 24
			var pts := PackedVector2Array([a - n * 3, b - d * 17 - n * 6, b - d * 19 - n * 15, b, b - d * 19 + n * 15, b - d * 17 + n * 6, a + n * 3])
			marks.draw_colored_polygon(pts, Color("#ffb52a"))
			pts.append(pts[0])
			marks.draw_polyline(pts, Color("#1a0d00"), 2.0, true)
			_words(str(going[to]), a.lerp(b, 0.45) + Vector2(0, 6), 17, Color.WHITE)
