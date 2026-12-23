extends RefCounted
## Gemeinsames Aussehen von Hauptmenü und Werkstatt (Etappen 38 und 40)

const Stats = preload("res://stats.gd")
const GELB := Color(1.0, 0.78, 0.15)
const DUNKEL := Color(0.055, 0.065, 0.085, 0.86)
const FELD := Color(0.13, 0.15, 0.19, 0.92)
const HELL := Color(0.93, 0.94, 0.96)
const GRAU := Color(0.68, 0.72, 0.78)
const KL_FARBE := {"S": Color(1.0, 0.35, 0.3), "A": Color(1.0, 0.62, 0.2), "B": Color(0.98, 0.85, 0.25), "C": Color(0.4, 0.85, 0.45), "D": Color(0.4, 0.7, 1.0)}


static func sb(bg: Color, border := Color(0, 0, 0, 0), bw := 0, rad := 8, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(rad)
	s.set_content_margin_all(pad)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s


static func place(c: Control, a: Array, o: Array) -> void:
	c.anchor_left = a[0]
	c.anchor_top = a[1]
	c.anchor_right = a[2]
	c.anchor_bottom = a[3]
	c.offset_left = o[0]
	c.offset_top = o[1]
	c.offset_right = o[2]
	c.offset_bottom = o[3]


## Knopf. art: 0 normal, 1 hervorgehoben (gelb), 2 ausgewählt (gelber Rand)
static func button(text: String, cb: Callable, art := 0, fs := 17) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", fs)
	style(b, art)
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func style(b: Button, art: int) -> void:
	var bg: Color = [FELD, GELB, Color(0.24, 0.21, 0.1, 0.95)][art]
	var fg: Color = [HELL, Color(0.08, 0.07, 0.03), GELB][art]
	b.add_theme_stylebox_override("normal", sb(bg, GELB, 2 if art == 2 else 0, 6, 8))
	b.add_theme_stylebox_override("hover", sb(bg.lightened(0.12), GELB, 2 if art == 2 else 1, 6, 8))
	b.add_theme_stylebox_override("pressed", sb(bg.darkened(0.15), GELB, 2, 6, 8))
	b.add_theme_stylebox_override("disabled", sb(Color(bg.r, bg.g, bg.b, 0.45), Color(0, 0, 0, 0), 0, 6, 8))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	if art == 1:
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	b.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.45))


static func label(text: String, fs := 16, col := HELL, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if col.get_luminance() < 0.3:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(bg := DUNKEL) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, Color(0, 0, 0, 0), 0, 10, 14))
	return p


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


static func money(v: float) -> String:
	var s := str(absi(int(v)))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if v <= -1.0 else "") + s + out


## Werte-Balken zeichnen: now gegen ref (gleiche Reihenfolge wie Stats.LIST), n Zeilen in cols Spalten
static func draw_stats(c: Control, ref: Array, now: Array, n: int, cols: int) -> void:
	var f: Font = ThemeDB.fallback_font
	var rows: int = ceili(float(n) / cols)
	var gap := 18.0
	var cw: float = (c.size.x - gap * (cols - 1)) / cols
	for i in range(n):
		var x0: float = (cw + gap) * float(i % cols)
		var y0: float = 33.0 * float(i / cols)
		var st: Array = Stats.LIST[i]
		var a: float = float(ref[i]["bar"])
		var b: float = float(now[i]["bar"])
		var col := HELL
		var dif: int = int(now[i]["show"]) - int(ref[i]["show"])
		if dif != 0:
			col = Stats.GOOD if (dif > 0) == bool(st[2]) else Stats.BAD
		c.draw_string(f, Vector2(x0, y0 + 13), st[1], HORIZONTAL_ALIGNMENT_LEFT, cw, 13, GRAU)
		c.draw_string(f, Vector2(x0, y0 + 13), money(float(now[i]["show"])) + str(st[3]), HORIZONTAL_ALIGNMENT_RIGHT, cw, 14, col)
		c.draw_rect(Rect2(x0, y0 + 18, cw, 5), Color(1, 1, 1, 0.13))
		c.draw_rect(Rect2(x0, y0 + 18, cw * minf(a, b) / 100.0, 5), Color(0.88, 0.9, 0.93))
		if dif != 0:
			c.draw_rect(Rect2(x0 + cw * minf(a, b) / 100.0, y0 + 18, maxf(2.0, cw * absf(b - a) / 100.0), 5), col)


static func stats_height(n: int, cols: int) -> float:
	return 33.0 * ceilf(float(n) / cols)
