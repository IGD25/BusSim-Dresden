extends RefCounted
## Fahrbahnbelag unter dem Fahrzeug: 0 Asphalt, 1 Kopfsteinpflaster, 2 glattes Betonpflaster (OSM "surface").
## Steht in city.json je Straße in den Bits 1 und 2 der Flags. An Kreuzungen gewinnt wie im Stadtbau
## (belag_teile in build_city.py) die größere Straße, bei gleichem Rang der Asphalt.

const Terrain = preload("res://terrain.gd")
const ASPHALT := 0
const KOPFSTEIN := 1
const PFLASTER := 2
const ZELLE := 32.0

var cells: Dictionary = {}     # Zelle -> [[a, b, halbe Breite, Rang, Belag, Brücke], ...], nur wo es Pflaster gibt


static func of(r: Array) -> int:
	return (int(r[5]) >> 1) & 3 if r.size() > 5 else ASPHALT


func setup(roads: Array) -> void:
	cells.clear()
	for pflaster in [true, false]:
		for r in roads:
			var b: int = of(r)
			if (b != ASPHALT) != pflaster:
				continue
			var flat: Array = r[2]
			var hw: float = float(r[4])
			var rang: int = int(r[0]) * 4 + [3, 1, 2][b]
			for i in range(0, flat.size() - 3, 2):
				var p := Vector2(flat[i], flat[i + 1])
				var q := Vector2(flat[i + 2], flat[i + 3])
				var lo := (p.min(q) - Vector2(hw, hw)) / ZELLE
				var hi := (p.max(q) + Vector2(hw, hw)) / ZELLE
				for x in range(floori(lo.x), floori(hi.x) + 1):
					for z in range(floori(lo.y), floori(hi.y) + 1):
						var k := Vector2i(x, z)
						if not cells.has(k):
							if not pflaster:
								continue      # reiner Asphalt braucht keinen Eintrag
							cells[k] = []
						(cells[k] as Array).append([p, q, hw, rang, b, int(r[5]) & 1])


func at(pos: Vector3) -> int:
	var p := Vector2(pos.x, pos.z)
	var list = cells.get(Vector2i((p / ZELLE).floor()))
	if list == null:
		return ASPHALT
	var oben: bool = pos.y > Terrain.at(p.x, p.y) + 2.5      # auf einer Brücke zählt nur die Brücke
	var rang := -1
	var b := ASPHALT
	for s in list:
		if int(s[3]) <= rang or (oben and int(s[5]) == 0):
			continue
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) <= float(s[2]):
			rang = s[3]
			b = s[4]
	return b
