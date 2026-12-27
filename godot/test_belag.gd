extends RefCounted
## --test-belag: Kopfsteinpflaster und echte Straßenbreiten (OSM "surface" und "width"), Wirkung auf Haftung und Komfort.

const Belag = preload("res://belag.gd")
const Terrain = preload("res://terrain.gd")
const Fahrtest = preload("res://test_baukasten.gd")

var fehler := 0
var main
var bus


func _pruefe(ok: bool, text: String) -> void:
	print("BELAG %s: %s" % ["ok    " if ok else "FEHLER", text])
	if not ok:
		fehler += 1


func run(m) -> int:
	main = m
	bus = main.bus
	var roads: Array = main.city.data["roads"]
	var names: Array = main.city.data["names"]
	var km := [0.0, 0.0, 0.0]
	var treffer := [0, 0, 0]
	var punkte := [0, 0, 0]
	var strassen: Dictionary = {}
	var schmal: Array = []
	for r in roads:
		var b: int = Belag.of(r)
		var flat: Array = r[2]
		for i in range(0, flat.size() - 3, 2):
			var p := Vector2(flat[i], flat[i + 1])
			var q := Vector2(flat[i + 2], flat[i + 3])
			var l: float = p.distance_to(q)
			km[b] += l / 1000.0
			if b == Belag.KOPFSTEIN:
				var n: String = names[int(r[6])]
				strassen[n] = float(strassen.get(n, 0.0)) + l
			if l > 12.0 and (int(r[5]) & 1) == 0:
				var c: Vector2 = p.lerp(q, 0.5)
				punkte[b] += 1
				if main.belag.at(Vector3(c.x, Terrain.at(c.x, c.y), c.y)) == b:
					treffer[b] += 1
		if int(r[0]) > 0 and float(r[4]) < (1.75 if int(r[1]) == 1 else 2.4) - 0.01:
			schmal.append(names[int(r[6])])
	print("BELAG Karte: Asphalt %.0f km, Kopfsteinpflaster %.0f km, Betonpflaster %.0f km" % km)
	_pruefe(km[1] > 60.0 and km[2] > 60.0, "Kopfstein- und Betonpflaster sind in der Karte")
	_pruefe(float(strassen.get("Königsbrücker Straße", 0.0)) > 500.0 and float(strassen.get("Augsburger Straße", 0.0)) > 500.0, "Königsbrücker Straße (%.0f m) und Augsburger Straße (%.0f m) haben Kopfsteinpflaster" % [strassen.get("Königsbrücker Straße", 0.0), strassen.get("Augsburger Straße", 0.0)])
	for b in range(3):
		_pruefe(treffer[b] >= punkte[b] * 0.97, "Belag unter dem Fahrzeug erkannt, Art %d: %d von %d Punkten" % [b, treffer[b], punkte[b]])
	_pruefe(schmal.is_empty(), "keine Straße ist zu schmal zum Fahren %s" % str(schmal.slice(0, 5)))
	var t0: int = Time.get_ticks_usec()
	for i in range(20000):
		main.belag.at(Vector3(float(i % 200) * 20.0 - 2000.0, 0.0, float(i / 200) * 40.0 - 2000.0))
	print("BELAG Abfrage: %.2f µs" % (float(Time.get_ticks_usec() - t0) / 20000.0))

	# Fahrmodell: trocken gleich, nass rutschiger
	main._start_round()
	Terrain.flat = true
	bus.set_handling(1)
	var f := Fahrtest.new()
	f.main = main
	f.bus = bus
	var radius: Array = []
	for w in [0.0, 1.0]:
		for b in [0, 1]:
			f._aufbau(1, {}, Vector2.ZERO)
			bus.wet = w
			bus.belag = b
			radius.append(float(f._messen()["radius"]))
	_pruefe(is_equal_approx(radius[0], radius[1]), "trocken: Kurve auf Kopfstein wie auf Asphalt (%.1f m)" % radius[0])
	_pruefe(radius[3] > radius[2] * 1.1, "nass: Kurvenradius Kopfstein %.1f m, Asphalt %.1f m" % [radius[3], radius[2]])
	bus.wet = 0.0
	f._aufbau(0, {}, Vector2.ZERO)
	f._hin(50.0)
	for i in range(60):
		bus._physics_process(1.0 / 60.0)
	var stark: float = bus.rumpeln
	bus.belag = 0
	for i in range(120):
		bus._physics_process(1.0 / 60.0)
	_pruefe(stark > 0.5 and bus.rumpeln == 0.0 and is_zero_approx(bus.model_root.position.y), "rumpelt auf dem Pflaster (%.2f) und hört danach auf" % stark)
	var komfort: Array = []
	for v in [25.0, 50.0]:
		bus.belag = 1
		bus.long_acc = 0.0
		bus.lat_acc = 0.0
		bus.speed = v / 3.6
		main.comfort = 90.0
		main.comfort_imp = bus.impacts
		main._update_comfort(1.0)
		komfort.append(main.comfort)
	bus.belag = 0
	_pruefe(komfort[0] > 90.0 and absf(komfort[1] - 87.6) < 0.05, "Komfort nach 1 s: bei 25 km/h %.1f %%, bei 50 km/h %.1f %% (vorher 90)" % komfort)
	print("BELAG Ergebnis: %d Fehler" % fehler)
	return 1 if fehler > 0 else 0
