extends RefCounted
## --test-baukasten: Fahrzeuge, Gewicht, Teile, Klassen, Kraftstoff, Besitz und Skins (Etappen 34 bis 42).
## Die Oberfläche der Werkstatt prüft --test-werkstatt.

const Weight = preload("res://weight.gd")
const Tuning = preload("res://tuning.gd")
const Stats = preload("res://stats.gd")
const Models = preload("res://models.gd")
const Skins = preload("res://skins.gd")
const Account = preload("res://account.gd")
const Terrain = preload("res://terrain.gd")
const DT := 1.0 / 60.0

# Klassen nach docs/Baukasten/Balance.csv. Der Taxi- und der Limousinen-Wert stehen dort genauso.
const KLASSEN := {
	"S": ["Kompakt-Sport", "Coupé", "Roadster", "E-Sport", "Formelwagen"],
	"A": ["Kompakt", "Limousine", "Oberklasse", "Muscle-Car", "Drift-Coupé", "E-Kompakt"],
	"B": ["Quartiersbus", "Rufbus", "Shuttle", "Überlandbus", "Kleinwagen", "Stadtflitzer", "SUV", "Taxi", "Quad"],
	"C": ["Stadtbus", "Hybrid-Stadtbus", "Elektro-Stadtbus", "Reisebus", "Geländewagen", "Lieferwagen"],
	"D": ["Gelenkbus", "Doppelgelenkbus", "Elektro-Gelenkbus", "Rundfahrtbus (oben offen)", "Doppeldecker", "Schulbus", "Oldtimer-Bus", "Partybus", "Panzer"],
}

var fehler := 0
var main
var bus


func _pruefe(ok: bool, text: String) -> void:
	print("BAUKASTEN %s: %s" % ["ok    " if ok else "FEHLER", text])
	if not ok:
		fehler += 1


func _aufbau(m: int, teile: Dictionary, extra: Vector2) -> void:
	bus.set_vehicle(m)
	bus.set_tune_perf(true)
	bus.extra_kg = extra
	bus.set_tuning(teile)
	bus.repair_all()


func _los() -> void:
	for a in ["gas", "brake", "handbrake", "steer_left", "steer_right", "nitro"]:
		Input.action_release(a)


func _hin(kmh: float) -> void:
	_los()
	bus.global_position = Vector3(-4600.0, 0.0, 2000.0)
	bus.rotation = Vector3.ZERO
	bus.speed = kmh / 3.6
	bus.steer = 0.0
	bus.lane_assist = 0.0
	bus.snap_to_ground()


func _gas(s: float) -> float:
	Input.action_press("gas")
	for i in range(int(s / DT)):
		bus._physics_process(DT)
	Input.action_release("gas")
	return bus.speed * 3.6


func _t50(tmax := 120.0) -> float:
	_hin(0.0)
	Input.action_press("gas")
	var t := 0.0
	while bus.speed < 50.0 / 3.6 and t < tmax:
		bus._physics_process(DT)
		t += DT
	return t


func _bremsweg() -> float:
	_hin(50.0)
	var p0: Vector3 = bus.global_position
	Input.action_press("brake")
	var t := 0.0
	while bus.speed > 0.5 and t < 60.0:
		bus._physics_process(DT)
		t += DT
	return p0.distance_to(bus.global_position)


## Messwerte auf der ebenen Testfläche
func _messen() -> Dictionary:
	var r := {"t50": _t50(), "brems": _bremsweg()}
	# Kurve: 50 km/h halten, voll links, 3 s. Radius aus der gefahrenen Bahn (letzte 1,5 s)
	_hin(50.0)
	Input.action_press("steer_left")
	var slides0: int = bus.tail_slides
	var slip := 0.0
	var dir0 := 0.0
	var weg := 0.0
	for i in range(180):
		if i == 90:
			dir0 = bus.travel_yaw
			weg = 0.0
		bus._physics_process(DT)
		slip = maxf(slip, absf(rad_to_deg(bus.slip)))
		weg += bus.speed * DT
		bus.speed = maxf(bus.speed, 50.0 / 3.6)
	r["radius"] = weg / maxf(absf(bus.travel_yaw - dir0), 0.0001)
	r["slip"] = slip
	r["aus"] = bus.tail_slides - slides0
	Input.action_release("steer_left")
	for i in range(120):
		bus._physics_process(DT)
	r["gefangen"] = not bus.drifting and absf(bus.slip) < 0.02
	return r


func _zeile(name: String, r: Dictionary) -> void:
	print("BAUKASTEN Werte %-32s %6.0f kg, vorn %2.0f %%: 0–50 km/h %5.1f s, Bremsweg 50 %4.1f m, Kurvenradius bei 50 %4.1f m, Heck %2.0f° quer" % [
		name, Weight.total(bus.mass), Weight.front_share(bus.mass) * 100.0, float(r["t50"]), float(r["brems"]), float(r["radius"]), float(r["slip"])])


func _id(n: String) -> int:
	for i in range(Models.LIST.size()):
		if Models.LIST[i]["name"] == n:
			return i
	return -1


func _teil(key: String, n: String) -> int:
	var l: Array = Tuning.part(key)["teile"]
	for i in range(l.size()):
		if l[i]["name"] == n:
			return i
	return -1


func _modelle() -> void:
	var werte: Array = []
	var schlecht: Array = []
	for m in range(Models.LIST.size()):
		_aufbau(m, {}, Vector2.ZERO)
		var r: Dictionary = _messen()
		werte.append(r)
		_zeile(Models.name_of(m), r)
		if not is_equal_approx(bus.wx["k"], 1.0) or bus.wx["shift"] != 0.0 or int(r["aus"]) != 0 or not bool(r["gefangen"]) or float(r["t50"]) > 60.0 or float(r["brems"]) > 60.0:
			schlecht.append(Models.name_of(m))
	_pruefe(schlecht.is_empty(), "alle %d Modelle fahren ab Werk, bremsen und bleiben in der Kurve ruhig %s" % [werte.size(), str(schlecht)])
	_pruefe(absf(float(werte[0]["t50"]) - 14.0) < 0.1 and absf(float(werte[0]["brems"]) - 27.4) < 0.4, "Stadtbus fährt genau wie vor dem Baukasten (14,0 s, 27,4 m)")
	var falsch: Array = []
	for a in range(werte.size()):
		for b in range(werte.size()):
			for k in [["accel", "t50"], ["brake", "brems"]]:
				if Models.wert(a, k[0]) > Models.wert(b, k[0]) + 4.0 and float(werte[a][k[1]]) >= float(werte[b][k[1]]):
					falsch.append("%s/%s %s" % [Models.name_of(a), Models.name_of(b), k[0]])
	_pruefe(falsch.is_empty(), "höherer Wert in der Tabelle = flotter und kürzerer Bremsweg %s" % str(falsch.slice(0, 5)))
	var kl: Array = []
	var n := 0
	for k in KLASSEN:
		for name in KLASSEN[k]:
			n += 1
			if _id(name) < 0 or Stats.klasse(_id(name), {}) != k:
				kl.append("%s soll %s" % [name, k])
	_pruefe(kl.is_empty() and n == Models.LIST.size(), "Klassen aller %d Modelle wie in Balance.csv %s" % [n, str(kl)])


func _gewicht() -> void:
	_aufbau(1, {}, Vector2.ZERO)
	var serie: Dictionary = _messen()
	_aufbau(1, {}, Vector2(650.0, 550.0) * 0.4)
	var schwer: Dictionary = _messen()
	_zeile("Limousine 40 % schwerer", schwer)
	_pruefe(float(schwer["t50"]) > float(serie["t50"]) * 1.3 and float(schwer["brems"]) > float(serie["brems"]) * 1.3 and float(schwer["radius"]) > float(serie["radius"]) * 1.1, "schwerer = träger, längerer Bremsweg, weitere Kurve")
	_aufbau(1, {}, Vector2(-650.0, -550.0) * 0.2)
	var leicht: Dictionary = _messen()
	_pruefe(float(leicht["t50"]) < float(serie["t50"]) * 0.9 and float(leicht["brems"]) < float(serie["brems"]) * 0.9 and float(leicht["radius"]) < float(serie["radius"]), "leichter = flotter, kürzerer Bremsweg, engere Kurve")
	var bd: int = _teil("motor", "Busdiesel")
	_aufbau(1, {"motor": bd}, Vector2.ZERO)
	var kopf: Dictionary = _messen()
	_zeile("Limousine mit Busdiesel", kopf)
	_pruefe(absf(Weight.total(bus.mass) - 1960.0) < 15.0 and absf(Weight.front_share(bus.mass) - 0.72) < 0.01, "Busdiesel in der Limousine: %.0f kg, %.0f %% vorn (Umbau.csv: 1.950 kg, 72 %%)" % [Weight.total(bus.mass), Weight.front_share(bus.mass) * 100.0])
	_pruefe(float(kopf["radius"]) > float(serie["radius"]) * 1.3 and int(kopf["aus"]) == 0, "kopflastig schiebt geradeaus")
	_aufbau(1, {}, Vector2(0.0, 350.0))
	var heck: Dictionary = _messen()
	_zeile("Limousine mit 350 kg im Heck", heck)
	_pruefe(int(heck["aus"]) >= 1 and float(heck["slip"]) > 10.0 and float(heck["slip"]) < 65.0 and bool(heck["gefangen"]), "hecklastig bricht in der schnellen Kurve aus und lässt sich fangen")
	_pruefe(float(heck["radius"]) > float(serie["radius"]) * 0.98, "querstehen macht die Kurve nicht enger")
	bus.extra_kg = Vector2.ZERO
	_aufbau(1, {"motor": bd}, Vector2.ZERO)
	bus.set_tune_perf(false)
	_pruefe(is_equal_approx(float(bus.wx["k"]), 1.0) and absf(_t50() - float(serie["t50"])) < 0.05, "Teile abgeschaltet: fährt wie ab Werk")
	bus.set_tune_perf(true)
	var m_bus: float = Weight.total(Weight.mass(0, {}))
	var m_klein: float = Weight.total(Weight.mass(2, {}))
	_pruefe(is_equal_approx(Weight.hit_factor(m_bus, m_bus), 1.0) and Weight.hit_factor(m_bus, m_klein) < 0.5 and Weight.hit_factor(m_klein, m_bus) > 1.5, "Zusammenstoß: gleich schwer x1, Stadtbus x%.1f gegen Kleinwagen x%.1f" % [Weight.hit_factor(m_bus, m_klein), Weight.hit_factor(m_klein, m_bus)])


func _teile() -> void:
	# Jedes Teil ohne „optik“ nennt Plus und Minus und ändert messbar etwas zum Guten und etwas zum Schlechten
	var text: Array = []
	var ohne: Array = []
	var n := 0
	for p in Tuning.PARTS:
		for lv in range(1, (p["teile"] as Array).size()):
			var it: Dictionary = p["teile"][lv]
			n += 1
			if p.get("optik", false):
				continue
			if str(it.get("plus", "")) == "" or str(it.get("minus", "")) == "":
				text.append("%s %s" % [p["name"], it["name"]])
			var plus := false
			var minus := false
			for m in [0, 1]:
				if not Tuning.fits(m, p["key"], lv):
					continue
				var a: Dictionary = Stats.raw(m, {})
				var b: Dictionary = Stats.raw(m, {p["key"]: lv})
				for s in Stats.LIST:
					var dif: float = float(b[s[0]]) - float(a[s[0]])
					if absf(dif) > 0.05:
						if (dif > 0.0) == bool(s[2]):
							plus = true
						else:
							minus = true
				var e: Dictionary = Tuning.part_effects(m, {p["key"]: lv})
				if float(e["licht"]) > 1.0 or float(e["tow"]) > 1.0 or float(e["dwell"]) < 1.0:
					plus = true
				if float(e["licht"]) < 1.0 or float(e["dwell"]) > 1.0:
					minus = true
			if not plus or not minus:
				ohne.append("%s %s (%s)" % [p["name"], it["name"], "nur schlechter" if minus else ("nur besser" if plus else "ohne Wirkung")])
	_pruefe(text.is_empty(), "%d Teile auf %d Plätzen, jedes mit Plus und Minus %s" % [n, Tuning.PARTS.size(), str(text)])
	print("BAUKASTEN Hinweis: ohne messbares Gegenstück: %s" % str(ohne))
	_pruefe(ohne.size() <= 12, "fast jedes Teil ist ein Kompromiss (%d Ausnahmen)" % ohne.size())
	# Die schlimmsten Umbauten fahren noch an und lassen sich bremsen
	var pd: int = _teil("motor", "Panzerdiesel")
	var spar: int = _teil("motor", "Spar-Vierzylinder")
	var stehen: Array = []
	for m in range(Models.LIST.size()):
		for mo in [pd, spar]:
			_aufbau(m, {"motor": mo, "extra1": 5, "extra2": 5, "bremse": 3}, Vector2.ZERO)
			_hin(0.0)
			var v: float = _gas(10.0)
			if v < 3.0:
				stehen.append("%s mit %s: %.1f km/h" % [Models.name_of(m), Tuning.item("motor", mo)["name"], v])
	_pruefe(stehen.is_empty(), "auch der schlechteste Umbau fährt an %s" % str(stehen))
	# Zufällige Umbauten: Werte bleiben gültig, Code hin und zurück
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var kaputt := 0
	var code_falsch := 0
	for i in range(1500):
		var m: int = rng.randi() % Models.LIST.size()
		var t: Dictionary = Tuning.fresh()
		for p in Tuning.PARTS:
			var lv: int = rng.randi() % (p["teile"] as Array).size()
			if Tuning.fits(m, p["key"], lv):
				t[p["key"]] = lv
		for w in Stats.values(m, t):
			if is_nan(w["bar"]) or w["bar"] < 1.0 or w["bar"] > 100.0:
				kaputt += 1
				print("BAUKASTEN Wert ungültig: ", Models.name_of(m), " ", w)
		var f: Dictionary = Stats.fuel(m, t)
		if not (f["km"] > 5.0 and f["km"] < 20000.0) or Weight.mass(m, t).x < 50.0:
			kaputt += 1
			print("BAUKASTEN ungültig: %s %s, %s, vorn %.0f kg" % [Models.name_of(m), Tuning.code(m, t), str(f), Weight.mass(m, t).x])
		var d: Dictionary = Tuning.decode(Tuning.code(m, t).to_lower())
		if d.is_empty() or int(d["model"]) != m or d["tuning"] != t or Tuning.unpack(Tuning.pack(t)) != t:
			code_falsch += 1
	_pruefe(kaputt == 0, "1.500 zufällige Umbauten: alle Werte gültig (%d falsch)" % kaputt)
	_pruefe(code_falsch == 0, "Bauplan-Code und Netzliste: hin und zurück gleich (%d falsch)" % code_falsch)
	var c: String = Tuning.code(1, {"motor": bd_(), "reifen": 2})
	var erkannt := 0
	for i in range(c.length()):
		if c[i] != "-":
			var falsch: String = c.substr(0, i) + ("7" if c[i] != "7" else "8") + c.substr(i + 1)
			var d2: Dictionary = Tuning.decode(falsch)
			erkannt += 1 if d2.is_empty() else 0
	_pruefe(erkannt >= c.replace("-", "").length() - 1, "Tippfehler im Code %s erkannt: %d von %d" % [c, erkannt, c.replace("-", "").length()])
	# Klasse steigt durch Teile
	var renn := {"motor": _teil("motor", "Sportmotor"), "bremse": 2, "reifen": _teil("reifen", "Sportreifen"), "fahrwerk": 1}
	_pruefe(Stats.index(1, renn) > Stats.index(1, {}) + 5, "Limousine mit Sportteilen: Index %d (%s) statt %d (%s)" % [Stats.index(1, renn), Stats.klasse(1, renn), Stats.index(1, {}), Stats.klasse(1, {})])


func bd_() -> int:
	return _teil("motor", "Busdiesel")


func _sprit() -> void:
	var f = main.fuel
	_aufbau(0, {}, Vector2.ZERO)
	main.testfahrt = {}
	f.on = true
	main.acc["fuel"] = {}
	f.refresh()
	f.level = 1.0
	var l0: float = f.level
	bus.speed = 50.0 / 3.6
	bus.gas_on = true
	bus.boost_on = false
	for i in range(int(72.0 / DT)):      # 1 km bei 50 km/h
		f.update(DT, bus, false)
	var liter: float = (l0 - f.level) * f.tank
	_pruefe(absf(liter - 4.0) < 0.3, "Stadtbus: 1 km im Spiel = %.1f l (40 l je 100 km, zehnfach)" % liter)
	l0 = f.level
	for i in range(600):
		f.update(DT, bus, true)
	_pruefe(f.level == l0, "im Rennen kein Verbrauch")
	f.level = 0.0000001
	f.update(DT, bus, false)
	f.update(DT, bus, false)
	var leer: bool = not bus.fuel_ok
	_hin(0.0)
	var v: float = _gas(20.0)
	_pruefe(leer and v > 3.0 and v < 16.0, "Tank leer: höchstens Schritttempo (%.0f km/h)" % v)
	# Tanken: an eine Tankstelle stellen
	var z := -1
	var s := -1
	var frei := 0
	for i in range(f.orte.size()):
		if int(f.orte[i][1]) == 0 and z < 0:
			z = i
		if int(f.orte[i][1]) == 1 and s < 0:
			s = i
		frei += 1 if int(f.orte[i][1]) == 0 else 0
	_pruefe(z >= 0 and s >= 0, "Karte: %d Tankstellen, %d Ladesäulen" % [frei, f.orte.size() - frei])
	bus.speed = 0.0
	bus.global_position = f.orte[s][0]
	f._t = 0.0
	f.update(DT, bus, false)
	var falsch: String = f.toggle()
	bus.global_position = f.orte[z][0]
	f._t = 0.0
	f.update(DT, bus, false)
	main.money = 1000.0
	f.level = 0.5
	var txt: String = f.toggle()
	for i in range(int(8.0 / DT)):
		f.update(DT, bus, false)
	_pruefe(not falsch.begins_with("Tankt") and txt.begins_with("Tankt") and f.level >= 0.999 and absf(1000.0 - main.money - 150.0 * 1.7) < 1.0, "Diesel nur an der Zapfsäule, halber Tank kostet %.0f €" % (1000.0 - main.money))
	main.money = 0.0
	f.level = 0.0
	f.toggle()
	for i in range(60):
		f.update(DT, bus, false)
	_pruefe(f.level >= 0.09 and bus.fuel_ok, "ohne Geld hilft der Tankwart aus")
	f.level = 0.2
	main.money = 10000.0
	var c: float = f.depot()
	_pruefe(f.level == 1.0 and absf(c - 0.8 * 300.0 * 1.7) < 1.0, "vor einer Linie tankt der Betriebshof voll (%.0f €)" % c)
	var lim: Dictionary = Stats.fuel(1, {})
	var um: Dictionary = Stats.fuel(1, {"motor": bd_()})
	var el: Dictionary = Stats.fuel(1, {"motor": _teil("motor", "Elektromotor")})
	_pruefe(absf(lim["km"] - 857.0) < 2.0 and um["km"] < 200.0 and el["strom"], "Reichweite Limousine %.0f km, mit Busdiesel %.0f km, mit Elektromotor %.0f km (lädt)" % [lim["km"], um["km"], el["km"]])


func _besitz() -> void:
	var g = main.garage
	var acc: Dictionary = main.acc
	acc.merge(Account.fresh("Test"), true)
	g.use_model(0)
	main.money = 10000.0
	_pruefe(acc["models"] == [0], "neuer Fahrer besitzt den Stadtbus")
	var bd: int = bd_()
	_pruefe(g.buy_model(1) == "" and is_equal_approx(main.money, 7000.0) and g.buy_model(1) == "" and is_equal_approx(main.money, 7000.0), "Limousine gekauft für 3.000 €, kein zweites Mal")
	_pruefe(g.buy_model(_id("Formelwagen")) != "" and not g.owns_model(_id("Formelwagen")), "ohne genug Geld kein Kauf")
	g.use_model(1)
	_pruefe(g.part_source(1, "motor", bd) == "aus Stadtbus" and g.buy_part(1, "motor", bd) == "" and is_equal_approx(main.money, 7000.0), "Busdiesel aus dem eigenen Stadtbus: kostenlos")
	g.set_part(1, "motor", bd)
	_pruefe(int(bus.tuning["motor"]) == bd and g.build(0)["motor"] == 0, "Umbau sitzt in der Limousine, der Stadtbus behält seinen Motor")
	var v8: int = _teil("motor", "Achtzylinder")
	_pruefe(g.part_source(1, "motor", v8) == "" and g.buy_part(1, "motor", v8) == "" and is_equal_approx(main.money, 0.0), "Achtzylinder einzeln gekauft (7.000 €)")
	g.set_part(1, "motor", v8)
	g.set_part(0, "motor", v8)
	_pruefe(g.build(1)["motor"] == v8 and g.build(0)["motor"] == v8, "gekauftes Teil passt in alle eigenen Fahrzeuge")
	g.save_plan("Kjells GT")
	_pruefe(g.sell_part("motor", v8) and is_equal_approx(main.money, 7000.0) and g.build(1)["motor"] == 0 and g.build(0)["motor"] == 0 and not g.sell_part("motor", v8), "zurückgegeben zum vollen Preis, überall ausgebaut")
	var err: String = g.load_plan(acc["plans"][0])
	_pruefe(err.contains("Achtzylinder") and g.build(1)["motor"] == 0, "Bauplan ohne das Teil: „%s“" % err)
	# Geplant: mehrere Teile vormerken, Gesamtpreis, alles auf einmal
	_pruefe(int(g.planned(1).get("motor", -1)) == v8, "fehlendes Teil des Bauplans steht unter „Geplant“")
	g.clear_planned(1)
	var pl := {"motor": v8, "reifen": _teil("reifen", "Sport"), "bremse": 2, "tank": bd * 0}
	for k in pl:
		g.plan_part(1, k, int(pl[k]))
	_pruefe(g.planned(1).size() == 3 and is_equal_approx(g.cost(1, g.planned(1)), 11800.0), "3 Teile geplant, Gesamtpreis %.0f € (7.000 + 1.800 + 3.000)" % g.cost(1, g.planned(1)))
	_pruefe(g.build(1)["motor"] == 0 and g.planned_build(1)["motor"] == v8 and int(bus.tuning["motor"]) == 0, "geplant heißt nicht eingebaut")
	g.plan_part(1, "motor", bd)
	_pruefe(is_equal_approx(g.cost(1, g.planned(1)), 4800.0), "Teile aus eigenen Modellen kosten im Plan nichts")
	g.plan_part(1, "motor", v8)
	main.money = 11000.0
	err = g.buy_planned(1)
	_pruefe(err.contains("800") and is_equal_approx(main.money, 11000.0) and g.build(1)["reifen"] == 0 and g.planned(1).size() == 3, "zu wenig Geld: nichts gekauft, Plan bleibt („%s“)" % err)
	main.money = 12000.0
	_pruefe(g.buy_planned(1) == "" and is_equal_approx(main.money, 200.0) and g.build(1)["motor"] == v8 and g.build(1)["bremse"] == 2 and g.planned(1).is_empty() and int(bus.tuning["reifen"]) == int(pl["reifen"]), "alles gekauft und eingebaut")
	g.sell_part("motor", v8)
	g.plan_part(1, "spoiler", 2)
	g.plan_part(0, "fahrwerk", 1)
	# Freie Werkstatt
	main.money = 1234.0
	g.set_part(1, "motor", bd)
	g.set_free(true)
	_pruefe(g.planned(1).is_empty(), "in der Freien Werkstatt gibt es keine Einkaufsliste")
	_pruefe(g.owns_model(33) and g.part_source(1, "motor", v8) == "frei" and g.build(1)["motor"] == 0 and main.money != 1234.0, "Freie Werkstatt: alles kostenlos, eigene Aufbauten und eigenes Spielgeld")
	g.use_model(_id("Formelwagen"))
	g.set_part(_id("Formelwagen"), "motor", _teil("motor", "Panzerdiesel"))
	_pruefe(main.race.rkey(4).ends_with(" frei") and g.add_perfect(1) == "" and g.perfect_count(1) == 0, "eigene Bestenliste (%s), kein Fortschritt für Skins" % main.race.rkey(4))
	g.set_free(false)
	_pruefe(is_equal_approx(main.money, 1234.0) and int(acc["vehicle"]) == 1 and g.build(1)["motor"] == bd and not g.owns_model(_id("Formelwagen")), "zurück: Geld, Fahrzeug und Umbau wie vorher")
	_pruefe(g.planned(1) == {"spoiler": 2} and g.planned(0) == {"fahrwerk": 1}, "Geplantes bleibt je Modell erhalten")
	# Skins je Modell
	main.money = 1.0e6
	_pruefe(g.buy_skin(1, Skins.LIST[1]["id"]) == "" and g.has_skin(1, Skins.LIST[1]["id"]) and not g.has_skin(0, Skins.LIST[1]["id"]), "Lackierung gilt nur für das Modell")
	_pruefe(g.buy_skin(1, Skins.GOLD) != "" and not g.has_skin(1, Skins.GOLD), "Gold kann man nicht kaufen")
	for s in Skins.LIST:
		g.buy_skin(1, s["id"])
	_pruefe(g.has_skin(1, Skins.GOLD) and not g.has_skin(1, Skins.DIAMANT), "alle %d Grundskins: Gold frei, Diamant noch nicht" % Skins.LIST.size())
	var txt := ""
	for i in range(5):
		txt = g.add_perfect(1)
	_pruefe(g.has_skin(1, Skins.DIAMANT) and txt.contains("Diamant"), "5 perfekte Rennen: „%s“" % txt)
	g.set_skin(1, Skins.DIAMANT)
	_pruefe(str(acc["skin"]) == Skins.DIAMANT, "Diamant lackiert")
	g.set_name(1, "Kjell GT")
	# Speichern und laden
	g.store_build()
	var datei := "user://baukasten_test.dat"
	Account.save_blob(datei, acc)
	var r: Dictionary = Account.load_blob(datei)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(datei))
	_pruefe(r["ok"] and r["data"]["builds"] == acc["builds"] and r["data"]["skins_m"] == acc["skins_m"] and r["data"]["names"][1] == "Kjell GT" and r["data"]["plans"] == acc["plans"] and r["data"]["planned"] == acc["planned"], "Spielstand: Umbauten, Skins, Name, Baupläne und Geplantes bleiben erhalten")
	# Alter Spielstand (vor Etappe 37)
	var alt := {"name": "Kjell", "money": 500.0, "vehicle": 3, "skin": "elbe", "skins": ["dresden", "elbe"], "tuning": {"motor": 3, "spoiler": 2}, "parts": ["motor:3", "spoiler:2"]}
	Account._baukasten(alt)
	_pruefe(alt["models"] == [0, 1, 2, 3] and int(alt["builds"][3]["motor"]) == 3 and alt["skins_m"][2] == ["dresden", "elbe"] and alt["skin_m"][3] == "elbe", "alter Spielstand: 4 Fahrzeuge, Teile und Lackierungen bleiben")


func run(m) -> int:
	main = m
	bus = main.bus
	main._start_round()
	bus.set_handling(1)
	bus.wet = 0.0
	Terrain.flat = true
	_modelle()
	_gewicht()
	_teile()
	_aufbau(1, {}, Vector2.ZERO)
	_sprit()
	_besitz()
	_los()
	_aufbau(0, {}, Vector2.ZERO)
	print("BAUKASTEN Ergebnis: %d Fehler" % fehler)
	return 1 if fehler > 0 else 0
