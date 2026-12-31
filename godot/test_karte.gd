extends SceneTree
## Test der Kartenebenen (karte.gd): GODOT --headless --path godot --script res://test_karte.gd

const Karte = preload("res://karte.gd")

var fehler := 0


func pruef(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
	print("KARTE %s: %s" % ["ok" if ok else "FEHLER", was])


func _initialize() -> void:
	var city: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	var k := Karte.new()
	k.setup(city["roads"], city["names"])
	pruef(k.strassen.size() > 1000, "Straßen mit Namen: %d" % k.strassen.size())
	pruef(k.pflaster.size() > 100, "Stücke mit Pflaster: %d" % k.pflaster.size())
	var c := Control.new()
	c.size = Vector2(1000, 1000)
	root.add_child(c)
	var erg: Dictionary = {}
	c.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		for breite in [500.0, 1400.0, 2400.0]:
			var belegt: Array[Rect2] = []
			var t0 := Time.get_ticks_usec()
			for i in range(20):
				belegt.clear()
				k.draw_belag(c, Vector2.ZERO, breite)
				erg[breite] = k.draw_namen(c, f, Vector2.ZERO, breite, belegt)
			erg["ms%d" % int(breite)] = (Time.get_ticks_usec() - t0) / 20000.0
			var frei := true
			for i in range(belegt.size()):
				for j in range(i + 1, belegt.size()):
					frei = frei and not belegt[i].intersects(belegt[j])
			erg["frei%d" % int(breite)] = frei)
	c.queue_redraw()
	for i in range(5):
		await process_frame
	pruef(erg.has(500.0) and "Wilsdruffer Straße" in erg[500.0], "Wilsdruffer Straße beim Altmarkt beschriftet")
	pruef(erg.has(1400.0) and erg[1400.0].size() > 3, "Namen bei 1.400 m: %d" % erg.get(1400.0, []).size())
	pruef(erg.has(2400.0) and erg[2400.0].is_empty(), "keine Namen bei 2.400 m")
	for b in [500, 1400, 2400]:
		pruef(erg.get("frei%d" % b, false), "Namen überlappen nicht bei %d m" % b)
		print("KARTE Zeit je Bild bei %d m: %.1f ms" % [b, erg.get("ms%d" % b, -1.0)])
	print("KARTE Fehler: %d" % fehler)
	quit(1 if fehler else 0)
