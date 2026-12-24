extends Node3D
## Kraftstoff (Etappe 36): Tank, Verbrauch, Tankstellen und Ladesäulen an ihren echten Orten (OpenStreetMap, ohne Marken).
## Ein Kilometer im Spiel zählt beim Sprit wie ZEITRAFFER Kilometer, sonst müsste man nie tanken.
## Leerer Tank: nur noch Schritttempo. In Rennen und bei der Probefahrt wird nichts verbraucht, vor einer Linie
## tankt der Betriebshof voll und bucht den Preis ab. Alle Zahlen sind Vorschläge.

const Terrain = preload("res://terrain.gd")
const Stats = preload("res://stats.gd")
const ECON = preload("res://economy.gd")

const ZEITRAFFER := 10.0
const RADIUS := 13.0
const FILL_S := 7.0            # s für einen ganzen Tank
const COAST := 0.35            # Verbrauch ohne Gas
const NITRO := 2.2             # Verbrauch mit Nitro
const IDLE := 0.0004           # Anteil des Tanks je Minute im Stand
const WARN := 0.15
const KREDIT := 0.1            # ohne Geld füllt der Tankwart so viel auf (niemand bleibt liegen)

var main
var orte: Array = []           # [Vector3 Haltepunkt, art, Node3D oder null]
var level := 1.0               # Tankinhalt 0 bis 1
var tank := 300.0
var v100 := 40.0
var strom := false
var filling := false
var paid := 0.0
var near := -1
var warned := false
var on := true
var _t := 0.0


func setup(m, traffic) -> void:
	main = m
	if not FileAccess.file_exists("res://data/tankstellen.json"):
		return
	# Straßen nach 120-m-Feldern sortieren, sonst dauert die Suche je Säule zu lange
	var grid: Dictionary = {}
	for e in range(traffic.e_from.size()):
		if traffic.e_br[e] == 1:
			continue
		var c: Vector2 = ((traffic.node_xy[traffic.e_from[e]] as Vector2).lerp(traffic.node_xy[traffic.e_to[e]], 0.5) / 120.0).floor()
		if not grid.has(c):
			grid[c] = []
		(grid[c] as Array).append(e)
	for r in JSON.parse_string(FileAccess.get_file_as_string("res://data/tankstellen.json")):
		var p := Vector2(float(r[0]), float(r[1]))
		var best := 90.0
		var at := Vector3.INF
		# Haltepunkt an der nächsten Straße, rechts neben der Fahrbahnmitte
		var kandidaten: Array = []
		for gx in [-1.0, 0.0, 1.0]:
			for gz in [-1.0, 0.0, 1.0]:
				kandidaten.append_array(grid.get((p / 120.0).floor() + Vector2(gx, gz), []))
		for e in kandidaten:
			var a: Vector2 = traffic.node_xy[traffic.e_from[e]]
			var b: Vector2 = traffic.node_xy[traffic.e_to[e]]
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
			var d: float = q.distance_to(p)
			if d < best:
				best = d
				var side: Vector2 = (p - q).normalized() if d > 0.5 else Vector2.ZERO
				q += side * minf(float(traffic.e_hw[e]) * 0.55, d)
				at = Vector3(q.x, Terrain.at(q.x, q.y), q.y)
		if at != Vector3.INF:
			orte.append([at, int(r[2]), null, best])


## Tank des aktuellen Fahrzeugs übernehmen (nach Fahrzeug- oder Teilewechsel)
func refresh() -> void:
	var v: int = int(main.bus.vehicle)
	var f: Dictionary = Stats.fuel(v, main.bus.tuning)
	tank = f["tank"]
	v100 = f["v100"]
	strom = f["strom"]
	if not main.walk.delivery.is_empty():
		level = main.walk.delivery["fuel"]
	else:
		level = clampf(float((main.acc["fuel"] as Dictionary).get(v, 1.0)), 0.0, 1.0)
	main.bus.fuel_ok = level > 0.0


func store() -> void:
	if not main.walk.delivery.is_empty():
		main.walk.delivery["fuel"] = level
		return
	main.acc["fuel"][int(main.bus.vehicle)] = level


func km_left() -> float:
	return level * tank / v100 * 100.0 / ZEITRAFFER


func unit_price() -> float:
	return ECON.KWH if strom else ECON.LITER


func price_full() -> float:
	return (1.0 - level) * tank * unit_price()


## Vor einer Linie: Betriebshof tankt voll
func depot() -> float:
	var c: float = minf(price_full(), main.money)
	main.money -= c
	level = 1.0
	main.bus.fuel_ok = true
	store()
	return c


## Taste F: tanken anfangen oder aufhören
func toggle() -> String:
	if filling:
		filling = false
		return "Getankt für %d €" % int(ceilf(paid))
	if near < 0:
		return "Hier ist keine %s. Auf der Karte (M) sind sie eingezeichnet." % ("Ladesäule" if strom else "Tankstelle")
	if (int(orte[near][1]) == 1) != strom:
		return "Dein Fahrzeug braucht eine %s." % ("Ladesäule" if strom else "Tankstelle mit Zapfsäule")
	if absf(main.bus.speed) > 0.6:
		return "Zum Tanken anhalten."
	if level > 0.995:
		return "Der %s ist voll." % ("Akku" if strom else "Tank")
	filling = true
	paid = 0.0
	return "%s ..." % ("Lädt" if strom else "Tankt")


func update(dt: float, bus, racing: bool) -> void:
	_t -= dt
	var bp: Vector3 = bus.global_position
	if _t <= 0.0:
		_t = 0.4
		near = -1
		for i in range(orte.size()):
			var o: Array = orte[i]
			var d: float = Vector2(o[0].x - bp.x, o[0].z - bp.z).length()
			if d < RADIUS and (near < 0 or (int(o[1]) == 1) == strom):
				near = i
			if d < 450.0 and o[2] == null:
				o[2] = _saeule(o[0], int(o[1]))
			elif d > 550.0 and o[2] != null:
				(o[2] as Node).queue_free()
				o[2] = null
	if filling:
		if absf(bus.speed) > 0.6 or near < 0 or level >= 1.0:
			filling = false
			main.toast("%s für %d €" % ["Geladen" if strom else "Getankt", int(ceilf(paid))])
			store()
			main.save_now()
		else:
			var add: float = minf(dt / FILL_S, 1.0 - level)
			var cost: float = add * tank * unit_price()
			if main.money < cost:
				if level < KREDIT:
					level = KREDIT
					main.toast("Kein Geld? Der Tankwart hilft dir mit ein paar Litern aus.")
				else:
					main.toast("Dein Geld ist alle.")
				filling = false
			else:
				main.money -= cost
				paid += cost
				level += add
			bus.fuel_ok = level > 0.0
		return
	if not on or racing:
		bus.fuel_ok = true
		return
	var f: float = NITRO if bus.boost_on else (1.0 if bus.gas_on else COAST)
	level = maxf(0.0, level - absf(bus.speed) * dt / 1000.0 * ZEITRAFFER * v100 / 100.0 / tank * f - IDLE * dt / 60.0)
	if level <= 0.0 and bus.fuel_ok:
		main.toast("%s leer! Nur noch Schritttempo bis zur nächsten %s." % ["Akku" if strom else "Tank", "Ladesäule" if strom else "Tankstelle"])
	bus.fuel_ok = level > 0.0
	if level < WARN and not warned:
		warned = true
		main.toast("%s fast leer: noch %d km. %s sind auf der Karte." % ["Akku" if strom else "Tank", int(km_left()), "Ladesäulen" if strom else "Tankstellen"])
	elif level > WARN + 0.1:
		warned = false


## Einfache Säule am Haltepunkt: Zapfsäule rot, Ladesäule grün, mit Schild
func _saeule(p: Vector3, art: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var col: Color = Color(0.85, 0.12, 0.1) if art == 0 else Color(0.1, 0.7, 0.35)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = RADIUS * 0.42
	tm.outer_radius = RADIUS * 0.42 + 0.16
	tm.rings = 48
	tm.ring_segments = 5
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = col
	rm.emission_enabled = true
	rm.emission = col
	rm.emission_energy_multiplier = 1.2
	ring.material_override = rm
	ring.position.y = 0.12
	n.add_child(ring)
	var l := Label3D.new()
	l.text = "TANKSTELLE" if art == 0 else "LADESÄULE"
	l.font_size = 90
	l.pixel_size = 0.014
	l.outline_size = 18
	l.modulate = col.lightened(0.35)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0.0, 6.5, 0.0)
	l.visibility_range_end = 260.0
	n.add_child(l)
	return n
