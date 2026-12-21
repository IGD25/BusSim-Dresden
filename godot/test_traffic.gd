extends RefCounted
## --test-verkehr läuft mit dem Dresdner Straßennetz, ohne Kartenmodelle und ohne echtes Konto.

const Account = preload("res://account.gd")
var failures := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("VERKEHR: " + label)


func run(game) -> int:
	var tr = game.traffic
	var pos: Vector3 = game.bus.global_position
	if game.lite:
		_check(tr.cars.is_empty() and tr.peds.is_empty() and tr.trams.is_empty(), "Verkehr im Bot-Modus")
		_check(not tr.out_edges.is_empty(), "Straßengraph im Bot-Modus")
		print("VERKEHR --lite: %d Fehler" % failures)
		return failures
	_check(tr.cars.size() == 120 and tr.peds.size() == 120, "Standardwerte")
	_check(tr.view.torsos.visible_instance_count > 0, "Keine Fußgänger im Sichtbereich")
	var tram = tr.trams[0]["sections"][0]
	game._open_settings(0)
	game.set_cars.value = 0
	game.set_peds.value = 73
	game._apply_settings()
	_check(tr.cars.is_empty() and tr.peds.size() == 73 and game.menu_panel.visible, "Regler im Hauptmenü")
	_test_account(game.acc)
	game._pause()
	game._open_settings(1)
	game._traffic_preset(300)
	var esc := InputEventAction.new()
	esc.action = "pause_game"
	esc.pressed = true
	game._unhandled_input(esc)
	_check(game.pause_panel.visible and not game.set_panel.visible, "Esc aus den Einstellungen")
	_check(tr.cars.size() == 300 and tr.peds.size() == 300, "Beide Regler am Maximum")
	_check(tr.trams.size() == 10 and tr.trams[0]["sections"][0] == tram, "Straßenbahnen wurden neu erzeugt")
	var start := Time.get_ticks_usec()
	for i in range(120):
		tr.update(1.0 / 60.0, pos)
	print("VERKEHR 300 + 300: %.2f ms pro Update ohne Grafik" % ((Time.get_ticks_usec() - start) / 120000.0))
	var first: Transform3D = tr.cars[0]["xf"]
	tr.set_counts(1, 1, pos)
	_check(tr.cars[0]["xf"].is_equal_approx(first), "Auto beim Verkleinern versetzt")
	_test_gaps(tr, pos)
	_test_crossing(tr)
	_test_hits(game, pos)
	_test_relocation(tr, game.lines, pos)
	tr.set_counts(-1, 0, pos)
	_check(tr.cars.is_empty() and tr.peds.is_empty(), "Verkehr aus")
	_check(tr.view.torsos.visible_instance_count == 0 and tr.view.rings.visible_instance_count == 0, "Fußgänger sichtbar trotz null")
	for batch in tr.view.car_batches:
		_check(batch.visible_instance_count == 0, "Auto sichtbar trotz null")
	print("VERKEHR %d Übergänge, %d Fehler" % [tr.zebras.size(), failures])
	return failures


func _test_account(acc: Dictionary) -> void:
	var old_path := Account.path
	Account.path = "user://verkehr_test_%d.json" % OS.get_process_id()
	var sample := acc.duplicate(true)
	sample["vehicle"] = 1
	sample["stats"]["lines"] = 3
	sample["settings"]["cam_zoom"] = 1.4
	_check(Account.save_account(sample), "Testkonto schreiben")
	var loaded := Account.load_account("Test")
	_check(loaded["settings"]["cars"] == 0 and loaded["settings"]["peds"] == 73, "Neue Werte laden")
	_check(loaded["settings"]["cam_zoom"] == 1.4 and loaded["vehicle"] == 1 and loaded["stats"]["lines"] == 3, "Bisherige Werte laden")
	sample["settings"] = {"steer": 2}
	Account.save_account(sample)
	var old: Dictionary = Account.load_account("Test")["settings"]
	_check(old["cars"] == 120 and old["peds"] == 120 and old["steer"] == 2, "Altes Konto ergänzen")
	sample["settings"] = {"cars": -1, "peds": 999}
	Account.save_account(sample)
	var capped: Dictionary = Account.load_account("Test")["settings"]
	_check(capped["cars"] == 0 and capped["peds"] == 300, "Ungültige Werte begrenzen")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Account.path))
	Account.path = old_path


func _test_gaps(tr, pos: Vector3) -> void:
	tr.set_counts(2, 1, pos)
	var car: Dictionary = tr.cars[0]
	var other: Dictionary = tr.cars[1]
	car["xf"] = Transform3D(Basis.IDENTITY, pos)
	car["d"] = Vector2.RIGHT
	other["xf"] = Transform3D(Basis.IDENTITY, pos + Vector3.RIGHT * 6.0)
	other["d"] = Vector2.RIGHT
	other["v"] = 0.0
	tr._check_gaps()
	_check(car["limit"] == 0.0, "Abstand zum stehenden Auto")
	other["xf"] = other["xf"].translated(Vector3.UP * 5.0)
	tr._check_gaps()
	_check(car["limit"] == car["vmax"], "Unnötige Bremsung unter einer Brücke")
	tr.set_counts(1, 1, pos)


func _test_crossing(tr) -> void:
	var pd: Dictionary = tr.peds[0]
	for e in range(tr.e_to.size()):
		if not tr.zebras.has(tr.e_to[e]) or tr.out_edges[tr.e_to[e]].size() < 2:
			continue
		pd["e"] = e
		pd["side"] = 1.0
		# Mehrere Anläufe, weil nur ein Teil der Passanten die Straßenseite wechselt.
		for attempt in range(32):
			pd["e"] = e
			pd["t"] = tr.e_len[e] - 0.001
			tr._walk(pd, 0.01)
			if pd["cross"] > 0.0:
				break
		_check(pd["cross"] > 0.0, "Übergang nicht betreten")
		var duration: float = pd["cross"] / pd["v"]
		var mid: Vector2 = tr.node_xy[tr.e_to[e]]
		var car: Dictionary = tr.cars[0]
		car["xf"] = Transform3D(Basis.IDENTITY, Vector3(mid.x - 12.0, pd["pos"].y, mid.y))
		car["d"] = Vector2.RIGHT
		tr._check_gaps()
		_check(car["limit"] == 0.0, "Auto bremst nicht am belegten Übergang")
		tr._walk(pd, duration * 0.5)
		_check(Vector2(pd["pos"].x, pd["pos"].z).distance_to(mid) < 0.1, "Mitte des Zebrastreifens")
		tr._walk(pd, duration * 0.51)
		_check(pd["cross"] == 0.0 and pd["side"] == -1.0, "Wechsel auf den anderen Gehweg")
		return
	_check(false, "Kein Übergang im Straßengraphen")


func _test_hits(game, pos: Vector3) -> void:
	var tr = game.traffic
	var pd: Dictionary = tr.peds[0]
	var before: float = game.money
	game.clean = true
	game.bus.speed = 8.0
	pd["pos"] = pos + Vector3.UP * 5.0
	tr.cars[0]["xf"] = Transform3D(Basis.IDENTITY, pd["pos"])
	game._check_hits(0.1)
	_check(pd["fall"] < 0.0 and tr.cars[0]["cd"] == 0.0, "Falscher Treffer auf der Brücke")
	# Die künstliche Brückenposition darf im nächsten Schritt nicht auf die
	# echte Straße zurückfallen und den separaten Fußgängertest verfälschen.
	tr.set_counts(0, 1, pos)
	pd["pos"] = pos
	game.bus.speed = 0.0
	game._check_hits(0.1)
	_check(pd["fall"] < 0.0, "Treffer im Stand")
	game.bus.speed = -4.0
	game._check_hits(0.1)
	tr.update(0.25, pos)
	_check(pd["fall"] > 0.0 and pd["fall"] < 1.0, "Sturzanimation")
	game._check_hits(0.1)
	tr.update(0.25, pos)
	_check(pd["fall"] == 1.0 and pd["pos"] == pos and tr.view.rings.visible_instance_count == 1, "Liegenbleiben mit Markierung")
	_check(game.money == before and game.clean, "Geld oder Bonus verändert")
	tr.update(0.1, pos + Vector3.RIGHT * 155.0)
	_check(pd["fall"] < 0.0 and tr.view.rings.visible_instance_count == 0, "Markierung nach 150 m")
	tr.set_counts(1, 0, pos)
	tr.cars[0]["xf"] = Transform3D(Basis.IDENTITY, pos)
	game._check_hits(0.1)
	_check(not game.clean and tr.cars[0]["cd"] > 0.0, "Autounfall auf derselben Höhe nicht erkannt")


func _test_relocation(tr, routes, pos: Vector3) -> void:
	tr.set_counts(120, 120, pos)
	for pair in routes.all_dirs():
		routes.start(pair[0], pair[1])
		var at: Vector3 = routes.start_pose()[0]
		tr.update(0.0, at)
		for c in tr.cars:
			var p: Vector3 = c["xf"].origin
			_check(p.is_finite(), "Autoposition nach Linienwechsel")
		_check(tr.view.torsos.visible_instance_count > 0, "Keine Passanten am Linienstart " + routes.ref())
	routes.stop()
