extends RefCounted
## Zusätzliche Ebenen der großen Karte (Agenda Nr. 11): Kopfstein- und Betonpflaster eingefärbt,
## Straßennamen entlang der Straße. Liest nur city.json und zeichnet auf die Kartenebene aus main.gd.

const Belag = preload("res://belag.gd")

const BELAG_BIS := 2600.0      # ab diesem Ausschnitt (in Metern) kein Belag mehr
const NAMEN_BIS := 1700.0      # ab diesem Ausschnitt keine Straßennamen mehr
const HAUPT_AB := 900.0        # darüber nur Hauptstraßen beschriften
const FARBE := {1: Color(0.93, 0.45, 0.80, 0.85), 2: Color(0.95, 0.83, 0.35, 0.75)}
const SCHRIFT := 13

var pflaster: Array = []       # [Punkte, halbe Breite, Belag, Rechteck]
var strassen: Array = []       # [Punkte, Name, Rang, Länge, Rechteck], Hauptstraßen und lange Stücke zuerst


func setup(roads: Array, names: Array) -> void:
	pflaster.clear()
	strassen.clear()
	for r in roads:
		var flat: Array = r[2]
		if flat.size() < 4:
			continue
		var pts := PackedVector2Array()
		for i in range(0, flat.size() - 1, 2):
			pts.append(Vector2(flat[i], flat[i + 1]))
		var box := Rect2(pts[0], Vector2.ZERO)
		var laenge := 0.0
		for i in range(1, pts.size()):
			box = box.expand(pts[i])
			laenge += pts[i - 1].distance_to(pts[i])
		var b: int = Belag.of(r)
		if b != Belag.ASPHALT:
			pflaster.append([pts, float(r[4]), b, box.grow(float(r[4]))])
		var nm: String = str(names[int(r[6])]) if r.size() > 6 else ""
		if nm != "":
			strassen.append([pts, nm, int(r[0]), laenge, box])
	strassen.sort_custom(func(a: Array, b: Array): return a[2] > b[2] or (a[2] == b[2] and a[3] > b[3]))


## Sichtbarer Ausschnitt in Spielkoordinaten
static func _welt(groesse: Vector2, mitte: Vector2, breite: float) -> Rect2:
	var s: float = breite / maxf(1.0, groesse.x)
	return Rect2(mitte - groesse * 0.5 * s, groesse * s)


func draw_belag(c: Control, mitte: Vector2, breite: float) -> void:
	if breite > BELAG_BIS:
		return
	var k: float = c.size.x / breite
	var welt := _welt(c.size, mitte, breite)
	for p in pflaster:
		if not welt.intersects(p[3]):
			continue
		var linie := PackedVector2Array()
		for q in p[0]:
			linie.append(c.size * 0.5 + (q - mitte) * k)
		c.draw_polyline(linie, FARBE[p[2]], maxf(2.0, float(p[1]) * 2.0 * k * 0.7))


## Zeichnet die Namen und liefert die belegten Rechtecke zurück
func draw_namen(c: Control, f: Font, mitte: Vector2, breite: float, belegt: Array[Rect2]) -> Array[String]:
	var gesetzt: Array[String] = []
	if breite > NAMEN_BIS:
		return gesetzt
	var k: float = c.size.x / breite
	var welt := _welt(c.size, mitte, breite)
	var box := Rect2(Vector2.ZERO, c.size)
	var orte: Dictionary = {}      # Name -> schon beschriftete Stellen
	for s in strassen:
		if breite > HAUPT_AB and int(s[2]) < 4:
			continue
		if not welt.intersects(s[4]):
			continue
		var name_: String = s[1]
		var w: float = f.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, SCHRIFT).x
		# längstes gerades Teilstück, das im Bild liegt
		var pts: PackedVector2Array = s[0]
		var best := -1.0
		var mid := Vector2.ZERO
		var richtung := Vector2.RIGHT
		for i in range(1, pts.size()):
			var a: Vector2 = c.size * 0.5 + (pts[i - 1] - mitte) * k
			var e: Vector2 = c.size * 0.5 + (pts[i] - mitte) * k
			var l: float = a.distance_to(e)
			if l > best and box.has_point((a + e) * 0.5):
				best = l
				mid = (a + e) * 0.5
				richtung = (e - a).normalized()
		if best < 0.0 or float(s[3]) * k < w * 0.8:
			continue
		if orte.get(name_, []).any(func(o: Vector2): return o.distance_to(mid) < 320.0):
			continue
		if richtung.x < 0.0:
			richtung = -richtung       # nie auf dem Kopf
		var winkel: float = richtung.angle()
		var t := Transform2D(winkel, mid)
		var flaeche := t * Rect2(-w * 0.5, -SCHRIFT * 0.6, w, SCHRIFT * 1.2)
		if not box.encloses(flaeche) or belegt.any(func(r: Rect2): return r.intersects(flaeche)):
			continue
		belegt.append(flaeche)
		if not orte.has(name_):
			orte[name_] = []
		orte[name_].append(mid)
		gesetzt.append(name_)
		c.draw_set_transform(mid, winkel)
		var ursprung := Vector2(-w * 0.5, SCHRIFT * 0.36)
		c.draw_string_outline(f, ursprung, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, SCHRIFT, 4, Color(0.05, 0.07, 0.1, 0.95))
		c.draw_string(f, ursprung, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, SCHRIFT, Color(1.0, 0.96, 0.82))
		c.draw_set_transform(Vector2.ZERO, 0.0)
	return gesetzt
