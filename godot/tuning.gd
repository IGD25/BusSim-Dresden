extends RefCounted
## Tuning (Etappe 31): Teile für das eigene Fahrzeug, in der Garage zu kaufen.
## Leistungsteile (Motor, Bremse, Nitro, Spoiler, Fahrwerk) wirken in freier Fahrt, bei illegalen und
## eigenen Rennen. Bei organisierten Rennen fahren alle mit Serienwerten (Vorschlag, fair).
## Optik (Spoiler, Felgen, Tieferlegung) sehen auch die Mitspieler im LAN.
## Gespeichert im Konto: "tuning" (eingebaute Stufe je Teil) und "parts" (gekaufte "teil:stufe").

# [Schlüssel, Name, [[Stufe, Preis], ...]]. Stufe 0 ist immer Serie und kostet nichts.
const PARTS := [
	["motor", "Motor", [["Serie", 0], ["Stufe 1", 1500], ["Stufe 2", 3500], ["Stufe 3", 7000]]],
	["bremse", "Bremsen", [["Serie", 0], ["Sport", 1200], ["Rennbremse", 3000]]],
	["nitro", "Nitro-Tank", [["Serie", 0], ["Groß", 1500], ["Riesig", 4000]]],
	["spoiler", "Spoiler", [["Ohne", 0], ["Klein", 800], ["Groß", 2000], ["Rennflügel", 4500]]],
	["fahrwerk", "Fahrwerk", [["Serie", 0], ["Sport (tiefer)", 1500], ["Tief", 3000]]],
	["felgen", "Felgen", [["Silber", 0], ["Schwarz", 400], ["Rot", 600], ["Gold", 900], ["Chrom", 1200]]],
]
const RIM_COLORS := [Color(0.72, 0.73, 0.75), Color(0.06, 0.06, 0.07), Color(0.8, 0.08, 0.06), Color(0.85, 0.65, 0.18), Color(0.95, 0.95, 0.97)]


static func fresh() -> Dictionary:
	var t := {}
	for p in PARTS:
		t[p[0]] = 0
	return t


static func part(key: String) -> Array:
	for p in PARTS:
		if p[0] == key:
			return p
	return []


static func level(t: Dictionary, key: String) -> int:
	var p: Array = part(key)
	if p.is_empty():
		return 0
	return clampi(int(t.get(key, 0)), 0, (p[2] as Array).size() - 1)


## Wirkung auf das Fahrmodell. perf = false: Serienwerte (organisierte Rennen)
static func effects(t: Dictionary, perf: bool) -> Dictionary:
	if not perf:
		return {"accel": 1.0, "top": 0.0, "brake": 1.0, "drain": 1.0, "grip": 1.0, "roll": 1.0}
	return {
		"accel": 1.0 + 0.12 * level(t, "motor"),          # Beschleunigung +12 % je Stufe
		"top": 6.0 / 3.6 * level(t, "motor"),             # Höchsttempo +6 km/h je Stufe
		"brake": 1.0 + 0.12 * level(t, "bremse"),         # Bremse +12 % je Stufe
		"drain": 1.0 - 0.2 * level(t, "nitro"),           # Nitro hält 25 % bzw. 67 % länger
		"grip": 1.0 + 0.05 * level(t, "spoiler"),         # Kurvenhaftung +5 % je Stufe
		"roll": 1.0 - 0.3 * level(t, "fahrwerk"),         # weniger Wanken
	}


## Kurzer Bauplan-Code, z. B. "M2 B1 N0 S3 F1 R4": zeigt, wie einzigartig das Fahrzeug ist
static func code(t: Dictionary) -> String:
	return "M%d B%d N%d S%d F%d R%d" % [level(t, "motor"), level(t, "bremse"), level(t, "nitro"), level(t, "spoiler"), level(t, "fahrwerk"), level(t, "felgen")]


## Für das Netz: kurze Liste der Stufen
static func pack(t: Dictionary) -> Array:
	var a: Array = []
	for p in PARTS:
		a.append(level(t, p[0]))
	return a


static func unpack(a) -> Dictionary:
	var t := fresh()
	if a is Array:
		for i in range(mini(a.size(), PARTS.size())):
			t[PARTS[i][0]] = int(a[i])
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
