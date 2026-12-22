extends PanelContainer
## F2 tuning menu. Built from the list in tuning.gd.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const C = preload("controls.gd")
const V = preload("views.gd")
var g
var pause_game := true
var rows := {}
var status: Label
var style_b: Button
var view_b: Button
var mode_b: Button
var quiet := false

func _ready() -> void:
	visible = false
	theme = _look()
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -640
	offset_right = -16
	offset_top = 16
	offset_bottom = -16
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.04, 0.15, 0.95)
	sb.border_color = K.TEAL
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.add_child(_label("TUNING   (F2 to close)", 26, K.TEAL))
	var top := HBoxContainer.new()
	v.add_child(top)
	top.add_child(_button("Copy settings", _copy, true))
	top.add_child(_button("Paste settings", _paste))
	top.add_child(_button("Reset all", _reset))
	status = _label("Settings save by themselves.", 17, Color("c9bfe6"))
	v.add_child(status)
	var pick := HFlowContainer.new()
	v.add_child(pick)
	style_b = _button("", func(): g.next_controls())
	view_b = _button("", func(): g.next_view())
	pick.add_child(style_b)
	pick.add_child(view_b)
	mode_b = _button("", func(): g.set_mode(1 - int(T.opts.mode)))
	pick.add_child(mode_b)
	var tog := HFlowContainer.new()
	v.add_child(tog)
	tog.add_child(_check("Pause while open", true, func(on): pause_game = on))
	tog.add_child(_check("No raiders", false, func(on):
		g.peaceful = on
		if on:
			for r in g.raiders:
				r.dead = true
				r.queue_free()
			for r in g.rockets:
				r.queue_free()
			g.raiders.clear()
			g.packs.clear()
			g.boss = null
			g.rockets.clear()
			g.player.let_go(false)))
	tog.add_child(_check("Can't lose", false, func(on): g.invincible = on))
	tog.add_child(_check("Show FPS", false, func(on): g.hud.count_fps = on))
	tog.add_child(_button("Open tunnel now", func(): g.open_tunnel()))
	tog.add_child(_button("Rebuild arena", func(): g.new_game(g.zone)))
	tog.add_child(_button("Next level", func(): g.skip_to(g.zone + 1)))
	for i in g.Levels.LEVELS.size():
		var lv: Dictionary = g.Levels.LEVELS[i]
		if lv.has("boss"):
			tog.add_child(_button("Fight " + {"charlie": "Charlie", "twins": "the Twins", "mother": "Mother", "gemma": "Gemma", "juggernaut": "the last boss"}[lv.boss], func(): g.skip_to(i + 1)))
	tog.add_child(_button("Watch the intro", func():
		visible = false
		g.skip_to(1)
		g.intro.start()))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(list)
	for grp in T.GROUPS:
		var head := _label(grp[0], 20, K.PINK)
		head.custom_minimum_size.y = 38
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		list.add_child(head)
		for d in grp[1]:
			_row(list, d)
	paint_style()

## The game's own lettering, and sliders in Luke's colours.
func _look() -> Theme:
	var th := Theme.new()
	th.default_font = preload("art/fonts/Kanit-SemiBold.ttf")
	for q in [["slider", Color("2c1a45")], ["grabber_area", K.TEAL.darkened(0.25)], ["grabber_area_highlight", K.TEAL]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = q[1]
		sb.set_corner_radius_all(4)
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		th.set_stylebox(q[0], "HSlider", sb)
	return th

func _label(s: String, px: int, c := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l

func _button(s: String, f: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = s
	b.focus_mode = FOCUS_NONE # so Space and WASD always go to the game
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(f)
	b.add_theme_stylebox_override("normal", _box(Color("3a2352")))
	b.add_theme_stylebox_override("hover", _box(Color("553577")))
	b.add_theme_stylebox_override("pressed", _box(Color("553577")))
	if main:
		var sb := _box(K.TEAL)
		var hov := _box(Color("9dfff5"))
		for st in ["normal", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_stylebox_override("hover", hov)
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color("170c2b"))
	return b

func _box(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(8)
	return sb

func _check(s: String, on: bool, f: Callable) -> Button:
	var b := _button(s, func(): pass)
	b.toggle_mode = true
	b.button_pressed = on
	b.text = s + (": on" if on else ": off")
	b.add_theme_stylebox_override("pressed", _box(Color("a01f63")))
	b.add_theme_stylebox_override("hover_pressed", _box(Color("c02c78")))
	b.toggled.connect(func(x: bool):
		b.text = s + (": on" if x else ": off")
		f.call(x))
	return b

func _row(list: Node, d: Array) -> void:
	var k: String = d[0]
	var h := HBoxContainer.new()
	h.tooltip_text = d[6]
	list.add_child(h)
	var name_l := _label(d[1], 18)
	name_l.custom_minimum_size.x = 215
	name_l.mouse_filter = MOUSE_FILTER_PASS
	h.add_child(name_l)
	var s := HSlider.new()
	s.min_value = d[2]
	s.max_value = d[3]
	s.step = d[4]
	s.value = T.v[k]
	s.focus_mode = FOCUS_NONE
	s.scrollable = false # the wheel should scroll the list, not change values
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.mouse_filter = MOUSE_FILTER_PASS
	h.add_child(s)
	var num := _label("", 18)
	num.custom_minimum_size.x = 58
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(num)
	var undo := _button("Reset", func(): s.value = d[5])
	undo.add_theme_font_size_override("font_size", 14)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := _box(Color("3a2352"))
		sb.set_content_margin_all(2)
		undo.add_theme_stylebox_override(st, sb)
	undo.custom_minimum_size.x = 60
	h.add_child(undo)
	rows[k] = {"s": s, "num": num, "undo": undo, "name": name_l}
	s.value_changed.connect(func(x: float):
		T.v[k] = x
		if k == "kill_target":
			g.need = g.target()
		_paint(k)
		if not quiet:
			T.save())
	_paint(k)

func _paint(k: String) -> void:
	var r: Dictionary = rows[k]
	var c := T.is_changed(k)
	r.num.text = String.num(T.v[k], 2)
	r.num.add_theme_color_override("font_color", K.GOLD if c else Color.WHITE)
	r.name.add_theme_color_override("font_color", K.GOLD if c else Color.WHITE)
	r.undo.modulate.a = 1.0 if c else 0.0
	r.undo.disabled = not c

func paint_style() -> void:
	style_b.text = "F3  Controls: " + C.NAMES[T.opts.controls]
	view_b.text = "F4  View: " + V.NAMES[T.opts.view]
	mode_b.text = "Mode: " + ["EASY", "NORMAL"][T.opts.mode]

func refresh() -> void:
	paint_style()
	quiet = true
	for k in rows:
		rows[k].s.set_value_no_signal(T.v[k])
		_paint(k)
	g.need = g.target()
	quiet = false

func toggle() -> void:
	visible = not visible

func _copy() -> void:
	DisplayServer.clipboard_set(T.to_text())
	status.text = "Copied. Paste it into the chat to share it."

func _paste() -> void:
	var n := T.from_text(DisplayServer.clipboard_get())
	g.apply_style()
	refresh()
	T.save()
	status.text = "Loaded %d settings." % n if n > 0 else "No settings found in the clipboard."

func _reset() -> void:
	T.reset()
	refresh()
	status.text = "Everything is back to the original values."
