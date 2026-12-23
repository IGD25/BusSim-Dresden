extends RefCounted
## Teile für das eigene Fahrzeug (Etappe 31, seit Etappe 35 als Liste mit Vor- und Nachteilen).
## Ein neues Teil ist ein neuer Eintrag in PARTS: Preis, Gewicht, Wirkung, ein Satz für Plus und Minus.
## Die Teile wirken in freier Fahrt, bei illegalen und eigenen Rennen. Bei organisierten Rennen fahren
## alle mit Serienwerten (bis Etappe 39 die Klassen bringt).
## Optik (Spoiler, Felgen, Tieferlegung) sehen auch die Mitspieler im LAN.
## Gespeichert im Konto: "tuning" (eingebaute Stufe je Platz) und "parts" (gekaufte "platz:stufe").
## Deshalb: Plätze nicht umsortieren, neue Teile eines Platzes nur hinten anhängen (gilt auch fürs Netz).

# Wirkung ohne Teile. Faktoren, nur "top" ist ein Zuschlag in km/h.
#   accel Beschleunigung · top Höchsttempo · brake Bremse · drain Nitro-Verbrauch · grip Kurvenhaftung
#   roll Wanken · drift Ausbrechen mit der Leertaste · wet Haftung bei Nässe · rough Unruhe (Komfort sinkt
#   schneller) · damage Schaden bei Unfällen
const NEUTRAL := {"accel": 1.0, "top": 0.0, "brake": 1.0, "drain": 1.0, "grip": 1.0, "roll": 1.0,
	"drift": 1.0, "wet": 1.0, "rough": 1.0, "damage": 1.0}

# "vorn": Anteil des Gewichts auf der Vorderachse beim PKW. "kg" gilt für PKW, beim Bus mal Weight.BUS_K.
# Der erste Eintrag jedes Platzes ist immer Serie und kostet nichts. Alle Zahlen sind Vorschläge.
const PARTS := [
	{"key": "motor", "name": "Motor", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Stufe 1", "preis": 1500, "kg": 20.0, "wirkung": {"accel": 1.12, "top": 6.0, "rough": 1.08, "wet": 0.97},
			"plus": "zieht besser, schneller", "minus": "etwas unruhiger, schwerer"},
		{"name": "Stufe 2", "preis": 3500, "kg": 45.0, "wirkung": {"accel": 1.24, "top": 12.0, "rough": 1.18, "wet": 0.94},
			"plus": "zieht kräftig, deutlich schneller", "minus": "unruhig, rutscht eher bei Nässe, schwerer"},
		{"name": "Stufe 3", "preis": 7000, "kg": 80.0, "wirkung": {"accel": 1.36, "top": 18.0, "rough": 1.3, "wet": 0.9},
			"plus": "sehr viel Kraft, höchstes Tempo", "minus": "sehr unruhig, bei Nässe heikel, schwer"},
	]},
	{"key": "bremse", "name": "Bremsen", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Sport", "preis": 1200, "kg": 10.0, "wirkung": {"brake": 1.12, "rough": 1.05},
			"plus": "kürzerer Bremsweg", "minus": "bremst ruppiger, etwas schwerer"},
		{"name": "Rennbremse", "preis": 3000, "kg": 18.0, "wirkung": {"brake": 1.24, "rough": 1.15},
			"plus": "sehr kurzer Bremsweg", "minus": "bremst hart, Fahrgäste mögen das nicht, schwerer"},
	]},
	{"key": "nitro", "name": "Nitro-Tank", "vorn": 0.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Groß", "preis": 1500, "kg": 12.0, "wirkung": {"drain": 0.8, "damage": 1.1},
			"plus": "Nitro hält länger", "minus": "mehr Schaden bei Unfällen, Gewicht im Heck"},
		{"name": "Riesig", "preis": 4000, "kg": 25.0, "wirkung": {"drain": 0.6, "damage": 1.25},
			"plus": "Nitro hält viel länger", "minus": "viel mehr Schaden bei Unfällen, Gewicht im Heck"},
	]},
	{"key": "spoiler", "name": "Spoiler", "vorn": 0.0, "teile": [
		{"name": "Ohne", "preis": 0},
		{"name": "Klein", "preis": 800, "kg": 4.0, "wirkung": {"grip": 1.05, "top": -2.0, "drift": 0.95},
			"plus": "etwas mehr Halt in Kurven", "minus": "etwas weniger Höchsttempo"},
		{"name": "Groß", "preis": 2000, "kg": 10.0, "wirkung": {"grip": 1.1, "top": -5.0, "drift": 0.88},
			"plus": "mehr Halt in Kurven", "minus": "weniger Höchsttempo, driftet schlechter"},
		{"name": "Rennflügel", "preis": 4500, "kg": 16.0, "wirkung": {"grip": 1.15, "top": -9.0, "drift": 0.8},
			"plus": "klebt in Kurven", "minus": "deutlich weniger Höchsttempo, driftet kaum"},
	]},
	{"key": "fahrwerk", "name": "Fahrwerk", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Sport (tiefer)", "preis": 1500, "kg": -4.0, "wirkung": {"roll": 0.7, "grip": 1.03, "rough": 1.15},
			"plus": "straffer in Kurven, weniger Wanken", "minus": "härter für Fahrgäste"},
		{"name": "Tief", "preis": 3000, "kg": -8.0, "wirkung": {"roll": 0.4, "grip": 1.06, "rough": 1.35},
			"plus": "sehr straff, kaum Wanken", "minus": "sehr hart für Fahrgäste"},
	]},
	{"key": "felgen", "name": "Felgen", "vorn": 0.5, "optik": true, "teile": [
		{"name": "Silber", "preis": 0},
		{"name": "Schwarz", "preis": 400},
		{"name": "Rot", "preis": 600},
		{"name": "Gold", "preis": 900},
		{"name": "Chrom", "preis": 1200},
	]},
]
const RIM_COLORS := [Color(0.72, 0.73, 0.75), Color(0.06, 0.06, 0.07), Color(0.8, 0.08, 0.06), Color(0.85, 0.65, 0.18), Color(0.95, 0.95, 0.97)]


static func fresh() -> Dictionary:
	var t := {}
	for p in PARTS:
		t[p["key"]] = 0
	return t


## Platz mit allen Teilen (leer, wenn es ihn nicht gibt)
static func part(key: String) -> Dictionary:
	for p in PARTS:
		if p["key"] == key:
			return p
	return {}


static func level(t: Dictionary, key: String) -> int:
	var p: Dictionary = part(key)
	if p.is_empty():
		return 0
	return clampi(int(t.get(key, 0)), 0, (p["teile"] as Array).size() - 1)


## Einzelnes Teil aus der Liste
static func item(key: String, lv: int) -> Dictionary:
	var p: Dictionary = part(key)
	if p.is_empty():
		return {}
	var list: Array = p["teile"]
	return list[clampi(lv, 0, list.size() - 1)]


## Wirkung aller eingebauten Teile auf das Fahrmodell. perf = false: Serienwerte (organisierte Rennen)
static func effects(t: Dictionary, perf: bool) -> Dictionary:
	var e: Dictionary = NEUTRAL.duplicate()
	if perf:
		for p in PARTS:
			var w: Dictionary = item(p["key"], level(t, p["key"])).get("wirkung", {})
			for k in w:
				if k == "top":
					e["top"] += float(w[k]) / 3.6
				else:
					e[k] *= float(w[k])
	return e


## Kurzer Bauplan-Code, z. B. "M2 B1 N0 S3 F1 R4": zeigt, wie einzigartig das Fahrzeug ist
static func code(t: Dictionary) -> String:
	return "M%d B%d N%d S%d F%d R%d" % [level(t, "motor"), level(t, "bremse"), level(t, "nitro"), level(t, "spoiler"), level(t, "fahrwerk"), level(t, "felgen")]


## Für das Netz: kurze Liste der Stufen
static func pack(t: Dictionary) -> Array:
	var a: Array = []
	for p in PARTS:
		a.append(level(t, p["key"]))
	return a


static func unpack(a) -> Dictionary:
	var t := fresh()
	if a is Array:
		for i in range(mini(a.size(), PARTS.size())):
			t[PARTS[i]["key"]] = int(a[i])
	return t


## Optik ans Modell bauen: Spoiler, Felgenfarbe, Tieferlegung. m = Rückgabe von BusModel.make
static func decorate(m: Dictionary, t: Dictionary) -> void:
	var root: Node3D = m["root"]
	var old: Node = root.get_node_or_null("Tuning")
	if old != null:
		root.remove_child(old)
		old.queue_free()
	var node := Node3D.new()
	node.name = "Tuning"
	root.add_child(node)
	var big: bool = int(m.get("kind", 0)) in [0, 3]
	var zr: float = float(m.get("rear_z", 6.0 if big else 2.4))
	# Bus: Spoiler am Dachende; Auto: auf dem Kofferraumdeckel
	var top_y: float = float(m.get("wing_y", 3.05 if big else 0.92))
	var wing_parent: Node3D = node
	if m.has("joint"):
		# Gelenkbus: Spoiler sitzt am Nachläufer und knickt mit
		var old2: Node = (m["joint"] as Node3D).get_node_or_null("TuningHeck")
		if old2 != null:
			(m["joint"] as Node3D).remove_child(old2)
			old2.queue_free()
		wing_parent = Node3D.new()
		wing_parent.name = "TuningHeck"
		(m["joint"] as Node3D).add_child(wing_parent)
		wing_parent.position.z = -float((m["joint"] as Node3D).position.z)
	var half_w: float = float(m.get("half_w", 1.27 if big else 0.9))
	var s: int = level(t, "spoiler")
	if s > 0:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.08, 0.08, 0.09)
		mat.roughness = 0.4
		var wing_w: float = half_w * 2.0 * (0.8 + 0.1 * s)
		var wing_d: float = 0.25 + 0.12 * s
		var lift: float = (0.08 + 0.12 * s) if big else (0.06 + 0.07 * s)
		var wy: float = top_y + lift
		var wz: float = zr - wing_d * 0.6
		_box(wing_parent, Vector3(wing_w, 0.05, wing_d), Vector3(0.0, wy, wz), mat, Vector3(deg_to_rad(-6.0), 0.0, 0.0))
		for sx in [-0.35, 0.35]:
			_box(wing_parent, Vector3(0.05, lift, 0.12), Vector3(sx * wing_w, top_y + lift * 0.5, wz), mat)
		if s >= 3:
			for sx in [-0.5, 0.5]:
				_box(wing_parent, Vector3(0.04, 0.22, wing_d + 0.05), Vector3(sx * wing_w, wy + 0.06, wz), mat)
	var low: float = 0.05 * level(t, "fahrwerk")
	m["tune_low"] = low
	var rim := StandardMaterial3D.new()
	rim.albedo_color = RIM_COLORS[level(t, "felgen")]
	rim.metallic = 0.85 if level(t, "felgen") != 1 else 0.3
	rim.roughness = 0.25
	for w in m.get("wheels", []):
		for c in (w as Node).get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh:
				var cm: CylinderMesh = (c as MeshInstance3D).mesh
				if cm.top_radius < 0.45 and cm.top_radius > 0.15:
					(c as MeshInstance3D).material_override = rim


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
