extends Control
## 3D-Werkstatt (Etappe 38), Aufbau nach docs/Baukasten/menue:
## Menü 1 „Fahrzeuge“: Klasse und Modell wählen. Menü 2 „Werkstatt“: Teile-Felder rund ums Fahrzeug, Teil wählen mit
## Vorschau am Modell und an den Werten, Lack und Skins, Baupläne, Probefahrt, Freie Werkstatt.
## Die Regeln (Besitz, Preise, Tausch) stehen in garage.gd.

const Stil = preload("res://ui_stil.gd")
const Showroom = preload("res://showroom.gd")
const Models = preload("res://models.gd")
const Tuning = preload("res://tuning.gd")
const Weight = preload("res://weight.gd")
const Stats = preload("res://stats.gd")
const Skins = preload("res://skins.gd")

# Seiten der Werkstatt: Name und bis zu acht Felder
const SEITEN := [
	["Antrieb", ["motor", "aufladung", "getriebe", "antrieb", "tank", "nitro", "kuehlung", "auspuff"]],
	["Fahren", ["lenkung", "lenkrad", "fahrwerk", "spoiler", "reifen", "bremse", "stabi", "felgenart"]],
	["Karosserie", ["front", "form", "scheiben", "heck", "stoss", "licht", "material", "boden"]],
	["Innen", ["sitze", "tueren", "extra1", "hupe", "extra2", "extra3"]],
	["Lack", []],
]
const PLAN := Color(0.45, 0.8, 1.0)      # Farbe für vorgemerkte Teile
const BLICK := {"motor": 0.55, "aufladung": 0.4, "getriebe": 1.2, "antrieb": 1.1, "tank": 2.2, "nitro": 2.6, "kuehlung": 0.2, "auspuff": 2.75,
	"lenkung": 0.7, "lenkrad": 0.9, "fahrwerk": 1.45, "spoiler": 2.5, "reifen": 1.2, "bremse": 1.3, "stabi": 1.0, "felgenart": 1.35, "felgen": 1.35,
	"front": 0.3, "form": 1.45, "scheiben": 0.8, "heck": 2.8, "stoss": 0.45, "licht": 0.45, "material": 1.5, "boden": 1.7,
	"sitze": 1.4, "tueren": 1.5, "extra1": 1.9, "extra2": 2.2, "extra3": 2.5, "hupe": 0.6}

var main
var g                          # garage.gd
var buehne: Control              # showroom.gd
var from_shop := false
var teile := false             # false: Menü 1, true: Menü 2
var bus_seite := true          # Menü 1: Bus oder PKW
var klasse := ""
var model := 0                 # gezeigtes Modell
var seite := 0
var slot := ""                 # geöffnetes Feld
var prev := -1                 # Stufe in der Vorschau, -1 = keine
var prev_skin := ""
var plaene := false
var geplant := false           # Liste „Geplant“: vorgemerkte Teile mit Gesamtpreis
var depot := false
var donor_index := -1          # -1 zeigt die ausgebauten Teile
var confirm_strip := false
var details := false
var ui: Control                # wird bei jedem Wechsel neu aufgebaut
var linien: Control
var stats: Control
var felder: Dictionary = {}    # Platz -> Button
var thumbs: Dictionary = {}    # Zwischenspeicher der Vorschaubilder
var thumb_box: Node
var bar_ref: Array = []
var bar_now: Array = []
var rolle: ScrollContainer = null    # offene Liste und wie weit sie gerollt war
var rolle_key := ""
var rolle_pos: Dictionary = {}


func setup(m) -> void:
	main = m
	g = main.garage
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	buehne = Showroom.new()
	add_child(buehne)
	thumb_box = Node.new()
	add_child(thumb_box)
	linien = Control.new()
	linien.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linien.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linien.draw.connect(_draw_linien)
	add_child(linien)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)


## Öffnen. teil: direkt in Menü 2 mit diesem Feld (z. B. nach der Probefahrt)
func open(shop: bool, in_werkstatt := false, teil := "", stufe := -1, liste := false) -> void:
	depot = false
	from_shop = shop
	visible = true
	buehne.set_active(true)
	model = int(main.acc["vehicle"])
	bus_seite = Models.is_bus(model)
	klasse = Models.of(model)["klasse"]
	teile = in_werkstatt
	slot = teil
	prev = stufe
	prev_skin = ""
	plaene = false
	geplant = liste
	if slot != "":
		for i in range(SEITEN.size()):
			if (SEITEN[i][1] as Array).has(slot):
				seite = i
	buehne.auto = not teile
	if not teile:
		buehne.goal_yaw = 0.75
		buehne.goal_pitch = 0.2
	_neu()


func close() -> void:
	visible = false
	buehne.set_active(false)


## Esc: eine Ebene zurück. false = ganz schließen
func back() -> bool:
	if depot:
		depot = false
	elif plaene or geplant:
		plaene = false
		geplant = false
	elif slot != "" or prev_skin != "":
		slot = ""
		prev = -1
		prev_skin = ""
	elif teile:
		teile = false
		buehne.auto = true
	else:
		return false
	_neu()
	return true


func _process(_dt: float) -> void:
	if visible and not depot and teile and slot == "" and seite < 4 and not plaene and not geplant:
		linien.queue_redraw()


# --- Aufbau der Oberfläche -----------------------------------------------------------

func _neu() -> void:
	if rolle != null and is_instance_valid(rolle):
		rolle_pos[rolle_key] = rolle.scroll_vertical
	rolle = null
	Stil.clear(ui)
	felder.clear()
	stats = null
	linien.queue_redraw()
	if depot:
		_depot_view()
		return
	_modell()
	_kopf()
	if teile:
		_werkstatt()
	else:
		_fahrzeuge()


## Modell auf der Bühne: eigener Aufbau, dazu alles Geplante und das Teil aus der Vorschau
func _modell() -> void:
	var sk: String = prev_skin if prev_skin != "" else g.skin_of(model)
	buehne.show_model(model, _aufbau(), Skins.by_id(sk))


func _aufbau() -> Dictionary:
	var t: Dictionary = g.planned_build(model) if teile else g.build(model)
	if slot != "" and prev >= 0:
		t[slot] = prev
	return t


func _add(c: Control, a: Array, o: Array) -> Control:
	Stil.place(c, a, o)
	ui.add_child(c)
	return c


func _kopf() -> void:
	var titel: String = "◀  " + (g.name_of(model) if teile else "Fahrzeuge")
	var b: Button = Stil.button(titel, func(): if not back(): main._close_garage(), 0, 18)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_add(b, [0, 0, 0, 0], [16, 12, 256, 52])
	if teile:
		_add(Stil.button("Probefahrt", _probefahrt), [0, 0, 0, 0], [266, 12, 396, 52])
	if not g.is_free():
		_add(Stil.button("Garage  ·  %d" % main.acc["donors"].size(), open_depot), [0, 0, 0, 0], [408, 12, 572, 52])
	var geld: Label = Stil.label(("Spielgeld: %s €" if g.is_free() else "Guthaben: %s €") % Stil.money(main.money), 20, Stil.GELB)
	geld.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_add(geld, [1, 0, 1, 0], [-330, 16, -18, 48])
	var fb: Button = Stil.button("Freie Werkstatt: %s" % ("an" if g.is_free() else "aus"), _frei, 2 if g.is_free() else 0, 15)
	fb.tooltip_text = "Alle Modelle und Teile kostenlos ausprobieren. Eigene Aufbauten, Spielgeld und eigene Bestenlisten, kein Skin-Fortschritt."
	_add(fb, [1, 0, 1, 0], [-540, 14, -345, 50])


func _frei() -> void:
	g.set_free(not g.is_free())
	model = int(main.acc["vehicle"])
	bus_seite = Models.is_bus(model)
	klasse = Models.of(model)["klasse"]
	slot = ""
	prev = -1
	geplant = false      # dort kostet nichts, also gibt es keine Einkaufsliste
	main.toast("Freie Werkstatt an: alles kostenlos, eigene Bestenlisten." if g.is_free() else "Freie Werkstatt aus: dein eigenes Konto gilt wieder.")
	main.save_now()
	_neu()


# --- Menü 1: Klasse und Modell -------------------------------------------------------

func _fahrzeuge() -> void:
	buehne.shift = Vector2(-0.03, 0.06)
	buehne.weit = 1.0
	var gruppe: Array = Models.KLASSEN_BUS if bus_seite else Models.KLASSEN_PKW
	for i in range(2):
		var on: bool = (i == 0) == bus_seite
		_add(Stil.button(["BUS", "PKW"][i], _gruppe.bind(i == 0), 1 if on else 0), [0, 0, 0, 0], [16 + 92 * i, 66, 102 + 92 * i, 104])
	for i in range(gruppe.size()):
		var k: String = gruppe[i]
		var b: Button = Stil.button(k, _klasse.bind(k), 2 if k == klasse else 0, 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_add(b, [0, 0, 0, 0], [16, 114 + 41 * i, 194, 151 + 41 * i])
	# Modelle unten
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_add(sc, [0, 1, 1, 1], [16, -190, -16, -12])
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	sc.add_child(hb)
	for m in Models.in_klasse(klasse):
		hb.add_child(_karte(m))
	# Rechts: Werte
	var p: PanelContainer = Stil.panel()
	_add(p, [1, 0, 1, 1], [-336, 66, -16, -200])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	_werte_kopf(v)
	var md: Dictionary = Models.of(model)
	v.add_child(Stil.label("+ " + str(md["plus"]), 13, Stats.GOOD, true))
	if str(md["minus"]) != "":
		v.add_child(Stil.label("– " + str(md["minus"]), 13, Stats.BAD, true))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fill)
	if g.owns_model(model):
		var w: Button = Stil.button("WERKSTATT", _in_werkstatt, 1, 20)
		w.custom_minimum_size.y = 46
		v.add_child(w)
		var cur: bool = model == int(main.acc["vehicle"])
		var a: Button = Stil.button("AUSGEWÄHLT" if cur else "AUSWÄHLEN", _waehlen, 2 if cur else 0)
		a.disabled = cur
		a.custom_minimum_size.y = 38
		v.add_child(a)
	else:
		var k: Button = Stil.button("KAUFEN FÜR %s €" % Stil.money(float(md["preis"])), _kaufen, 1, 19)
		k.custom_minimum_size.y = 46
		k.disabled = main.money < float(md["preis"])
		v.add_child(k)
		v.add_child(Stil.label("Dir fehlen %s €." % Stil.money(float(md["preis"]) - main.money) if k.disabled else "Die Serienteile passen danach auch in deine anderen Fahrzeuge.", 13, Stil.GRAU, true))


func _karte(m: int) -> Button:
	var on: bool = m == model
	var b: Button = Stil.button("", _zeige.bind(m), 2 if on else 0)
	b.custom_minimum_size = Vector2(230, 158)
	var tr := TextureRect.new()
	tr.texture = _thumb(m)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Stil.place(tr, [0, 0, 1, 1], [5, 32, -5, -5])
	b.add_child(tr)
	var n: Label = Stil.label(g.name_of(m), 15, Stil.GELB if on else Stil.HELL)
	n.clip_text = true
	Stil.place(n, [0, 0, 1, 0], [10, 5, -76, 30])
	b.add_child(n)
	var own: bool = g.owns_model(m)
	var s: Label = Stil.label(("fährst du" if m == int(main.acc["vehicle"]) else "✓ deins") if own else Stil.money(float(Models.of(m)["preis"])) + " €", 13, Stats.GOOD if own else Stil.GRAU)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Stil.place(s, [0, 0, 1, 0], [10, 6, -10, 30])
	b.add_child(s)
	return b


func _thumb(m: int) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var key: String = str([m, g.build(m), g.skin_of(m)])
	if not thumbs.has(key):
		thumbs[key] = Showroom.thumbnail(thumb_box, m, g.build(m), Skins.by_id(g.skin_of(m)), Vector2i(330, 180))
	return thumbs[key]


func _gruppe(b: bool) -> void:
	bus_seite = b
	_klasse((Models.KLASSEN_BUS if b else Models.KLASSEN_PKW)[0])


func _klasse(k: String) -> void:
	klasse = k
	var ms: Array = Models.in_klasse(k)
	model = ms[0]
	for m in ms:      # eigenes Fahrzeug zuerst zeigen
		if m == int(main.acc["vehicle"]):
			model = m
	_neu()


func _zeige(m: int) -> void:
	model = m
	_neu()


func _waehlen() -> void:
	g.use_model(model)
	main.toast("Du fährst jetzt: %s" % g.name_of(model))
	main.save_now()
	_neu()


func _kaufen() -> void:
	var err: String = g.buy_model(model)
	if err != "":
		main.toast(err)
		return
	g.use_model(model)
	main.toast("%s gekauft" % Models.name_of(model))
	main.save_now()
	_neu()


func _in_werkstatt() -> void:
	if model != int(main.acc["vehicle"]):
		g.use_model(model)
		main.save_now()
	teile = true
	slot = ""
	prev = -1
	buehne.turn_to(1.05)
	_neu()


# --- Werte rechts --------------------------------------------------------------------

func _werte_kopf(v: VBoxContainer) -> void:
	var neu: Dictionary = _aufbau()
	var plan: bool = teile and not g.planned(model).is_empty()
	var alt: Dictionary = g.build(model)
	if slot != "" and prev >= 0:         # nur die Wirkung dieses einen Teils zeigen
		alt = g.planned_build(model)
		alt[slot] = Tuning.level(g.build(model), slot)
	elif teile and not plan:
		alt = {}
	var kl: String = Stats.klasse(model, neu)
	var kl0: String = Stats.klasse(model, alt)
	var hb := HBoxContainer.new()
	v.add_child(hb)
	var n: Label = Stil.label(Models.name_of(model), 20)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.clip_text = true
	hb.add_child(n)
	var badge: Label = Stil.label(" Klasse %s " % kl, 17, Color(0.05, 0.05, 0.06))
	badge.add_theme_stylebox_override("normal", Stil.sb(Stil.KL_FARBE[kl], Color(0, 0, 0, 0), 0, 5, 4))
	hb.add_child(badge)
	var sub := "Index %d" % Stats.index(model, neu)
	if kl != kl0 and (slot != "" or plan):
		sub += "  ·  bisher Klasse %s" % kl0
	elif plan and slot == "":
		sub += "  ·  mit Geplantem"
	elif teile and slot == "":
		sub += "  ·  gegen Serie"
	var zeile := HBoxContainer.new()
	v.add_child(zeile)
	var sl: Label = Stil.label(sub, 13, Stil.GRAU)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.clip_text = true
	zeile.add_child(sl)
	var d: Button = Stil.button("Weniger «" if details else "Details »", func(): details = not details; _neu(), 0, 12)
	d.custom_minimum_size.y = 24
	zeile.add_child(d)
	stats = Control.new()
	var nn: int = Stats.LIST.size() if details else Stats.MAIN
	stats.custom_minimum_size = Vector2(290, Stil.stats_height(nn, 2))
	bar_ref = Stats.values(model, alt)
	bar_now = Stats.values(model, neu)
	stats.draw.connect(func(): Stil.draw_stats(stats, bar_ref, bar_now, nn, 2))
	v.add_child(stats)
	# Gewicht vorn und hinten
	var m: Vector2 = Weight.mass(model, neu)
	var fs: float = Weight.front_share(m)
	v.add_child(Stil.label("Gewicht vorn %d %%, hinten %d %%" % [roundi(fs * 100.0), 100 - roundi(fs * 100.0)], 13, Stil.GRAU))
	var wb := ProgressBar.new()
	wb.show_percentage = false
	wb.value = fs * 100.0
	wb.custom_minimum_size.y = 7
	wb.add_theme_stylebox_override("background", Stil.sb(Color(1, 1, 1, 0.13), Color(0, 0, 0, 0), 0, 3, 0))
	wb.add_theme_stylebox_override("fill", Stil.sb(Stil.GELB, Color(0, 0, 0, 0), 0, 3, 0))
	v.add_child(wb)


# --- Menü 2: Werkstatt ---------------------------------------------------------------

func _werkstatt() -> void:
	var lack: bool = seite == 4
	var liste: bool = slot != "" or lack or plaene or geplant
	buehne.shift = Vector2(0.04 if liste else -0.02, 0.0)
	buehne.weit = 1.35 if liste else 1.0
	for i in range(SEITEN.size()):
		_add(Stil.button(SEITEN[i][0], _seite.bind(i), 1 if i == seite else 0, 15), [0, 0, 0, 0], [16, 66 + 60 * i, 124, 120 + 60 * i])
	if geplant:
		_geplant_liste()
	elif plaene:
		_plan_liste()
	elif lack:
		_lack_liste()
	elif slot != "":
		_teil_liste()
	else:
		_felder()
	# Rechts
	var p: PanelContainer = Stil.panel()
	_add(p, [1, 0, 1, 1], [-336, 66, -16, -76])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	p.add_child(v)
	_werte_kopf(v)
	if slot != "" and prev >= 0:
		_kauf_block(v)
	else:
		var hint: String = Weight.hint(model, Weight.mass(model, _aufbau()))
		v.add_child(Stil.label(hint, 13, Stil.GRAU, true))
		var fu: Dictionary = Stats.fuel(model, _aufbau())
		v.add_child(Stil.label("%s: %s %s, %s %s je 100 km" % ["Akku" if fu["strom"] else "Tank", Stil.money(fu["tank"]), "kWh" if fu["strom"] else "Liter",
			("%.1f" % float(fu["v100"])).replace(".", ","), "kWh" if fu["strom"] else "l"], 13, Stil.GRAU, true))
		var name_row := HBoxContainer.new()
		v.add_child(name_row)
		name_row.add_child(Stil.label("Name: ", 14, Stil.GRAU))
		var ed := LineEdit.new()
		ed.text = g.name_of(model)
		ed.max_length = 24
		ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ed.text_changed.connect(func(t: String): g.set_name(model, t))
		name_row.add_child(ed)
	# Fuß
	_add(Stil.button("Fahrzeuge", func(): slot = ""; prev = -1; plaene = false; geplant = false; teile = false; buehne.auto = true; _neu()), [0, 1, 0, 1], [16, -60, 156, -16])
	_add(Stil.button("Baupläne ▲", func(): plaene = not plaene; geplant = false; slot = ""; prev = -1; _neu(), 2 if plaene else 0), [0.5, 1, 0.5, 1], [-470, -60, -330, -16])
	if not g.is_free():
		var n: int = g.planned(model).size()
		_add(Stil.button("Geplant ▲" if n == 0 else "Geplant: %d Teil%s, %s €" % [n, "" if n == 1 else "e", Stil.money(g.cost(model, g.planned(model)))],
			func(): if geplant: back() else: _geplant_auf(), 2 if geplant else (1 if n > 0 else 0)), [0.5, 1, 0.5, 1], [-320, -60, -50, -16])
	_add(Stil.button("Zurück auf Serie", _serie), [0.5, 1, 0.5, 1], [-40, -60, 140, -16])
	_add(Stil.button("Fertig", main._close_garage, 0, 18), [1, 1, 1, 1], [-336, -60, -16, -16])


func _seite(i: int) -> void:
	seite = i
	slot = ""
	prev = -1
	prev_skin = ""
	plaene = false
	geplant = false
	buehne.turn_to([0.85, 1.1, 0.7, 1.35, 0.8][i])
	_neu()


func _serie() -> void:
	g.reset_build(model)
	geplant = false
	slot = ""
	prev = -1
	main.save_now()
	main.toast("Zurück auf Serie, auch ohne Geplantes. Deine Teile behältst du.")
	_neu()


## Bis zu acht Felder, oben und unten, mit Linien zum Fahrzeug
func _felder() -> void:
	var keys: Array = []
	for k in SEITEN[seite][1]:
		var ok := false
		for lv in range(1, (Tuning.part(k)["teile"] as Array).size()):
			ok = ok or Tuning.fits(model, k, lv)
		if ok:
			keys.append(k)
	var t: Dictionary = g.planned_build(model)
	var plan: Dictionary = g.planned(model)
	var oben: int = ceili(keys.size() / 2.0)
	keys = _ordnen(keys, oben)
	for i in range(keys.size()):
		var k: String = keys[i]
		var row: int = 0 if i < oben else 1
		var n: int = oben if row == 0 else keys.size() - oben
		var c: int = i if row == 0 else i - oben
		var b: Button = Stil.button("", _slot.bind(k), 0)
		var x0: float = float(c) / n
		var x1: float = float(c + 1) / n
		# Bereich zwischen den Reitern links (140) und den Werten rechts (348)
		Stil.place(b, [x0, row, x1, row], [140.0 * (1.0 - x0) - 348.0 * x0 + 4, 66 if row == 0 else -142, 140.0 * (1.0 - x1) - 348.0 * x1 - 6, 126 if row == 0 else -82])
		ui.add_child(b)
		var lv: int = Tuning.level(t, k)
		var a: Label = Stil.label(Tuning.part(k)["name"], 16)
		Stil.place(a, [0, 0, 1, 0], [10, 6, -8, 30])
		b.add_child(a)
		var e: Label = Stil.label(("Geplant: " if plan.has(k) else "") + Tuning.item_name(model, k, lv), 13, PLAN if plan.has(k) else (Stil.GELB if lv > 0 else Stil.GRAU))
		e.clip_text = true
		Stil.place(e, [0, 1, 1, 1], [10, -28, -8, -6])
		b.add_child(e)
		felder[k] = b


## Felder so verteilen, dass sich die Linien möglichst wenig kreuzen: oben die hohen Punkte, je Reihe von links nach rechts
func _ordnen(keys: Array, oben: int) -> Array:
	if keys.size() < 2 or size.x < 10.0:
		return keys
	var y0: float = buehne.yaw
	var p0: float = buehne.pitch
	buehne.yaw = buehne.goal_yaw
	buehne.pitch = buehne.goal_pitch
	buehne.place_cam()
	var pos: Dictionary = {}
	for k in keys:
		pos[k] = buehne.project(punkt(k))
	buehne.yaw = y0
	buehne.pitch = p0
	buehne.place_cam()
	var out: Array = keys.duplicate()
	out.sort_custom(func(a, b): return pos[a].y < pos[b].y)
	var o: Array = out.slice(0, oben)
	var u: Array = out.slice(oben)
	o.sort_custom(func(a, b): return pos[a].x < pos[b].x)
	u.sort_custom(func(a, b): return pos[a].x < pos[b].x)
	return o + u


## Punkt am Fahrzeug, auf den die Linie eines Feldes zeigt
func punkt(k: String) -> Vector3:
	var m: Dictionary = buehne.m
	var hw: float = m["half_w"]
	var zf: float = m["front_z"]
	var zr: float = m["rear_z"]
	var y0: float = m["low_y"]
	var hood: Vector3 = m["hood"]
	var roof: Vector3 = m["roof"]
	var w: Array = m["wheels"]
	var rv: Vector3 = (w[1] as Node3D).global_position         # vorn rechts
	var rh: Vector3 = (w[3] as Node3D).global_position         # hinten rechts
	var mid: float = (y0 + roof.y) * 0.5
	match k:
		"motor": return hood
		"aufladung": return hood + Vector3(0.15, 0.03, signf(zf - hood.z) * -0.3)
		"getriebe": return Vector3(0.0, y0 + 0.15, hood.z * 0.45)
		"antrieb": return rh + Vector3(-0.25, 0.0, 0.0)
		"tank": return Vector3(hw, y0 + 0.45, zr * 0.62)
		"nitro": return Vector3(hw * 0.4, y0 + 0.5, zr * 0.92)
		"kuehlung": return Vector3(0.0, hood.y - 0.2, zf)
		"auspuff": return Vector3(hw * 0.52, y0 + 0.08, zr + 0.15)
		"lenkung": return rv + Vector3(-0.2, 0.1, 0.0)
		"lenkrad": return (m["cam_eye"] as Vector3) + Vector3(0.0, -0.25, -0.3)
		"fahrwerk": return rh + Vector3(0.0, 0.42, 0.0)
		"spoiler": return Vector3(0.0, float(m["wing_y"]) + 0.1, float(m.get("wing_z", zr)) - 0.15)
		"reifen": return rv + Vector3(0.1, -0.3, -0.12)
		"bremse": return rv + Vector3(0.12, 0.06, 0.05)
		"stabi": return Vector3(0.0, y0 + 0.05, zr * 0.6)
		"felgenart", "felgen": return rh + Vector3(0.14, 0.0, 0.0)
		"front": return Vector3(0.2, hood.y - 0.18, zf)
		"form": return Vector3(hw * 0.6, roof.y, roof.z)
		"scheiben": return Vector3(hw * 0.8, roof.y - 0.25, roof.z)
		"heck": return Vector3(0.0, mid * 0.95, zr)
		"stoss": return Vector3(-hw * 0.4, y0 + 0.12, zf - 0.05)
		"licht": return Vector3(hw * 0.4, roof.y + 0.08, roof.z - 0.4)
		"material": return Vector3(hw, mid * 0.8, 0.1)
		"boden": return Vector3(hw * 0.8, y0, zr * 0.2)
		"sitze": return Vector3(0.2, mid, roof.z + 0.3)
		"tueren": return Vector3(hw, mid, zf * 0.8)
		"extra1": return Vector3(0.0, roof.y, roof.z + 0.5)
		"extra2": return Vector3(0.0, mid, zr * 0.6)
		"extra3": return Vector3(0.0, y0 + 0.2, zr)
		"hupe": return Vector3(-hw * 0.4, roof.y + 0.05, roof.z)
	return hood


func _draw_linien() -> void:
	if not visible or buehne.m.is_empty() or felder.is_empty():
		return
	for k in felder:
		var b: Button = felder[k]
		var r := Rect2(b.position, b.size)
		var oben: bool = r.position.y < size.y * 0.5
		var a := Vector2(r.get_center().x, r.end.y if oben else r.position.y)
		var knick := a + Vector2(0.0, 26.0 if oben else -26.0)
		var z: Vector2 = buehne.project(punkt(k))
		var col := Color(1.0, 0.85, 0.4, 0.75)
		linien.draw_polyline(PackedVector2Array([a, knick, z]), col, 1.5, true)
		linien.draw_circle(z, 4.5, Stil.GELB)
		linien.draw_arc(z, 7.0, 0, TAU, 20, Color(1, 1, 1, 0.7), 1.2, true)


func _slot(k: String) -> void:
	slot = k
	prev = -1
	buehne.turn_to(float(BLICK.get(k, 0.9)), 0.3 if k in ["boden", "getriebe"] else 0.22)
	_neu()


## Liste merkt sich, wie weit sie gerollt war (sie wird bei jedem Klick neu aufgebaut)
func _rolle(sc: ScrollContainer, key: String) -> void:
	rolle = sc
	rolle_key = key
	var y: int = int(rolle_pos.get(key, 0))
	if y > 0:
		await get_tree().process_frame
		if is_instance_valid(sc):
			sc.scroll_vertical = y


## Liste der Teile eines Feldes: Klick zeigt die Vorschau
func _teil_liste() -> void:
	var p: PanelContainer = Stil.panel()
	_add(p, [0, 0, 0, 1], [134, 66, 440, -76])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var hd: Button = Stil.button("◀  " + str(Tuning.part(slot)["name"]), func(): slot = ""; prev = -1; _neu(), 0, 18)
	hd.alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(hd)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_rolle(sc, slot)
	var lst := VBoxContainer.new()
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lst.add_theme_constant_override("separation", 5)
	sc.add_child(lst)
	var cur: int = Tuning.level(g.build(model), slot)
	var plan: int = int(g.planned(model).get(slot, -1))
	var teil: Array = Tuning.part(slot)["teile"]
	for lv in range(teil.size()):
		if not Tuning.fits(model, slot, lv):
			continue
		var b: Button = Stil.button("", _vorschau.bind(lv), 2 if lv == prev or (prev < 0 and lv == (plan if plan >= 0 else cur)) else 0)
		b.custom_minimum_size.y = 50
		lst.add_child(b)
		var a: Label = Stil.label(Tuning.item_name(model, slot, lv), 15)
		a.clip_text = true
		Stil.place(a, [0, 0, 1, 0], [10, 4, -8, 27])
		b.add_child(a)
		var src: String = g.part_source(model, slot, lv)
		var st := ""
		var col := Stil.GRAU
		if lv == cur:
			st = "eingebaut"
			col = Stats.GOOD
		elif lv == plan:
			st = "geplant" + ("  ·  %s €" % Stil.money(float(teil[lv]["preis"])) if src == "" else "")
			col = PLAN
		elif src == "":
			st = Stil.money(float(teil[lv]["preis"])) + " €"
			col = Stil.HELL
		elif src != "Serie":
			st = src
			col = Stats.GOOD
		else:
			st = "ab Werk"
		var kg: Vector2 = Tuning.part_kg(model, slot, lv)
		if absf(kg.x + kg.y) >= 0.5:
			st += "  ·  %s%s kg" % ["+" if kg.x + kg.y > 0.0 else "–", Stil.money(absf(kg.x + kg.y))]
		var s: Label = Stil.label(st, 13, col)
		Stil.place(s, [0, 1, 1, 1], [10, -25, -8, -4])
		b.add_child(s)
	v.add_child(Stil.label("Anklicken zeigt die Folgen, hier ist alles kostenlos." if g.is_free() else "Anklicken zeigt die Folgen. „Vormerken“ sammelt mehrere Teile für die Probefahrt, bezahlt wird erst beim Kaufen.", 12, Stil.GRAU, true))


func _vorschau(lv: int) -> void:
	prev = lv
	_neu()


## Rechts unten: Plus, Minus, Hinweis, Preis und Knöpfe zum Teil in der Vorschau
func _kauf_block(v: VBoxContainer) -> void:
	var it: Dictionary = Tuning.item(slot, prev)
	var cur: int = Tuning.level(g.build(model), slot)
	if str(it.get("plus", "")) != "":
		v.add_child(Stil.label("+ " + str(it["plus"]), 13, Stats.GOOD, true))
	if str(it.get("minus", "")) != "":
		v.add_child(Stil.label("– " + str(it["minus"]), 13, Stats.BAD, true))
	var m: Vector2 = Weight.mass(model, _aufbau())
	var e: Dictionary = Weight.effects(model, m)
	if float(e["shift"]) > 0.05 or float(e["tail"]) > 0.0 or float(e["k"]) > 1.3:
		var warn: Label = Stil.label("Hinweis: " + Weight.hint(model, m), 13, Color(1.0, 0.8, 0.35), true)
		warn.add_theme_stylebox_override("normal", Stil.sb(Color(0.4, 0.28, 0.05, 0.5), Color(1.0, 0.7, 0.2), 1, 5, 7))
		v.add_child(warn)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fill)
	var src: String = g.part_source(model, slot, prev)
	if prev == cur:
		var z: Button = Stil.button("EINGEBAUT", func(): pass, 2)
		z.disabled = true
		v.add_child(z)
	else:
		var preis: float = float(it["preis"])
		var b: Button = Stil.button("EINBAUEN" if src != "" else "KAUFEN UND EINBAUEN  %s €" % Stil.money(preis), _einbauen, 1, 17)
		b.custom_minimum_size.y = 44
		b.disabled = src == "" and main.money < preis
		v.add_child(b)
		if b.disabled:
			v.add_child(Stil.label("Dir fehlen %s €. Vormerken und Probefahrt kosten nichts." % Stil.money(preis - main.money), 13, Stil.GRAU, true))
		if not g.is_free():
			var drin: bool = int(g.planned(model).get(slot, -1)) == prev
			var vb: Button = Stil.button("Vorgemerkt ✓  entfernen" if drin else "Vormerken", _vormerken.bind(drin), 2 if drin else (1 if b.disabled else 0), 15)
			vb.custom_minimum_size.y = 36
			v.add_child(vb)
	if src == "gekauft":
		v.add_child(Stil.button("Zurückgeben: +%s €" % Stil.money(float(it["preis"])), _verkaufen, 0, 14))


func _einbauen() -> void:
	var err: String = g.buy_part(model, slot, prev)
	if err != "":
		main.toast(err)
		return
	g.set_part(model, slot, prev)
	main.toast("%s: %s eingebaut" % [Tuning.part(slot)["name"], Tuning.item_name(model, slot, prev)])
	main.save_now()
	_neu()


func _vormerken(weg: bool) -> void:
	if weg:
		g.unplan(model, slot)
	else:
		g.plan_part(model, slot, prev)
		main.toast("Vorgemerkt: %s %s. Zusammen %s €" % [Tuning.part(slot)["name"], Tuning.item_name(model, slot, prev), Stil.money(g.cost(model, g.planned(model)))])
	main.save_now()
	_neu()


func _verkaufen() -> void:
	if g.sell_part(slot, prev):
		main.toast("%s zurückgegeben: +%s €" % [Tuning.item(slot, prev)["name"], Stil.money(float(Tuning.item(slot, prev)["preis"]))])
		main.save_now()
	_neu()


func _probefahrt() -> void:
	main.start_testfahrt(_aufbau(), slot, prev, geplant)


# --- Geplant: vorgemerkte Teile ------------------------------------------------------

func _geplant_auf() -> void:
	geplant = true
	plaene = false
	slot = ""
	prev = -1
	prev_skin = ""
	buehne.turn_to(0.85)
	_neu()


func _geplant_liste() -> void:
	var p: PanelContainer = Stil.panel()
	_add(p, [0, 0, 0, 1], [134, 66, 480, -76])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	p.add_child(v)
	v.add_child(Stil.label("Geplant für %s" % g.name_of(model), 18))
	var plan: Dictionary = g.planned(model)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_rolle(sc, "geplant")
	var lst := VBoxContainer.new()
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lst.add_theme_constant_override("separation", 5)
	sc.add_child(lst)
	if plan.is_empty():
		lst.add_child(Stil.label("Noch nichts vorgemerkt. Öffne ein Feld, klicke ein Teil an und dann auf „Vormerken“. Hier siehst du danach alle Teile zusammen, den Gesamtpreis und kannst mit allen Probe fahren.", 14, Stil.GRAU, true))
		return
	for k in plan:
		var lv: int = int(plan[k])
		var row := HBoxContainer.new()
		lst.add_child(row)
		var b: Button = Stil.button("", _aus_plan.bind(k, lv), 0)
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		var a: Label = Stil.label(Tuning.item_name(model, k, lv), 15)
		a.clip_text = true
		Stil.place(a, [0, 0, 1, 0], [10, 3, -96, 25])
		b.add_child(a)
		var s: Label = Stil.label(Tuning.part(k)["name"], 12, Stil.GRAU)
		s.clip_text = true
		Stil.place(s, [0, 1, 1, 1], [10, -22, -96, -3])
		b.add_child(s)
		var src: String = g.part_source(model, k, lv)
		var q: Label = Stil.label("%s €" % Stil.money(float(Tuning.item(k, lv)["preis"])) if src == "" else "hast du", 14, Stil.HELL if src == "" else Stats.GOOD)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Stil.place(q, [1, 0, 1, 1], [-100, 2, -10, -2])
		b.add_child(q)
		row.add_child(Stil.button("✕", func(): g.unplan(model, k); main.save_now(); _neu(), 0, 13))
	var c: float = g.cost(model, plan)
	var sum := HBoxContainer.new()
	v.add_child(sum)
	var l: Label = Stil.label("Gesamtpreis", 18)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum.add_child(l)
	sum.add_child(Stil.label("%s €" % Stil.money(c), 20, Stil.GELB))
	var kb: Button = Stil.button("ALLES KAUFEN UND EINBAUEN" if c > 0.0 else "ALLES EINBAUEN", _alles_kaufen, 1, 17)
	kb.custom_minimum_size.y = 42
	kb.disabled = main.money < c
	v.add_child(kb)
	if kb.disabled:
		v.add_child(Stil.label("Dir fehlen %s €. Die Liste bleibt gespeichert." % Stil.money(ceilf(c - main.money)), 13, Stil.GRAU, true))
	v.add_child(Stil.button("Probefahrt mit allen Teilen", _probefahrt, 0, 15))
	var r := HBoxContainer.new()
	v.add_child(r)
	var bp: Button = Stil.button("Als Bauplan speichern", _geplant_sichern, 0, 14)
	bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(bp)
	r.add_child(Stil.button("Alle entfernen", func(): g.clear_planned(model); main.save_now(); _neu(), 0, 14))


## Teil aus der Liste öffnen, mit Vorschau und Erklärung
func _aus_plan(k: String, lv: int) -> void:
	geplant = false
	for i in range(SEITEN.size()):
		if (SEITEN[i][1] as Array).has(k):
			seite = i
	_slot(k)
	_vorschau(lv)


func _alles_kaufen() -> void:
	var n: int = g.planned(model).size()
	var err: String = g.buy_planned(model)
	main.toast(err if err != "" else "%d Teil%s eingebaut" % [n, "" if n == 1 else "e"])
	if err == "":
		geplant = false
	main.save_now()
	_neu()


func _geplant_sichern() -> void:
	g.save_plan("")
	main.toast("Gespeichert unter Baupläne: %s" % main.acc["plans"][-1]["name"])
	main.save_now()
	_neu()


# --- Lack und Skins ------------------------------------------------------------------

func _lack_liste() -> void:
	var p: PanelContainer = Stil.panel()
	_add(p, [0, 0, 0, 1], [134, 66, 440, -76])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(Stil.label("Lack und Skins", 18))
	var gc: Array = g.gold_count(model)
	var ziel: String = "perfekte Linien" if Models.is_bus(model) else "perfekte Rennen"
	v.add_child(Stil.label("Gold: %d von %d Grundskins gekauft\nDiamant: Gold und %d von %d %s" % [gc[0], gc[1], mini(g.perfect_count(model), g.PERFECT_NEED), g.PERFECT_NEED, ziel], 13, Stil.GRAU, true))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_rolle(sc, "lack")
	var lst := VBoxContainer.new()
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lst.add_theme_constant_override("separation", 4)
	sc.add_child(lst)
	var cur: String = g.skin_of(model)
	for s in Skins.SPECIAL + Skins.LIST:
		var id: String = s["id"]
		var has: bool = g.has_skin(model, id)
		var b: Button = Stil.button("", _skin.bind(id), 2 if id == (prev_skin if prev_skin != "" else cur) else 0)
		b.custom_minimum_size.y = 34
		lst.add_child(b)
		var feld := ColorRect.new()
		feld.color = s["a"]
		feld.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Stil.place(feld, [0, 0, 0, 1], [8, 8, 30, -8])
		b.add_child(feld)
		var a: Label = Stil.label(str(s["name"]).replace("Modellreihe: ", ""), 14)
		a.clip_text = true
		Stil.place(a, [0, 0, 1, 1], [38, 5, -84, -5])
		b.add_child(a)
		var tx: String = "aktiv" if id == cur else ("✓" if has else ("gesperrt" if id in [Skins.GOLD, Skins.DIAMANT] else "%s €" % Stil.money(float(s["price"]))))
		var q: Label = Stil.label(tx, 13, Stats.GOOD if has else Stil.GRAU)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Stil.place(q, [0, 0, 1, 1], [38, 7, -8, -5])
		b.add_child(q)
	if prev_skin != "" and prev_skin != cur:
		var has2: bool = g.has_skin(model, prev_skin)
		var gesperrt: bool = prev_skin in [Skins.GOLD, Skins.DIAMANT] and not has2
		var pr: float = float(Skins.by_id(prev_skin)["price"])
		var b2: Button = Stil.button("Lackieren" if has2 else ("Noch nicht freigeschaltet" if gesperrt else "Kaufen und lackieren  %s €" % Stil.money(pr)), _skin_nehmen, 1, 16)
		b2.disabled = gesperrt or (not has2 and main.money < pr)
		b2.custom_minimum_size.y = 40
		v.add_child(b2)
	# Felgenfarbe
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 5)
	v.add_child(fr)
	fr.add_child(Stil.label("Felgen", 14, Stil.GRAU))
	var fc: int = Tuning.level(g.build(model), "felgen")
	for lv in range((Tuning.part("felgen")["teile"] as Array).size()):
		var it: Dictionary = Tuning.item("felgen", lv)
		var fb: Button = Stil.button("", _felge.bind(lv), 0)
		fb.custom_minimum_size = Vector2(38, 30)
		fb.add_theme_stylebox_override("normal", Stil.sb(Tuning.RIM_COLORS[lv], Stil.GELB, 3 if lv == fc else 0, 5, 4))
		fb.tooltip_text = "%s%s" % [it["name"], "" if g.part_source(model, "felgen", lv) != "" else ", %d €" % int(it["preis"])]
		fr.add_child(fb)


func _skin(id: String) -> void:
	prev_skin = id
	_neu()


func _skin_nehmen() -> void:
	var err: String = g.buy_skin(model, prev_skin)
	if err != "":
		main.toast(err)
		return
	g.set_skin(model, prev_skin)
	main.toast("Lackierung: %s" % Skins.by_id(prev_skin)["name"])
	prev_skin = ""
	main.save_now()
	_neu()


func _felge(lv: int) -> void:
	var err: String = g.buy_part(model, "felgen", lv)
	if err != "":
		main.toast(err)
		return
	g.set_part(model, "felgen", lv)
	main.save_now()
	_neu()


# --- Baupläne ------------------------------------------------------------------------

func _plan_liste() -> void:
	var p: PanelContainer = Stil.panel()
	_add(p, [0, 0, 0, 1], [134, 66, 480, -76])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Stil.label("Baupläne", 18))
	var r1 := HBoxContainer.new()
	v.add_child(r1)
	var ed := LineEdit.new()
	ed.placeholder_text = "Name des Umbaus"
	ed.max_length = 24
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(ed)
	r1.add_child(Stil.button("Speichern", func(): g.save_plan(ed.text); main.save_now(); _neu(), 1, 15))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lst := VBoxContainer.new()
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lst.add_theme_constant_override("separation", 5)
	sc.add_child(lst)
	if (main.acc["plans"] as Array).is_empty():
		lst.add_child(Stil.label("Noch keine. Speichere deinen Umbau, dann kannst du jederzeit zurück.", 14, Stil.GRAU, true))
	for i in range((main.acc["plans"] as Array).size()):
		var pl: Dictionary = main.acc["plans"][i]
		var row := HBoxContainer.new()
		lst.add_child(row)
		var fehlt: float = g.cost(int(pl["model"]), pl["tuning"]) if g.owns_model(int(pl["model"])) else 0.0
		var b: Button = Stil.button("%s\n%s, Klasse %s%s" % [pl["name"], Models.name_of(int(pl["model"])), Stats.klasse(int(pl["model"]), pl["tuning"]), ", noch %s €" % Stil.money(fehlt) if fehlt > 0.0 else ""], _plan_laden.bind(i), 0, 14)
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		row.add_child(Stil.button("Code", _plan_code.bind(int(pl["model"]), pl["tuning"]), 0, 13))
		row.add_child(Stil.button("✕", func(): (main.acc["plans"] as Array).remove_at(i); main.save_now(); _neu(), 0, 13))
	v.add_child(Stil.label("Code von einem Mitschüler:", 14, Stil.GRAU))
	var r2 := HBoxContainer.new()
	v.add_child(r2)
	var ce := LineEdit.new()
	ce.placeholder_text = "z. B. 01-3200-1-K"
	ce.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r2.add_child(ce)
	r2.add_child(Stil.button("Übernehmen", func(): _code_laden(ce.text), 0, 15))
	v.add_child(Stil.button("Code von diesem Umbau kopieren", _plan_code.bind(model, g.planned_build(model)), 0, 14))


func _plan_laden(i: int) -> void:
	var pl: Dictionary = main.acc["plans"][i]
	var err: String = g.load_plan(pl)
	model = int(main.acc["vehicle"])
	_nach_plan("Bauplan „%s“ eingebaut." % pl["name"], err)
	main.save_now()
	_neu()


## Fehlende Teile eines Bauplans stehen danach unter „Geplant“, die Liste geht gleich auf
func _nach_plan(ok: String, err: String) -> void:
	main.toast(ok if err == "" else err)
	if err != "" and not g.planned(model).is_empty():
		plaene = false
		geplant = true


func _plan_code(m: int, t: Dictionary) -> void:
	var c: String = Tuning.code(m, t)
	DisplayServer.clipboard_set(c)
	main.toast("Code kopiert: %s" % c)


func _code_laden(text: String) -> void:
	var d: Dictionary = Tuning.decode(text)
	if d.is_empty():
		main.toast("Der Code stimmt nicht. Bitte noch einmal prüfen.")
		return
	var err: String = g.load_plan({"model": d["model"], "tuning": d["tuning"], "skin": ""})
	model = int(main.acc["vehicle"])
	bus_seite = Models.is_bus(model)
	klasse = Models.of(model)["klasse"]
	_nach_plan("Bauplan übernommen: %s" % Models.name_of(int(d["model"])), err)
	main.save_now()
	_neu()


## Garage: Der Spender bleibt bis zur Entscheidung vollständig im Spielstand.
func open_depot(index := 0) -> void:
	if g.is_free():
		return
	depot = true
	confirm_strip = false
	donor_index = clampi(index, -1, main.acc["donors"].size() - 1)
	_neu()


func _depot_view() -> void:
	var cars: Array = main.acc["donors"]
	var stock: Array = main.acc["salvage"]
	var current: int = main.acc["vehicle"]
	_add(Stil.button("◀  Garage", back), [0,0,0,0], [16,12,240,54])
	_add(Stil.button("Fertig", main._close_garage), [1,0,1,0], [-184,12,-16,54])
	var left := Stil.panel()
	_add(left, [0,0,0,1], [16,68,295,-16])
	var menu := VBoxContainer.new()
	left.add_child(menu)
	menu.add_theme_constant_override("separation", 10)
	menu.add_child(Stil.button("Teilelager  ·  %d" % stock.size(), open_depot.bind(-1), 2 if donor_index == -1 else 0))
	menu.add_child(Stil.label("Eingelagerte Autos", 19))
	var rows := _scroll_list(menu)
	for i in range(cars.size()):
		var title := "%02d   %s" % [i + 1, Models.name_of(cars[i]["model"])]
		var row := Stil.button(title, open_depot.bind(i), 1 if donor_index == i else 0, 16)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows.add_child(row)
	menu.add_child(Stil.label("G zum Aussteigen und Klauen. Bring das Auto zum türkis markierten W und drücke dort T.", 15, Stil.GRAU, true))
	var right := Stil.panel()
	_add(right, [1,0,1,1], [-365,68,-16,-16])
	var info := VBoxContainer.new()
	right.add_child(info)
	info.add_theme_constant_override("separation", 10)
	buehne.shift = Vector2(-0.027, 0.02)
	buehne.weit = 1.42
	if donor_index == -1:
		buehne.show_model(current, g.build(current), Skins.by_id(g.skin_of(current)))
		info.add_child(Stil.label("Teile für " + g.name_of(current), 21, Stil.GELB, true))
		info.add_child(Stil.label("Wähle ein Teil für die Vorschau in der Werkstatt. Der Einbau ist kostenlos.", 15, Stil.GRAU, true))
		var items := _scroll_list(info)
		for id in stock:
			var key: String = id.get_slice(":", 0)
			var lv := int(id.get_slice(":", 1))
			var title: String = Tuning.part(key)["name"] + " · " + Tuning.item(key, lv)["name"]
			var fits := Tuning.fits(current, key, lv)
			var b := Stil.button(title if fits else title + " (passt nicht)", _preview_stock.bind(key, lv), 0, 14)
			b.disabled = not fits
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			items.add_child(b)
		if stock.is_empty():
			items.add_child(Stil.label("Zerlege ein eingelagertes Auto, um seine Teile hier abzulegen.", 15, Stil.HELL, true))
		return
	var car: Dictionary = cars[donor_index]
	var m: int = car["model"]
	buehne.show_model(m, car["tuning"], car["skin"])
	info.add_child(Stil.label(Models.name_of(m), 24, Stil.GELB))
	info.add_child(Stil.label("Beim Zerlegen erhältst du", 16))
	var parts := _scroll_list(info)
	var contents: Dictionary = g.donor_parts(car)
	for key in contents:
		var lv: int = contents[key]
		var owned := stock.has(g.tag(key, lv))
		var title: String = Tuning.part(key)["name"] + " · " + Tuning.item(key, lv)["name"]
		parts.add_child(Stil.label(title + ("  ✓" if owned else ""), 15, Stil.GRAU if owned else Stil.HELL, true))
	if confirm_strip:
		info.add_child(Stil.label("Der Wagen wird zerlegt. Du behältst seine Teile und kannst sie mehrmals verwenden.", 15, Stil.HELL, true))
		info.add_child(Stil.button("Zerlegen bestätigen", _strip_car, 1))
		info.add_child(Stil.button("Abbrechen", open_depot.bind(donor_index)))
	else:
		var owned: bool = g.owns_model(m)
		info.add_child(Stil.label("Du besitzt dieses Modell schon." if owned else "Übernimm den Wagen in Serie oder zerlege ihn für die aufgeführten Teile.", 15, Stil.GRAU, true))
		if not owned:
			info.add_child(Stil.button("Als Serienwagen übernehmen", _keep_car, 1, 16))
		info.add_child(Stil.button("Auto zerlegen", func(): confirm_strip = true; _neu(), 2))
		info.add_child(Stil.button("Eingelagert lassen", back))


func _scroll_list(parent: VBoxContainer) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	return list


func _preview_stock(key: String, lv: int) -> void:
	open(from_shop, true, key, lv)


func _keep_car() -> void:
	if g.keep_car(donor_index):
		main.save_now()
		open(from_shop, true)
		main.toast("Dein %s ist bereit zum Umbauen." % g.name_of(model))


func _strip_car() -> void:
	if not confirm_strip:
		return
	var count: int = g.dismantle(donor_index)
	main.save_now()
	open_depot(-1)
	main.toast("%d neue Teile im Lager" % count)
