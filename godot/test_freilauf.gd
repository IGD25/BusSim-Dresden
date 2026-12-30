extends "res://test_werkstatt.gd"
## --test-freilauf: Tasten, Karten, Überführung, Garage und Teile im echten Spielablauf.

func run(m) -> int:
	main = m
	main.get_window().size = Vector2i(1280, 720)
	w = main.garage_panel
	g = main.garage
	var walk = main.walk
	var bus = main.bus
	var city = main.city
	if not city.streets:
		city.streets = preload("res://streets.gd").new()
		city.add_child(city.streets)
		city.streets.setup(city, 1)
	main._start_round()
	main.fuel.level = 0.41
	bus.damage_part("seite", 12.0)
	await _warte(3)
	bus.speed = 8.0
	await _taste(KEY_G)
	_pruefe(not walk.walking, "Aussteigen während der Fahrt gesperrt")
	bus.speed = 0.0
	await _taste(KEY_G)
	_pruefe(walk.walking and not bus.controlled and walk.near_own(), "Im Stand neben dem Bus")
	var start: Vector3 = walk.position
	var parked: Vector3 = bus.position
	Input.action_press("gas")
	await _warte(12)
	Input.action_release("gas")
	_pruefe(walk.position.distance_to(start) > 0.2 and bus.position == parked, "Person geht, Bus steht")
	await _taste(KEY_M)
	await _warte(3)
	_pruefe(main.big_map and main.map_center.distance_to(Vector2(walk.position.x,walk.position.z)) < 0.1, "Karte folgt dem Fußgänger")
	await _klick(main.map_shops.get_child(2))
	_pruefe(main.yards.target == 1, "Klick in der Werkstattliste setzt das Ziel")
	var visible := Rect2(Vector2.ZERO, main.big_over.size)
	for point in main.yards.route:
		if not visible.has_point(main._map_project(Vector3(point.x, 0, point.y))):
			_pruefe(false, "Werkstattroute vollständig sichtbar")
			break
	await _taste(KEY_M)
	await _taste(KEY_ESCAPE)
	await _taste(KEY_ESCAPE)
	_pruefe(walk.walking and not bus.controlled, "Pause zu Fuß")
	await _taste(KEY_R)
	_pruefe(not walk.walking and bus.controlled, "R zurück im Bus")
	for i in range(main.yards.SITES.size()):
		main.yards.navigate(i, bus.position, main.traffic)
		_pruefe(main.yards.route.size() > 2 and main.yards.at_site(main.yards.road_points[i]), "Anfahrt " + main.yards.SITES[i][3])
	main.yards.navigate(-1, bus.position, main.traffic)
	for trip in range(3):
		main.place_bus(parked, 0)
		await _warte()
		await _taste(KEY_G)
		var car: Array = walk.nearest_car(100.0)
		if car.is_empty():
			_pruefe(false, "Kein Wagen in Startnähe")
			return 1
		walk.position = car[4].origin + Vector3.RIGHT.rotated(Vector3.UP, car[2]) * 1.65
		await _taste(KEY_G)
		_pruefe(not walk.walking and not walk.delivery.is_empty() and not Models.is_bus(bus.vehicle), "G übernimmt den parkenden Wagen")
		if walk.delivery.is_empty():
			return 1
		_pruefe(not city.streets.parked.has(car) and main.acc["vehicle"] == 0, "Parkplatz leer und eigenes Modell gesichert")
		await _taste(KEY_T)
		_pruefe(not w.visible and main.acc["donors"].is_empty(), "T erst im Werkstatthof")
		main.save_now()
		_pruefe(is_equal_approx(main.acc["fuel"][0], 0.41), "Eigener Tank bei automatischem Speichern")
		if trip == 0:
			await _taste(KEY_R)
			_pruefe(bus.vehicle == 0 and bus.parts["seite"] == 12.0 and main.acc["donors"].is_empty(), "Abbruch mit eigenem Schaden")
			continue
		if trip == 1:
			# Die erste Übergabe mit Fahrphysik und der echten Straße am Altmarkt.
			var toward: Vector3 = main.yards.road_points[0] - bus.position
			bus.rotation.y = atan2(-toward.x, -toward.z)
			Input.action_press("gas")
			for i in range(1200):
				if bus.position.distance_to(main.yards.road_points[0]) < 12:
					break
				await main.get_tree().physics_frame
			Input.action_release("gas")
			Input.action_press("handbrake")
			await _warte(140)
			Input.action_release("handbrake")
			_pruefe(main.yards.at_site(bus.position), "Fahrt zur Wilsdruffer Straße mit Gas und Handbremse")
		else:
			main.place_bus(main.yards.road_points[0], 0)
		await _taste(KEY_T)
		await _warte(3)
		_pruefe(w.depot and main.acc["donors"].size() == 1 and _passt(w.ui).is_empty(), "T lagert ein, Garage passt ins Fenster")
		if trip == 1:
			var money: float = main.money
			await _klick(_knopf(w, "Auto zerlegen"))
			await _klick(_knopf(w, "Zerlegen bestätigen"))
			_pruefe(not main.acc["salvage"].is_empty() and main.acc["donors"].is_empty(), "Teile ins Lager, Spender entfernt")
			if main.acc["salvage"].is_empty():
				return 1
			var lv := int(main.acc["salvage"][0].get_slice(":", 1))
			await _klick(_knopf(w, "Motor ·"))
			await _klick(_knopf(w, "EINBAUEN"))
			_pruefe(bus.tuning["motor"] == lv and main.money == money and not g.sell_part("motor", lv), "Motor kostenlos eingebaut, keine Erstattung")
			await _klick(_knopf(w, "Fertig"))
			await _taste(KEY_T)
		else:
			var kind: int = main.acc["donors"][0]["model"]
			var old_path := Account.path
			Account.path = OS.get_temp_dir().path_join("freilauf_%d.dat" % OS.get_process_id())
			var saved := Account.save_account(main.acc)
			var loaded := Account.load_account("Test")
			_pruefe(saved and loaded["donors"] == main.acc["donors"] and loaded["salvage"] == main.acc["salvage"], "Wagen und Teile nach dem Laden vorhanden")
			if saved:
				DirAccess.remove_absolute(Account.path)
			Account.path = old_path
			await _klick(_knopf(w, "Als Serienwagen übernehmen"))
			_pruefe(g.owns_model(kind) and bus.vehicle == kind and main.acc["donors"].is_empty() and w.teile, "Als eigenes Fahrzeug umbauen")
	_pruefe(g.build(0)["motor"] > 0, "Umbau am Bus bleibt erhalten")
	print("FREILAUF Ergebnis: %d Fehler" % fehler)
	return 1 if fehler > 0 else 0
