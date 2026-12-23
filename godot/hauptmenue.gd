extends Control
## Hauptmenü (Etappe 40): das eigene Fahrzeug als 3D-Modell, große Felder, Name und Guthaben oben.
## Gleicher Aufbau und gleiches Aussehen wie die Werkstatt (ui_stil.gd).

const Stil = preload("res://ui_stil.gd")
const Showroom = preload("res://showroom.gd")
const Models = preload("res://models.gd")
const Stats = preload("res://stats.gd")
const Skins = preload("res://skins.gd")

var main
var buehne: Control
var name_edit: LineEdit
var info: Label
var geld: Label
var fahrzeug: Label
var badge: Label
var stats: Control


func setup(m) -> void:
	main = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	buehne = Showroom.new()
	add_child(buehne)
	buehne.shift = Vector2(0.14, 0.02)
	var schatten := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.03, 0.04, 0.055, 0.92))
	gr.set_color(1, Color(0.03, 0.04, 0.055, 0.0))
	gt.gradient = gr
	schatten.texture = gt
	schatten.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	schatten.stretch_mode = TextureRect.STRETCH_SCALE
	schatten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Stil.place(schatten, [0, 0, 0, 1], [0, 0, 720, 0])
	add_child(schatten)
	var t: Label = Stil.label("BUS SIMULATOR", 44, Stil.GELB)
	_add(t, [0, 0, 0, 0], [44, 34, 640, 92])
	_add(Stil.label("DRESDEN", 44), [0, 0, 0, 0], [44, 80, 640, 138])
	_add(Stil.label("Freie Fahrt durch die echte Stadt", 16, Stil.GRAU), [0, 0, 0, 0], [46, 140, 640, 164])
	# Name und Guthaben
	_add(Stil.label("Fahrer", 14, Stil.GRAU), [1, 0, 1, 0], [-420, 20, -360, 44])
	name_edit = LineEdit.new()
	name_edit.text = str(main.acc["name"])
	name_edit.max_length = 20
	name_edit.text_changed.connect(func(x: String): main.acc["name"] = x)
	_add(name_edit, [1, 0, 1, 0], [-366, 14, -196, 48])
	geld = Stil.label("", 22, Stil.GELB)
	geld.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_add(geld, [1, 0, 1, 0], [-190, 14, -22, 48])
	# Felder
	_kachel("ALLEIN FAHREN", "Freie Fahrt, Linien, Rennen gegen die KI", main._start_round, [44, 186, 414, 274], 1, 24)
	_kachel("MIT ANDEREN", "Im LAN, bis 12 Spieler", main._start_lan, [44, 284, 414, 356], 0, 21)
	_kachel("FAHRZEUGE", "35 Modelle", main._open_garage.bind(false), [44, 366, 224, 438], 0, 18)
	_kachel("WERKSTATT", "Umbauen, lackieren", main._open_werkstatt, [234, 366, 414, 438], 0, 18)
	_kachel("BESTENLISTEN", "Rennen und Linien", main._open_board, [44, 448, 224, 520], 0, 18)
	_kachel("EINSTELLUNGEN", "Grafik, Verkehr, Ton", main._open_settings.bind(0), [234, 448, 414, 520], 0, 18)
	_kachel("Anleitung", "", main._show_tut, [44, 530, 224, 570], 0, 16)
	_kachel("Beenden", "", main._quit, [234, 530, 414, 570], 0, 16)
	info = Stil.label("", 13, Stil.GRAU, true)
	_add(info, [0, 1, 0, 1], [46, -132, 640, -14])
	info.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# Eigenes Fahrzeug
	var p: PanelContainer = Stil.panel()
	_add(p, [1, 1, 1, 1], [-376, -196, -22, -18])
	var v := VBoxContainer.new()
	p.add_child(v)
	var hb := HBoxContainer.new()
	v.add_child(hb)
	fahrzeug = Stil.label("", 20)
	fahrzeug.clip_text = true
	fahrzeug.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(fahrzeug)
	badge = Stil.label("", 16, Color(0.05, 0.05, 0.06))
	hb.add_child(badge)
	stats = Control.new()
	stats.custom_minimum_size = Vector2(320, Stil.stats_height(Stats.MAIN, 2))
	stats.draw.connect(func():
		var w: Array = Stats.values(int(main.acc["vehicle"]), main.acc["tuning"])
		Stil.draw_stats(stats, w, w, Stats.MAIN, 2))
	v.add_child(stats)
	visibility_changed.connect(_sichtbar)


func _add(c: Control, a: Array, o: Array) -> void:
	Stil.place(c, a, o)
	add_child(c)


func _kachel(titel: String, unter: String, cb: Callable, r: Array, art: int, fs: int) -> void:
	var b: Button = Stil.button("" if unter != "" else titel, cb, art, fs)
	_add(b, [0, 0, 0, 0], r)
	if unter == "":
		return
	var fg: Color = Color(0.08, 0.07, 0.03) if art == 1 else Stil.HELL
	var a: Label = Stil.label(titel, fs, fg)
	Stil.place(a, [0, 0, 1, 0.62], [14, 6, -8, 0])
	a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(a)
	var s: Label = Stil.label(unter, 13, Color(fg.r, fg.g, fg.b, 0.72))
	Stil.place(s, [0, 0.6, 1, 1], [15, 0, -8, -6])
	b.add_child(s)


func _sichtbar() -> void:
	buehne.set_active(visible)
	if visible:
		buehne.auto = true
		buehne.goal_pitch = 0.16
		refresh()


func refresh() -> void:
	var m: int = int(main.acc["vehicle"])
	buehne.show_model(m, main.acc["tuning"], Skins.by_id(str(main.acc["skin"])))
	geld.text = Stil.money(main.money) + " €"
	fahrzeug.text = main.garage.name_of(m)
	var kl: String = Stats.klasse(m, main.acc["tuning"])
	badge.text = " Klasse %s " % kl
	badge.add_theme_stylebox_override("normal", Stil.sb(Stil.KL_FARBE[kl], Color(0, 0, 0, 0), 0, 5, 4))
	stats.queue_redraw()
	if name_edit.text != str(main.acc["name"]):
		name_edit.text = str(main.acc["name"])
