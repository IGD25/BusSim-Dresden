extends Node3D
## Verkehr auf dem echten Straßennetz: Autos und Fußgänger fahren über Kanten des
## OSM-Straßengraphen. An Kreuzungen wird zufällig weitergefahren (nicht gewendet, außer in Sackgassen).

const Veh = preload("res://vehicles.gd")
const Terrain = preload("res://terrain.gd")

var CAR_COUNT := 60
var PED_COUNT := 40
const CAR_COLS := [Color(0.8, 0.1, 0.1), Color(0.92, 0.92, 0.94), Color(0.2, 0.25, 0.35),
		Color(0.1, 0.35, 0.7), Color(0.55, 0.55, 0.5), Color(0.9, 0.8, 0.2)]

var node_index: Dictionary = {}          # OSM-Knoten-ID -> Index
var node_xy := PackedVector2Array()
var e_from := PackedInt32Array()
var e_to := PackedInt32Array()
var e_len := PackedFloat32Array()
var e_hw := PackedFloat32Array()
var e_type := PackedInt32Array()
var e_br := PackedByteArray()            # 1 = Kante gehört zu einer Brückenstraße
var out_edges: Array = []                # je Knoten: Array der ausgehenden Kanten
var cars: Array = []                     # Dictionaries: e, t, v, node, cd
var trams: Array = []                    # Straßenbahnen: e, t, v, sections, hist, odo, cd
var TRAM_COUNT := 10
const TRAM_SEC := 10.6                   # Abstand der Wagenkästen (m)
# Straßenbahn-Graph (eigener Graph aus den Gleisen)
var tn_index: Dictionary = {}
var tn_xy := PackedVector2Array()
var te_from := PackedInt32Array()
var te_to := PackedInt32Array()
var te_len := PackedFloat32Array()
var tn_out: Array = []
var peds: Array = []                     # Dictionaries: e, t, v, node, cd, side

var rng := RandomNumberGenerator.new()


func build(roads: Array, half_w: Array) -> void:
	for r in roads:
		var t: int = r[0]
		var ow: int = r[1]
		var flat: Array = r[2]
		var ids: Array = r[3]
		var n: int = mini(ids.size(), flat.size() / 2)
		for i in range(n - 1):
			var a: int = _node(ids[i], flat[2 * i], flat[2 * i + 1])
			var b: int = _node(ids[i + 1], flat[2 * i + 2], flat[2 * i + 3])
			if a == b:
				continue
			var hw: float = float(r[4]) if r.size() > 4 else float(half_w[t])
			var br: int = 1 if (r.size() > 5 and (int(r[5]) & 1) != 0) else 0
			_edge(a, b, t, hw, br)
			if ow == 0:
				_edge(b, a, t, hw, br)


func _node(id: int, x: float, z: float) -> int:
	if node_index.has(id):
		return node_index[id]
	var idx: int = out_edges.size()
	node_index[id] = idx
	node_xy.append(Vector2(x, z))
	out_edges.append([])
	return idx


func _edge(a: int, b: int, t: int, hw: float, br: int = 0) -> void:
	var length: float = maxf(node_xy[a].distance_to(node_xy[b]), 0.05)
	var e: int = e_from.size()
	e_from.append(a)
	e_to.append(b)
	e_len.append(length)
	e_hw.append(hw)
	e_type.append(t)
	e_br.append(br)
	out_edges[a].append(e)


func build_trams(lines: Array) -> void:
	for l in lines:
		var flat: Array = l[0]
		var ids: Array = l[1]
		var n: int = mini(ids.size(), flat.size() / 2)
		for i in range(n - 1):
			var a: int = _tnode(ids[i], flat[2 * i], flat[2 * i + 1])
			var b: int = _tnode(ids[i + 1], flat[2 * i + 2], flat[2 * i + 3])
			if a == b:
				continue
			for pair in [[a, b], [b, a]]:
				var e: int = te_from.size()
				te_from.append(pair[0])
				te_to.append(pair[1])
				te_len.append(maxf(tn_xy[pair[0]].distance_to(tn_xy[pair[1]]), 0.05))
				tn_out[pair[0]].append(e)


func _tnode(id: int, x: float, z: float) -> int:
	if tn_index.has(id):
		return tn_index[id]
	var idx: int = tn_out.size()
	tn_index[id] = idx
	tn_xy.append(Vector2(x, z))
	tn_out.append([])
	return idx


## Nächste Gleiskante: möglichst geradeaus (keine Zickzackfahrt über Weichen)
func _tram_next(e: int) -> int:
	var a: int = te_from[e]
	var b: int = te_to[e]
	var outs: Array = tn_out[b]
	var dir: Vector2 = (tn_xy[b] - tn_xy[a]).normalized()
	var best := -2.0
	var be := -1
	for o in outs:
		if te_to[o] == a:
			continue
		var d2: Vector2 = (tn_xy[te_to[o]] - tn_xy[b]).normalized()
		var s: float = dir.dot(d2) + rng.randf() * 0.15
		if s > best:
			best = s
			be = o
	if be < 0 or best < 0.2:
		# Gleisende: umkehren
		for o in outs:
			if te_to[o] == a:
				return o
		return e
	return be


func spawn_all(parent: Node3D) -> void:
	rng.seed = 1234
	for i in range(CAR_COUNT):
		var e: int = _random_edge(1)
		var node := MeshInstance3D.new()
		var kind: int = [0, 0, 1, 1, 2, 3][rng.randi() % 6]
		node.mesh = Veh.car_mesh(kind)
		node.set_surface_override_material(0, Veh.paint(rng.randi()))
		node.layers = 16
		add_child(node)
		var vmax: float = rng.randf_range(7.0, 12.0)
		cars.append({"e": e, "t": rng.randf() * e_len[e], "v": vmax, "vmax": vmax,
				"node": node, "cd": 0.0, "d": Vector2(0.0, -1.0)})
	for i in range(PED_COUNT):
		var e2: int = _random_edge(1)
		var pm: Dictionary = Veh.make_ped(rng)
		var pnode: Node3D = pm["root"]
		add_child(pnode)
		peds.append({"e": e2, "t": rng.randf() * e_len[e2], "v": rng.randf_range(1.0, 1.6),
				"node": pnode, "cd": 0.0, "side": 1.0 if rng.randf() < 0.5 else -1.0,
				"legs": pm["legs"], "arms": pm["arms"], "ph": rng.randf() * TAU})
	if te_from.size() > 0:
		for i in range(TRAM_COUNT):
			var e3: int = rng.randi() % te_from.size()
			var secs: Array = []
			for k in range(3):
				var body := AnimatableBody3D.new()
				body.sync_to_physics = false
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(2.3, 3.2, 10.0 if k > 0 else 10.8)
				cs.shape = box
				cs.position = Vector3(0, 1.7, 0)
				body.add_child(cs)
				var mi := MeshInstance3D.new()
				mi.mesh = Veh.tram_section(k == 0)
				mi.layers = 16
				body.add_child(mi)
				add_child(body)
				secs.append(body)
			var t0: float = rng.randf() * te_len[e3]
			var pa: Vector2 = tn_xy[te_from[e3]]
			var pb: Vector2 = tn_xy[te_to[e3]]
			var dd: Vector2 = (pb - pa).normalized()
			var hp: Vector2 = pa.lerp(pb, t0 / te_len[e3])
			trams.append({"e": e3, "t": t0, "v": 8.0, "vmax": rng.randf_range(9.0, 13.0),
				"sections": secs, "hist": [[60.0, hp - dd * 60.0], [120.0, hp]], "odo": 120.0, "cd": 0.0})
	update(0.0)   # Startpositionen setzen, bevor die erste Trefferprüfung läuft


func _random_edge(min_type: int) -> int:
	var total: int = e_from.size()
	for _i in range(300):
		var e: int = rng.randi() % total
		if e_type[e] >= min_type:
			return e
	return rng.randi() % total


func _next(e: int) -> int:
	var a: int = e_from[e]
	var b: int = e_to[e]
	var outs: Array = out_edges[b]
	if outs.is_empty():
		return _random_edge(1)   # Ausweg-los (Einbahn-Sackgasse): neue Stelle
	var cands: Array = []
	for o in outs:
		if e_to[o] != a:
			cands.append(o)
	if cands.is_empty():
		cands = outs             # Sackgasse: wenden
	return cands[rng.randi() % cands.size()]


func _step(c: Dictionary, dt: float) -> void:
	c["t"] = float(c["t"]) + float(c["v"]) * dt
	var e: int = c["e"]
	var guard := 0
	while float(c["t"]) >= e_len[e] and guard < 4:
		c["t"] = float(c["t"]) - e_len[e]
		e = _next(e)
		guard += 1
	c["e"] = e


## Position auf der Kante e bei Abstand t, seitlich um off nach rechts versetzt.
func _place(e: int, t: float, off: float) -> Array:
	var a: Vector2 = node_xy[e_from[e]]
	var b: Vector2 = node_xy[e_to[e]]
	var length: float = e_len[e]
	var f: float = clampf(t / length, 0.0, 1.0)
	var p: Vector2 = a.lerp(b, f)
	var d: Vector2 = (b - a) / length
	var right := Vector2(-d.y, d.x)
	p += right * off
	return [Vector3(p.x, 0.0, p.y), d]


func update(dt: float, bus_pos: Vector3 = Vector3(1.0e6, 0.0, 1.0e6)) -> void:
	var bp := Vector2(bus_pos.x, bus_pos.z)
	for c in cars:
		# Vor dem Bus auf der eigenen Spur bremsen, sonst wieder beschleunigen
		var cp := Vector2(c["node"].position.x, c["node"].position.z)
		var cd: Vector2 = c["d"]
		var to: Vector2 = bp - cp
		var ahead: float = to.dot(cd)
		var lateral: float = absf(to.dot(Vector2(-cd.y, cd.x)))
		if ahead > 0.0 and ahead < 14.0 and lateral < 2.6:
			c["v"] = move_toward(float(c["v"]), 0.0, 12.0 * dt)
		else:
			c["v"] = move_toward(float(c["v"]), float(c["vmax"]), 5.0 * dt)
		_step(c, dt)
		var res: Array = _place(c["e"], c["t"], e_hw[c["e"]] * 0.5)
		var p: Vector3 = res[0]
		var d: Vector2 = res[1]
		c["d"] = d
		var node: Node3D = c["node"]
		_ground(node, p, d, 4.0, e_br[c["e"]] == 1, 0.0)
	for tr in trams:
		_update_tram(tr, dt, bp)
	for pd in peds:
		_step(pd, dt)
		var res2: Array = _place(pd["e"], pd["t"], (e_hw[pd["e"]] + 1.6) * float(pd["side"]))
		var p2: Vector3 = res2[0]
		var d2: Vector2 = res2[1]
		var pnode: Node3D = pd["node"]
		var prev: Vector3 = pnode.position
		if Vector2(prev.x, prev.z).distance_to(Vector2(p2.x, p2.z)) > 15.0:
			p2.y = Terrain.road_y(p2.x, p2.z, e_br[pd["e"]] == 1)
		else:
			p2.y = Terrain.surface(p2.x, p2.z, prev.y - 0.15)
		pnode.position = p2 + Vector3(0.0, 0.15, 0.0)
		pnode.rotation.y = atan2(-d2.x, -d2.y)
		# Laufbewegung: Beine und Arme schwingen gegengleich
		pd["ph"] = fmod(float(pd["ph"]) + dt * float(pd["v"]) * 3.6, TAU)
		var sw: float = sin(float(pd["ph"])) * 0.45
		var legs: Array = pd["legs"]
		var arms: Array = pd["arms"]
		(legs[0] as Node3D).rotation.x = sw
		(legs[1] as Node3D).rotation.x = -sw
		(arms[0] as Node3D).rotation.x = -sw * 0.8
		(arms[1] as Node3D).rotation.x = sw * 0.8


func _update_tram(tr: Dictionary, dt: float, bp: Vector2) -> void:
	var e: int = tr["e"]
	var a: Vector2 = tn_xy[te_from[e]]
	var b: Vector2 = tn_xy[te_to[e]]
	var d: Vector2 = (b - a) / maxf(te_len[e], 0.001)
	var head: Vector2 = a.lerp(b, clampf(float(tr["t"]) / te_len[e], 0.0, 1.0))
	# Vor dem Bus bremsen
	var to: Vector2 = bp - head
	var ahead: float = to.dot(d)
	if ahead > 0.0 and ahead < 22.0 and absf(to.dot(Vector2(-d.y, d.x))) < 3.0:
		tr["v"] = move_toward(float(tr["v"]), 0.0, 4.0 * dt)
	else:
		tr["v"] = move_toward(float(tr["v"]), float(tr["vmax"]), 1.0 * dt)
	var mv: float = float(tr["v"]) * dt
	tr["t"] = float(tr["t"]) + mv
	var guard := 0
	while float(tr["t"]) >= te_len[e] and guard < 6:
		tr["t"] = float(tr["t"]) - te_len[e]
		e = _tram_next(e)
		guard += 1
	tr["e"] = e
	a = tn_xy[te_from[e]]
	b = tn_xy[te_to[e]]
	head = a.lerp(b, clampf(float(tr["t"]) / te_len[e], 0.0, 1.0))
	# Verlauf der Kopfposition merken; Wagenkästen folgen der Spur
	var hist: Array = tr["hist"]
	tr["odo"] = float(tr["odo"]) + mv
	if hist.is_empty() or (hist[hist.size() - 1][1] as Vector2).distance_to(head) > 0.8:
		hist.append([float(tr["odo"]), head])
		while hist.size() > 80:
			hist.pop_front()
	var secs: Array = tr["sections"]
	for k in range(secs.size()):
		var back: float = float(k) * TRAM_SEC
		var p1: Vector2 = _hist_at(hist, float(tr["odo"]) - back, head)
		var p2: Vector2 = _hist_at(hist, float(tr["odo"]) - back - 9.0, p1 - d * 9.0)
		var mid: Vector2 = (p1 + p2) * 0.5
		var dir: Vector2 = (p1 - p2)
		if dir.length() < 0.01:
			dir = d
		var node: Node3D = secs[k]
		_ground(node, Vector3(mid.x, 0.0, mid.y), dir.normalized(), 9.0, false, 0.04)


func _hist_at(hist: Array, odo: float, fallback: Vector2) -> Vector2:
	if hist.is_empty():
		return fallback
	if odo <= float(hist[0][0]):
		# Noch keine Spur: gerade nach hinten verlängern
		if hist.size() >= 2:
			var p0: Vector2 = hist[0][1]
			var p1: Vector2 = hist[1][1]
			var dd: Vector2 = (p1 - p0).normalized()
			return p0 - dd * (float(hist[0][0]) - odo)
		return fallback
	for i in range(hist.size() - 1, 0, -1):
		var o0: float = hist[i - 1][0]
		var o1: float = hist[i][0]
		if odo >= o0 and odo <= o1:
			return (hist[i - 1][1] as Vector2).lerp(hist[i][1], (odo - o0) / maxf(o1 - o0, 0.001))
	return hist[hist.size() - 1][1]


## Fahrzeug auf Gelände oder Brücke setzen und in Fahrtrichtung neigen (Länge l).
## Nach einem Sprung (neue Kante, Start) gilt: Brückenkante -> Deck, sonst Gelände.
func _ground(node: Node3D, p: Vector3, d: Vector2, l: float, on_br: bool, lift: float) -> void:
	var prev: Vector3 = node.position
	var hint: float = prev.y - lift
	if Vector2(prev.x, prev.z).distance_to(Vector2(p.x, p.z)) > 15.0:
		hint = Terrain.road_y(p.x, p.z, on_br)
	var y: float = Terrain.surface(p.x, p.z, hint)
	var hf: float = Terrain.surface(p.x + d.x * l * 0.5, p.z + d.y * l * 0.5, y)
	var hb: float = Terrain.surface(p.x - d.x * l * 0.5, p.z - d.y * l * 0.5, y)
	node.position = Vector3(p.x, y + lift, p.z)
	node.rotation = Vector3(atan2(hf - hb, l), atan2(-d.x, -d.y), 0.0)
