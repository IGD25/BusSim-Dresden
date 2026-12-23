extends RefCounted
## --test-baukasten: Gewicht vorn und hinten (Etappe 34). Schwer gegen leicht, kopflastig gegen hecklastig.

const Weight = preload("res://weight.gd")
const Tuning = preload("res://tuning.gd")
const Stats = preload("res://stats.gd")
const Terrain = preload("res://terrain.gd")
const DT := 1.0 / 60.0

var fehler := 0
var main
var bus


func _pruefe(ok: bool, text: String) -> void:
	print("BAUKASTEN %s: %s" % ["ok    " if ok else "FEHLER", text])
	if not ok:
		fehler += 1


func _aufbau(kind: int, teile: Dictionary, extra: Vector2) -> void:
	bus.set_vehicle(kind)
	bus.set_tune_perf(true)
	bus.extra_kg = extra
	bus.set_tuning(teile)
	bus.repair_all()


func _hin(kmh: float) -> void:
	for a in ["gas", "brake", "handbrake", "steer_left", "steer_right", "nitro"]:
		Input.action_release(a)
	bus.global_position = Vector3(-4600.0, 0.0, 2000.0)
	bus.rotation = Vector3.ZERO
	bus.speed = kmh / 3.6
	bus.steer = 0.0
	bus.lane_assist = 0.0
	bus.snap_to_ground()


## Messwerte auf der ebenen Testfläche
func _messen() -> Dictionary:
	var r := {}
	_hin(0.0)
	Input.action_press("gas")
	var t := 0.0
	while bus.speed < 50.0 / 3.6 and t < 120.0:
		bus._physics_process(DT)
		t += DT
	r["t50"] = t
	_hin(50.0)
	var p0: Vector3 = bus.global_position
	Input.action_press("brake")
	t = 0.0
	while bus.speed > 0.5 and t < 60.0:
		bus._physics_process(DT)
		t += DT
	r["brems"] = p0.distance_to(bus.global_position)
	# Kurve: 50 km/h halten, voll links, 3 s. Radius aus der gefahrenen Bahn (letzte 1,5 s)
	_hin(50.0)
	Input.action_press("steer_left")
	var slides0: int = bus.tail_slides
	var slip := 0.0
	var dir0 := 0.0
	var weg := 0.0
	var v_min := 99.0
	for i in range(180):
		if i == 90:
			dir0 = bus.travel_yaw
			weg = 0.0
		bus._physics_process(DT)
		v_min = minf(v_min, bus.speed)
		slip = maxf(slip, absf(rad_to_deg(bus.slip)))
		weg += bus.speed * DT
		bus.speed = maxf(bus.speed, 50.0 / 3.6)
	r["radius"] = weg / maxf(absf(bus.travel_yaw - dir0), 0.0001)
	r["slip"] = slip
	r["aus"] = bus.tail_slides - slides0
	r["v_min"] = v_min * 3.6
	Input.action_release("steer_left")
	for i in range(120):
		bus._physics_process(DT)
	r["gefangen"] = not bus.drifting and absf(bus.slip) < 0.02
	return r


func _zeile(name: String, r: Dictionary) -> void:
	print("BAUKASTEN Werte %-34s %5.0f kg, vorn %2.0f %%: 0–50 km/h %4.1f s, Bremsweg 50 %4.1f m, Kurvenradius bei 50 %4.1f m, Heck %2.0f° quer" % [
		name, Weight.total(bus.mass), Weight.front_share(bus.mass) * 100.0, float(r["t50"]), float(r["brems"]), float(r["radius"]), float(r["slip"])])


func _hang() -> float:
	var a := Vector3(3797.0, 0.0, -2558.0)
	var b := Vector3(4176.0, 0.0, -2840.0)
	main.place_bus(a, atan2(-(b.x - a.x), -(b.z - a.z)))
	bus.speed = 0.0
	Input.action_press("gas")
	for i in range(1200):
		bus._physics_process(DT)
	Input.action_release("gas")
	return bus.speed * 3.6


func run(m) -> int:
	main = m
	bus = main.bus
	main._start_round()
	bus.set_handling(1)
	bus.wet = 0.0

	# Serie: alle Faktoren genau 1, Messwerte wie vor Etappe 34 (--test-fahrmodell: 14,0 s und 27,4 m)
	Terrain.flat = true
	for k in range(4):
		_aufbau(k, {}, Vector2.ZERO)
		var w: Dictionary = bus.wx
		var r0: Dictionary = _messen()
		_zeile("Serie " + str(main.BusModel.KIND_NAMES[k]), r0)
		_pruefe(is_equal_approx(w["k"], 1.0) and w["shift"] == 0.0 and is_equal_approx(w["grip"], 1.0) and w["turn"] == 1.0 and w["tail"] == 0.0
			and absf(float(r0["t50"]) - 14.0) < 0.1 and absf(float(r0["brems"]) - 27.4) < 0.4 and int(r0["aus"]) == 0, "Serie fährt wie bisher")

	# Limousine: Serie, schwer, kopflastig (Busmotor vorn), hecklastig, leicht
	_aufbau(1, {}, Vector2.ZERO)
	var serie: Dictionary = _messen()
	_aufbau(1, {}, Vector2(650.0, 550.0) * 0.4)
	var schwer: Dictionary = _messen()
	_zeile("Limousine 40 % schwerer", schwer)
	_pruefe(float(schwer["t50"]) > float(serie["t50"]) * 1.3 and float(schwer["brems"]) > float(serie["brems"]) * 1.3 and float(schwer["radius"]) > float(serie["radius"]) * 1.1, "schwerer = träger, längerer Bremsweg, weitere Kurve")
	_aufbau(1, {}, Vector2(-650.0, -550.0) * 0.2)
	var leicht: Dictionary = _messen()
	_zeile("Limousine 20 % leichter", leicht)
	_pruefe(float(leicht["t50"]) < float(serie["t50"]) * 0.9 and float(leicht["brems"]) < float(serie["brems"]) * 0.9 and float(leicht["radius"]) < float(serie["radius"]), "leichter = flotter, kürzerer Bremsweg, engere Kurve")
	_aufbau(1, {}, Vector2(750.0, 0.0))
	var kopf: Dictionary = _messen()
	_zeile("Limousine mit Busmotor vorn", kopf)
	_pruefe(absf(Weight.total(bus.mass) - 1950.0) < 0.5 and absf(Weight.front_share(bus.mass) - 0.718) < 0.005, "Busmotor vorn: 1.950 kg, 72 % vorn wie in Umbau.csv")
	_pruefe(float(kopf["radius"]) > float(serie["radius"]) * 1.4 and int(kopf["aus"]) == 0, "kopflastig schiebt geradeaus")
	_aufbau(1, {}, Vector2(0.0, 350.0))
	var heck: Dictionary = _messen()
	_zeile("Limousine mit 350 kg im Heck", heck)
	_pruefe(int(heck["aus"]) >= 1 and float(heck["slip"]) > 10.0 and float(heck["slip"]) < 65.0, "hecklastig bricht in der schnellen Kurve aus")
	_pruefe(bool(heck["gefangen"]), "Lenkung loslassen fängt das Heck")
	_pruefe(float(heck["radius"]) > float(serie["radius"]) * 0.98, "querstehen macht die Kurve nicht enger")

	# Heutige Teile: Gewicht zählt, voll ausgebaut bleibt es fahrbar
	var voll := {"motor": 3, "bremse": 2, "nitro": 2, "spoiler": 3, "fahrwerk": 2}
	for k in range(4):
		_aufbau(k, voll, Vector2.ZERO)
		var rv: Dictionary = _messen()
		_zeile("Voll ausgebaut " + str(main.BusModel.KIND_NAMES[k]), rv)
		_pruefe(float(bus.wx["k"]) > 1.02 and float(rv["t50"]) < 13.0 and int(rv["aus"]) == 0, "schwerer als Serie, trotzdem schneller, Heck bleibt ruhig")
	bus.set_tune_perf(false)
	_pruefe(is_equal_approx(float(bus.wx["k"]), 1.0), "organisiertes Rennen: Seriengewicht")

	# Etappe 35: Jedes Teil (außer Optik) macht etwas besser und etwas schlechter
	var ohne := []
	for p in Tuning.PARTS:
		if p.get("optik", false):
			continue
		for lv in range(1, (p["teile"] as Array).size()):
			var it: Dictionary = p["teile"][lv]
			for k in range(4):
				var a0: Array = Stats.values(k, {})
				var a1: Array = Stats.values(k, {p["key"]: lv})
				var plus := false
				var minus := false
				for i in range(a0.size()):
					var dif: float = float(a1[i]["bar"]) - float(a0[i]["bar"])
					if absf(dif) > 0.3 and Stats.LIST[i][0] != "kg":
						if (dif > 0.0) == bool(Stats.LIST[i][2]):
							plus = true
						else:
							minus = true
				if not (plus and minus and it.has("plus") and it.has("minus")):
					ohne.append("%s %s (Fahrzeug %d)" % [p["name"], it["name"], k])
	_pruefe(ohne.is_empty(), "jedes Teil hat Vor- und Nachteil %s" % str(ohne))
	# und das Fahrmodell richtet sich danach
	_aufbau(1, {"spoiler": 3}, Vector2.ZERO)
	_hin(110.0)
	Input.action_press("gas")
	for i in range(1500):
		bus._physics_process(DT)
	_pruefe(absf(bus.speed * 3.6 - 111.0) < 1.5, "Rennflügel: Höchsttempo %.0f statt 120 km/h" % (bus.speed * 3.6))
	_aufbau(1, {"motor": 3}, Vector2.ZERO)
	bus.wet = 1.0
	var nass: Dictionary = _messen()
	_aufbau(1, {}, Vector2.ZERO)
	var nass0: Dictionary = _messen()
	bus.wet = 0.0
	_pruefe(float(nass["radius"]) > float(nass0["radius"]) * 1.05, "Motor 3 bei Nässe: Kurve %.0f statt %.0f m" % [float(nass["radius"]), float(nass0["radius"])])
	var sch: Array = []
	for nt in [0, 2]:
		_aufbau(1, {"nitro": nt}, Vector2.ZERO)
		bus.take_car_hit(10.0, Vector3(0.0, 0.0, 3.0))
		sch.append(float(bus.parts["heck"]))
		bus.repair_all()
	_pruefe(absf(float(sch[1]) / float(sch[0]) - 1.25) < 0.01, "riesiger Nitro-Tank: Heckschaden %.1f statt %.1f %%" % [sch[1], sch[0]])
	var kom: Array = []
	for fw in [0, 2]:
		_aufbau(0, {"fahrwerk": fw}, Vector2.ZERO)
		bus.long_acc = 0.0
		bus.lat_acc = 5.0
		bus.speed = 14.0
		main.comfort = 100.0
		main.comfort_imp = bus.impacts
		main._update_comfort(1.0)
		kom.append(100.0 - main.comfort)
	bus.lat_acc = 0.0
	_pruefe(absf(float(kom[1]) / float(kom[0]) - 1.35) < 0.01, "tiefes Fahrwerk: Komfort sinkt um %.0f statt %.0f %% je Sekunde in der Kurve" % [kom[1], kom[0]])

	# Der schlechteste Umbau muss noch anfahren
	_aufbau(2, {}, Vector2(3000.0, 0.0))
	_hin(0.0)
	Input.action_press("gas")
	for i in range(600):
		bus._physics_process(DT)
	_pruefe(bus.speed * 3.6 > 5.0, "Kleinwagen mit 3 t Zuladung fährt noch an: %.0f km/h nach 10 s" % (bus.speed * 3.6))

	# Hang (Radeberger Landstraße, 5,8 %)
	Terrain.flat = false
	_aufbau(1, {}, Vector2.ZERO)
	var h0: float = _hang()
	_aufbau(1, {}, Vector2(650.0, 550.0) * 0.4)
	var h1: float = _hang()
	_pruefe(h1 < h0 - 5.0 and h1 > 3.0, "bergauf nach 20 s: Serie %.0f km/h, 40 %% schwerer %.0f km/h" % [h0, h1])

	# Zusammenstoß zwischen Spielern
	var m_bus: float = Weight.total(Weight.mass(0, {}))
	var m_klein: float = Weight.total(Weight.mass(2, {}))
	_pruefe(is_equal_approx(Weight.hit_factor(m_bus, m_bus), 1.0), "gleich schwer: Schaden wie bisher")
	_pruefe(Weight.hit_factor(m_bus, m_klein) < 0.5 and Weight.hit_factor(m_klein, m_bus) > 1.5, "Stadtbus gegen Kleinwagen: Bus x%.1f, Kleinwagen x%.1f" % [Weight.hit_factor(m_bus, m_klein), Weight.hit_factor(m_klein, m_bus)])
	_aufbau(0, {}, Vector2.ZERO)
	print("BAUKASTEN Ergebnis: %d Fehler" % fehler)
	return 1 if fehler > 0 else 0
