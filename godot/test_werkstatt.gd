extends RefCounted
## --test-werkstatt: Hauptmenü, Fahrzeuge und Werkstatt mit echten Mausklicks und Tasten bedienen (Etappen 38, 40, 41).
## Prüft auch, dass alle Leisten ins Fenster passen und sich nichts überdeckt.

const Tuning = preload("res://tuning.gd")
const Models = preload("res://models.gd")
const Skins = preload("res://skins.gd")
const Account = preload("res://account.gd")

var fehler := 0
var main
var w                    # werkstatt.gd
var g                    # garage.gd


func _pruefe(ok: bool, text: String) -> void:
	print("WERKSTATT %s: %s" % ["ok    " if ok else "FEHLER", text])
	if not ok:
		fehler += 1


func _warte(n := 2) -> void:
	for i in range(n):
		await main.get_tree().process_frame


func _klick(c: Control) -> void:
	if c == null:
		return
	var p: Vector2 = c.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = p
	mv.global_position = p
	main.get_viewport().push_input(mv, true)
	for d in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = d
		ev.position = p
		ev.global_position = p
		main.get_viewport().push_input(ev, true)
	await _warte()


func _taste(k: Key) -> void:
	for d in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = d
		main.get_viewport().push_input(ev, true)
	await _warte()


## Sichtbarer Knopf, dessen Text (auch aus Labels darin) mit t anfängt
func _knopf(n: Node, t: String) -> Button:
	if n is Button and (n as Button).is_visible_in_tree():
		if (n as Button).text.begins_with(t):
			return n
		for c in n.get_children():
			if c is Label and (c as Label).text.begins_with(t):
				return n
	for c in n.get_children():
		var r: Button = _knopf(c, t)
		if r != null:
			return r
	return null


## Alles, was über den Fensterrand ragt oder sich überdeckt (Knöpfe und Leisten der obersten Ebene)
func _passt(ui: Control) -> Array:
	var aus: Array = []
	var win := Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size).grow(1.0)
	var rects: Array = []
	for c in ui.get_children():
		if not (c is Button or c is PanelContainer or c is ScrollContainer) or not (c as Control).is_visible_in_tree():
			continue
		var r: Rect2 = (c as Control).get_global_rect()
		var n: String = (c as Button).text if c is Button else c.get_class()
		if not win.encloses(r):
			aus.append("%s ragt hinaus %s" % [n, str(r)])
		for o in rects:
			if (o[0] as Rect2).grow(-1.0).intersects(r):
				aus.append("%s überdeckt %s" % [n, o[1]])
		rects.append([r, n])
	return aus


func run(m) -> int:
	main = m
	w = main.garage_panel
	g = main.garage
	main.acc.merge(Account.fresh("Test"), true)
	main.money = 20000.0
	g.use_model(0)
	main.get_window().size = Vector2i(1280, 720)      # kleinstes übliches Fenster
	main._show_menu()
	await _warte(4)
	print("WERKSTATT Fenster %s" % str(main.get_viewport().get_visible_rect().size))
	_pruefe(main.menu_panel.visible and _passt(main.menu_panel).is_empty(), "Hauptmenü sichtbar, alles im Fenster %s" % str(_passt(main.menu_panel)))
	await _klick(_knopf(main.menu_panel, "FAHRZEUGE"))
	_pruefe(w.visible and not w.teile and not main.menu_panel.visible, "Klick auf FAHRZEUGE öffnet Menü 1")
	await _klick(_knopf(w, "PKW"))
	await _klick(_knopf(w, "Limousine"))
	_pruefe(w.model == 1 and w.klasse == "Limousine", "PKW, Klasse Limousine gewählt")
	await _klick(_knopf(w, "KAUFEN"))
	_pruefe(g.owns_model(1) and int(main.acc["vehicle"]) == 1 and main.bus.vehicle == 1 and is_equal_approx(main.money, 17000.0), "Limousine gekauft und gefahren, Geld %.0f €" % main.money)
	await _klick(_knopf(w, "WERKSTATT"))
	_pruefe(w.teile and w.felder.size() == 8, "Menü 2 mit %d Feldern" % w.felder.size())
	await _klick(w.felder["motor"])
	_pruefe(w.slot == "motor", "Klick auf das Feld Motor öffnet die Teileliste")
	await _klick(_knopf(w, "Busdiesel"))
	if w.prev < 0:      # liegt in der Liste weiter unten
		w._vorschau(_teil("motor", "Busdiesel"))
		await _warte()
	_pruefe(Tuning.item("motor", w.prev)["name"] == "Busdiesel" and int(main.bus.tuning["motor"]) == 0, "Vorschau: Busdiesel gezeigt, noch nicht eingebaut")
	var hinweis: bool = _label(w, "Hinweis: ") and _label(w, "+ ") and _label(w, "– ")
	_pruefe(hinweis, "Folgen stehen daneben: Plus, Minus und der Hinweis auf kopflastig")
	await _klick(_knopf(w, "EINBAUEN"))
	_pruefe(Tuning.item("motor", int(main.bus.tuning["motor"]))["name"] == "Busdiesel" and is_equal_approx(main.money, 17000.0), "Busdiesel aus dem eigenen Stadtbus eingebaut, kostenlos")
	# Probefahrt mit einem Teil, das man nicht hat
	await _klick(_knopf(w, "Achtzylinder"))
	w._vorschau(_teil("motor", "Achtzylinder"))
	await _warte()
	await _klick(_knopf(w, "Probefahrt"))
	_pruefe(not main.testfahrt.is_empty() and not w.visible and Tuning.item("motor", int(main.bus.tuning["motor"]))["name"] == "Achtzylinder" and main.bus.controlled, "Probefahrt mit dem Achtzylinder")
	main.money += 500.0
	await _taste(KEY_ESCAPE)
	_pruefe(main.testfahrt.is_empty() and w.visible and w.slot == "motor" and is_equal_approx(main.money, 17000.0) and Tuning.item("motor", int(main.bus.tuning["motor"]))["name"] == "Busdiesel", "Esc: zurück in die Werkstatt, Umbau und Geld wie vorher")
	await _klick(_knopf(w, "KAUFEN UND EINBAUEN"))
	_pruefe(is_equal_approx(main.money, 10000.0) and Tuning.item("motor", int(main.bus.tuning["motor"]))["name"] == "Achtzylinder", "Achtzylinder gekauft")
	await _klick(_knopf(w, "Zurückgeben"))
	_pruefe(is_equal_approx(main.money, 17000.0) and int(main.bus.tuning["motor"]) == 0, "zurückgegeben: Geld wieder da, Serienmotor drin")
	# Geplant: drei Teile vormerken, zusammen Probe fahren, Preis sehen, kaufen
	for x in [["motor", "Achtzylinder"], ["reifen", "Sport"], ["bremse", "Rennbremse"]]:
		w._slot(x[0])
		w._vorschau(_teil(x[0], x[1]))
		await _warte()
		await _klick(_knopf(w, "Vormerken"))
	_pruefe(g.planned(1).size() == 3 and is_equal_approx(main.money, 17000.0) and _knopf(w, "Geplant: 3 Teile, 11.800 €") != null, "3 Teile vorgemerkt, unten steht der Gesamtpreis")
	await _klick(_knopf(w, "Geplant: 3"))
	_pruefe(w.geplant and _label(w, "Gesamtpreis") and _label(w, "11.800 €") and _passt(w.ui).is_empty(), "Menü „Geplant“ mit Gesamtpreis, alles im Fenster %s" % str(_passt(w.ui)))
	await _klick(_knopf(w, "Probefahrt mit allen Teilen"))
	var tt: Dictionary = main.bus.tuning
	_pruefe(not main.testfahrt.is_empty() and int(tt["motor"]) == _teil("motor", "Achtzylinder") and int(tt["reifen"]) == _teil("reifen", "Sport") and int(tt["bremse"]) == 2, "Probefahrt mit allen drei Teilen")
	await _taste(KEY_ESCAPE)
	_pruefe(w.visible and w.geplant and g.planned(1).size() == 3 and is_equal_approx(main.money, 17000.0) and int(main.bus.tuning["motor"]) == 0, "zurück in „Geplant“, Liste noch da, nichts bezahlt")
	await _klick(_knopf(w, "Als Bauplan speichern"))
	_pruefe((main.acc["plans"] as Array).size() == 1 and int(main.acc["plans"][0]["tuning"]["motor"]) == _teil("motor", "Achtzylinder"), "Geplantes als Bauplan gespeichert")
	(main.acc["plans"] as Array).clear()
	await _klick(_knopf(w, "✕"))
	_pruefe(g.planned(1).size() == 2, "ein Teil von der Liste genommen")
	await _klick(_knopf(w, "ALLES KAUFEN"))
	_pruefe(g.planned(1).is_empty() and not w.geplant and is_equal_approx(main.money, 12200.0) and int(main.bus.tuning["reifen"]) == _teil("reifen", "Sport") and int(main.bus.tuning["bremse"]) == 2, "Rest auf einmal gekauft und eingebaut (%.0f €)" % main.money)
	for x in [["reifen", "Sport"], ["bremse", "Rennbremse"]]:
		g.sell_part(x[0], _teil(x[0], x[1]))
	w._slot("motor")
	await _warte()
	# Esc-Weg
	await _taste(KEY_ESCAPE)
	_pruefe(w.slot == "" and w.teile, "Esc: zurück zu den Feldern")
	# Lack
	await _klick(_knopf(w, "Lack"))
	w._skin(Skins.LIST[2]["id"])
	await _warte()
	await _klick(_knopf(w, "Kaufen und lackieren"))
	_pruefe(str(main.acc["skin"]) == Skins.LIST[2]["id"] and g.has_skin(1, Skins.LIST[2]["id"]), "Lackierung gekauft: %s" % Skins.LIST[2]["name"])
	w._skin(Skins.GOLD)
	await _warte()
	var gb: Button = _knopf(w, "Noch nicht freigeschaltet")
	_pruefe(gb != null and gb.disabled, "Gold ist noch gesperrt, aber am Fahrzeug zu sehen")
	# Baupläne
	await _klick(_knopf(w, "Baupläne"))
	await _klick(_knopf(w, "Speichern"))
	_pruefe((main.acc["plans"] as Array).size() == 1, "Bauplan gespeichert: %s" % str((main.acc["plans"] as Array).map(func(p): return p["name"])))
	w._code_laden(Tuning.code(0, {"spoiler": 1}))
	await _warte()
	_pruefe(int(main.acc["vehicle"]) == 0 and w.model == 0 and w.geplant and g.planned(0) == {"spoiler": 1}, "Code eines Mitschülers: was fehlt, steht unter „Geplant“")
	await _klick(_knopf(w, "Freie Werkstatt"))
	_pruefe(g.is_free() and not w.geplant and _knopf(w, "Geplant") == null, "Freie Werkstatt an, ohne Einkaufsliste")
	# Liste bleibt gerollt, wenn man weiter unten ein Teil anklickt
	w.model = 1
	w.teile = true
	w.plaene = false
	w.seite = 0
	w._slot("motor")
	await _warte(3)
	w.rolle.scroll_vertical = 300
	await _warte(2)
	var y0: int = w.rolle.scroll_vertical
	await _klick(_knopf(w, "Sportmotor"))
	await _warte(3)
	_pruefe(y0 > 100 and w.rolle.scroll_vertical == y0 and Tuning.item("motor", maxi(0, w.prev))["name"] == "Sportmotor", "Teileliste bleibt beim Anklicken stehen (%d, %d)" % [y0, w.rolle.scroll_vertical])
	# Alle Seiten, alle Modelle: passt alles ins Fenster?
	var schlecht: Array = []
	for mo in range(Models.LIST.size()):
		w.model = mo
		w.teile = false
		w.klasse = Models.of(mo)["klasse"]
		w.bus_seite = Models.is_bus(mo)
		w._neu()
		await _warte(1)
		for x in _passt(w.ui):
			schlecht.append("%s Menü 1: %s" % [Models.name_of(mo), x])
		w.teile = true
		for s in range(w.SEITEN.size()):
			w._seite(s)
			await _warte(1)
			for x in _passt(w.ui):
				schlecht.append("%s %s: %s" % [Models.name_of(mo), w.SEITEN[s][0], x])
	_pruefe(schlecht.is_empty(), "35 Modelle auf 6 Seiten: alles im Fenster %s" % str(schlecht.slice(0, 4)))
	# Jedes Teil in der Vorschau, einmal am Bus und einmal am PKW
	var n := 0
	schlecht.clear()
	for mo in [0, 1]:
		w.model = mo
		w.teile = true
		for s in range(4):
			w.seite = s
			for k in w.SEITEN[s][1]:
				for lv in range((Tuning.part(k)["teile"] as Array).size()):
					if not Tuning.fits(mo, k, lv):
						continue
					w.slot = k
					w._vorschau(lv)
					await _warte(1)
					n += 1
					for x in _passt(w.ui):
						schlecht.append("%s %s: %s" % [k, Tuning.item(k, lv)["name"], x])
	_pruefe(schlecht.is_empty(), "%d Vorschauen: alles im Fenster %s" % [n, str(schlecht.slice(0, 4))])
	# Volle Liste: alle Plätze vorgemerkt, auch ohne Geld
	g.set_free(false)
	main.money = 100.0
	g.use_model(1)
	w.model = 1
	w.slot = ""
	w.prev = -1
	for p in Tuning.PARTS:
		if Tuning.fits(1, p["key"], 1):
			g.plan_part(1, p["key"], 1)
	w._geplant_auf()
	await _warte()
	_pruefe(_passt(w.ui).is_empty(), "%d Teile auf der Liste, zu wenig Geld: alles im Fenster %s" % [g.planned(1).size(), str(_passt(w.ui))])
	w._aus_plan("motor", 1)
	await _warte()
	_pruefe(_passt(w.ui).is_empty() and _knopf(w, "Vorgemerkt ✓") != null, "Teil aus der Liste geöffnet %s" % str(_passt(w.ui)))
	schlecht.clear()
	for s in range(4):      # jedes Teil ohne Geld: drei Knöpfe und ein Hinweis brauchen am meisten Platz
		w.seite = s
		for k in w.SEITEN[s][1]:
			for lv in range((Tuning.part(k)["teile"] as Array).size()):
				if Tuning.fits(1, k, lv):
					w.slot = k
					w._vorschau(lv)
					await _warte(1)
					for x in _passt(w.ui):
						schlecht.append("%s %s: %s" % [k, Tuning.item(k, lv)["name"], x])
	_pruefe(schlecht.is_empty(), "alle Vorschauen ohne Geld: alles im Fenster %s" % str(schlecht.slice(0, 4)))
	w.details = true
	w._neu()
	await _warte()
	_pruefe(_passt(w.ui).is_empty(), "auch mit allen Werten (Details) %s" % str(_passt(w.ui)))
	w.details = false
	await _taste(KEY_ESCAPE)
	await _taste(KEY_ESCAPE)
	await _taste(KEY_ESCAPE)
	_pruefe(main.menu_panel.visible and not w.visible, "dreimal Esc: Hauptmenü")
	print("WERKSTATT Ergebnis: %d Fehler" % fehler)
	return 1 if fehler > 0 else 0


func _label(n: Node, t: String) -> bool:
	if n is Label and (n as Label).is_visible_in_tree() and (n as Label).text.begins_with(t):
		return true
	for c in n.get_children():
		if _label(c, t):
			return true
	return false


func _teil(key: String, name: String) -> int:
	var l: Array = Tuning.part(key)["teile"]
	for i in range(l.size()):
		if l[i]["name"] == name:
			return i
	return -1
