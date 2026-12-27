class_name Kit
## Buttons, labels and dialogs that share one look.

const AMBER := Color("#ffc22e")
const PALE := Color("#c9ced6")
static var _theme: Theme


static func bold() -> Font:
	return load("res://assets/fonts/ChakraPetch-Bold.ttf")


static func medium() -> Font:
	return load("res://assets/fonts/ChakraPetch-Medium.ttf")


static func flat(bg: Color, edge: Color, side := 16.0, ends := 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(3)
	s.content_margin_left = side
	s.content_margin_right = side
	s.content_margin_top = ends
	s.content_margin_bottom = ends
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = medium()
	t.default_font_size = 20
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, flat(Color(0.07, 0.08, 0.1, 0.92), Color(0.36, 0.39, 0.44)))
		t.set_stylebox("hover", type, flat(Color(0.14, 0.16, 0.19, 0.95), AMBER))
		t.set_stylebox("pressed", type, flat(Color(0.2, 0.22, 0.26, 0.95), AMBER))
		t.set_stylebox("disabled", type, flat(Color(0.05, 0.055, 0.065, 0.8), Color(0.2, 0.22, 0.25)))
		t.set_stylebox("focus", type, flat(Color(0, 0, 0, 0), AMBER))
		t.set_color("font_disabled_color", type, Color(0.5, 0.53, 0.58))
	t.set_stylebox("panel", "PopupMenu", flat(Color(0.06, 0.07, 0.09), Color(0.36, 0.39, 0.44)))
	t.set_stylebox("panel", "PanelContainer", flat(Color(0.045, 0.052, 0.066, 0.96), Color(0.34, 0.37, 0.42), 20, 18))
	t.set_stylebox("panel", "TooltipPanel", flat(Color(0.03, 0.035, 0.045, 0.97), Color(0.36, 0.39, 0.44), 10, 6))
	t.set_stylebox("background", "ProgressBar", flat(Color(0, 0, 0, 0.8), Color(0, 0, 0), 0, 0))
	t.set_stylebox("fill", "ProgressBar", flat(Color("#6fdc4c"), Color(0, 0, 0), 0, 0))
	_theme = t
	return t


## A column down the left of the screen, over a dark fade.
static func side(parent: Node, x: float, width: float) -> VBoxContainer:
	var holder := Control.new()
	holder.theme = theme()
	parent.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := Gradient.new()
	fade.set_color(0, Color(0.01, 0.012, 0.02, 0.94))
	fade.set_color(1, Color(0.01, 0.012, 0.02, 0.0))
	fade.set_offset(0, 0.45)
	var shade := TextureRect.new()
	shade.texture = GradientTexture2D.new()
	(shade.texture as GradientTexture2D).gradient = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = width * 1.75
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size.x = width
	holder.add_child(col)
	col.anchor_top = 0.5
	col.anchor_bottom = 0.5
	col.offset_left = x
	col.offset_right = x + width
	col.offset_top = 0
	col.offset_bottom = 0
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.set_meta("root", holder)
	return col


## A panel in the middle, with the rest of the screen dimmed.
static func dialog(parent: Node, width: float) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.theme = theme()
	dim.color = Color(0, 0, 0, 0.6)
	parent.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	dim.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	middle.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size.x = width
	panel.add_child(col)
	col.set_meta("root", dim)
	return col


static func close(col: Control) -> void:
	if is_instance_valid(col):
		(col.get_meta("root") as Node).queue_free()


static func heading(col: Node, text: String, size := 40) -> Label:
	var l := label(col, text, size, Color.WHITE)
	l.add_theme_font_override("font", bold())
	return l


static func label(col: Node, text: String, size := 20, color := Color("#d5d9df")) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	col.add_child(l)
	return l


static func row(col: Node, gap := 10) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	col.add_child(r)
	return r


## main marks the button people most likely want.
static func button(col: Node, text: String, action: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 46
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		Sfx.play("ui")
		action.call())
	if main:
		b.add_theme_stylebox_override("normal", flat(Color("#f2b01e"), Color("#ffdc7c")))
		b.add_theme_stylebox_override("hover", flat(Color("#ffc64a"), Color("#ffdc7c")))
		b.add_theme_stylebox_override("pressed", flat(Color("#ffc64a"), Color("#ffdc7c")))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color("#1a1300"))
	col.add_child(b)
	return b


static func choice(col: Node, text: String, items: Array, now: int, changed: Callable) -> void:
	var r := row(col)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = 160
	r.add_child(l)
	var o := OptionButton.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i: String in items:
		o.add_item(i)
	o.select(now)
	o.item_selected.connect(func(i: int) -> void:
		Sfx.play("ui")
		changed.call(i))
	r.add_child(o)


static func sound_buttons(col: Node) -> void:
	var r := row(col)
	for id: String in ["music", "sound"]:
		var b := button(r, "", func() -> void: pass)
		var show := func() -> void: b.text = "%s: %s" % [id.capitalize(), "on" if Settings.get(id) else "off"]
		show.call()
		b.pressed.connect(func() -> void:
			Settings.set(id, not Settings.get(id))
			Settings.save()
			show.call())


static func picture(col: Node, texture: Texture2D, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	return t
