extends RefCounted
## --test-nitro-flaschen: Tank beim Start, kein Nachfüllen, Einsammeln, neue Stelle, Rennflaschen

var fehler := 0


func _pruefe(ok: bool, text: String) -> void:
	print("FLASCHEN %s: %s" % ["ok    " if ok else "FEHLER", text])
	if not ok:
		fehler += 1


func run(main) -> int:
	var bus = main.bus
	var pk = main.pickups
	main._start_round()
	_pruefe(absf(bus.nitro - 100.0 / 3.0) < 0.01, "Spielstart mit %.1f %% Tank" % bus.nitro)
	_pruefe(pk.spots.size() > 100, "%d Felder mit einer Flasche auf der Straße" % pk.spots.size())

	# Fahren füllt nicht mehr
	bus.nitro = 20.0
	bus.speed = 15.0
	bus.controlled = true
	for i in range(120):
		bus._physics_process(1.0 / 60.0)
	_pruefe(absf(bus.nitro - 20.0) < 0.01, "2 s Fahrt: Tank bleibt bei %.1f %%" % bus.nitro)

	# Einsammeln
	var keys: Array = pk.spots.keys()
	keys.sort()
	var key: Vector2i = keys[keys.size() / 2]
	var alt: Vector3 = pk.spot(key)
	bus.speed = 0.0
	main.place_bus(alt, 0.0)
	pk._refresh = 0.0
	pk.update(0.016, bus)
	_pruefe(absf(bus.nitro - 45.0) < 0.01, "Flasche eingesammelt: Tank %.1f %% (soll 45)" % bus.nitro)
	_pruefe(not pk.lying(key) and not pk.nodes.has(key), "Flasche ist weg")
	var neu: Vector3 = pk.spot(key)
	_pruefe((pk.spots[key] as PackedVector3Array).size() < 2 or neu.distance_to(alt) > 1.0, "nächste Flasche an anderer Stelle (%.0f m weiter)" % neu.distance_to(alt))
	pk.ready_ms[key] = 0   # 60 s vorspulen
	_pruefe(pk.lying(key), "nach der Wartezeit liegt sie wieder")

	# Voller Tank: liegen lassen
	bus.nitro = 100.0
	main.place_bus(neu, 0.0)
	pk._refresh = 0.0
	pk.update(0.016, bus)
	_pruefe(pk.lying(key), "bei vollem Tank bleibt die Flasche liegen")

	# Rennen: Start mit 1/3, Flaschen an der Strecke, jede nur einmal, KI sammelt mit
	bus.nitro = 100.0
	main.race._start_ai_race(1)
	_pruefe(main.race.is_racing() and absf(bus.nitro - 100.0 / 3.0) < 0.01, "Rennstart mit %.1f %% Tank" % bus.nitro)
	_pruefe(pk.race_spots.size() >= 5, "%d Flaschen an der Rennstrecke" % pk.race_spots.size())
	if pk.race_spots.size() >= 2:
		main.place_bus(pk.race_spots[0], 0.0)
		pk._refresh = 0.0
		pk.update(0.016, bus)
		var t1: float = bus.nitro
		pk.update(0.016, bus)
		_pruefe(t1 > 50.0 and absf(bus.nitro - t1) < 0.01, "Rennflasche genau einmal: Tank %.1f %%" % bus.nitro)
		var p2: Vector3 = pk.race_spots[1]
		_pruefe(pk.ai_take(Vector2(p2.x, p2.z)) and not pk.ai_take(Vector2(p2.x, p2.z)), "KI nimmt die zweite Flasche, sie ist dann weg")
	main.race.give_up()
	_pruefe(pk.race_id == 0 and pk.race_spots.is_empty(), "nach dem Rennen wieder freie Flaschen")
	print("FLASCHEN Ergebnis: %d Fehler" % fehler)
	return 1 if fehler > 0 else 0
