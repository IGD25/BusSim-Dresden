extends Node3D
## Verkehr auf dem echten Straßennetz: Autos und Fußgänger fahren über Kanten des
## OSM-Straßengraphen. An Kreuzungen wird zufällig weitergefahren (nicht gewendet, außer in Sackgassen).

const Veh = preload("res://vehicles.gd")
const Terrain = preload("res://terrain.gd")
const Account = preload("res://account.gd")
const CELL := 160.0
const SPAWN_RADIUS := 480.0
const RECYCLE_RADIUS := 550.0
const FALL_RADIUS := 150.0
const FALL_TIME := 0.45
const LEVEL_GAP := 2.5   # Keine Treffer oder Bremsmanöver zwischen Brücke und Straße.

var view: Veh
var cells: Dictionary = {}              # Startkanten nach Stadtviertel
var zebras: Dictionary = {}             # Knotenindex -> Übergang
var center := Vector2.ZERO
var travel := Vector2.ZERO
var target_cars := 0
var target_peds := 0
var refill_timer := 0.0
var gap_timer := 0.0

var node_index: Dictionary = {}          # OSM-Knoten-ID -> Index
var node_xy := PackedVector2Array()
var e_from := PackedInt32Array()
var e_to := PackedInt32Array()
var e_len := PackedFloat32Array()
var e_hw := PackedFloat32Array()
var e_type := PackedInt32Array()
var e_br := PackedByteArray()            # 1 = Kante gehört zu einer Brückenstraße
var out_edges: Array = []                # je Knoten: Array der ausgehenden Kanten
var cars: Array = []                     # Autos: Kante, Weg, Tempo, Lage und Sperrzeit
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
var peds: Array = []                     # Fußgänger: Kante, Weg, Tempo, Seite, Übergang, Sturz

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
	for id in JSON.parse_string(FileAccess.get_file_as_string("res://data/zebras.json")):
		if node_index.has(int(id)):
			zebras[node_index[int(id)]] = true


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


## Der Straßengraph bleibt für die Routenplanung vollständig, auch ohne Verkehr.
func spawn_all(car_count: int, ped_count: int, at: Vector3) -> void:
	rng.seed = 1234
	for e in range(e_from.size()):
		if e_type[e] < 1 or e_len[e] < 3.0:
			continue
		var mid := node_xy[e_from[e]].lerp(node_xy[e_to[e]], 0.5)
		var key := Vector2i((mid / CELL).floor())
		if not cells.has(key):
			cells[key] = []
		cells[key].append(e)
	view = Veh.new()
	add_child(view)
	view.setup(Account.TRAFFIC_MAX)
	_spawn_trams()
	set_counts(car_count, ped_count, at)


## Nur die Differenz hinzufügen oder entfernen. Die Straßenbahnen und der
## verbleibende Verkehr fahren beim Übernehmen der Einstellungen einfach weiter.
func set_counts(car_count: int, ped_count: int, at: Vector3) -> void:
	center = Vector2(at.x, at.z)
	target_cars = clampi(car_count, 0, Account.TRAFFIC_MAX)
	target_peds = clampi(ped_count, 0, Account.TRAFFIC_MAX)
	cars.resize(mini(cars.size(), target_cars))
	peds.resize(mini(peds.size(), target_peds))
	_fill()
	gap_timer = 0.0
	update(0.0, at)


func _fill() -> void:
	while cars.size() < target_cars:
		var c := {"kind": [0, 0, 1, 1, 2, 3][rng.randi() % 6],
				"color": Veh.CAR_COLS[rng.randi() % Veh.CAR_COLS.size()], "vmax": rng.randf_range(7.0, 12.0)}
		if not _place_new(c, false, 24.0):
			break
		cars.append(c)
	while peds.size() < target_peds:
		var pd := {"colors": Veh.outfit(rng), "size": rng.randf_range(0.92, 1.08),
				"v": rng.randf_range(1.0, 1.6), "ph": rng.randf() * TAU}
		if not _place_new(pd, true, 16.0):
			break
		peds.append(pd)


## Start auf einer Straße in der Nähe. Beim Nachfüllen außerhalb der Sichtweite
## bleiben, beim Spielstart auch die Straßen im direkten Umfeld beleben.
func _place_new(agent: Dictionary, walking: bool, minimum: float) -> bool:
	var cell := Vector2i((center / CELL).floor())
	var reach := 1 if minimum < 100.0 and rng.randf() < 0.35 else 3
	for attempt in range(72):
		if attempt == 12:
			reach = 3
		var key := cell + Vector2i(rng.randi_range(-reach, reach), rng.randi_range(-reach, reach))
		if not cells.has(key):
			continue
		var pool: Array = cells[key]
		var e: int = pool[rng.randi() % pool.size()]
		if walking and e_type[e] in [12, 13]:
			continue
		var t := rng.randf() * e_len[e]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var offset := (e_hw[e] + 1.6) * side if walking else e_hw[e] * 0.5
		var point := _place(e, t, offset)
		var pos: Vector3 = point[0]
		var delta := Vector2(pos.x, pos.z) - center
		var dist := delta.length()
		if dist < minimum or dist > SPAWN_RADIUS:
			continue
		# Auf längeren Fahrten zuerst vor dem Bus nach freien Straßen suchen.
		if minimum > 100.0 and attempt < 30 and delta.dot(travel) < 0.0:
			continue
		pos.y = Terrain.road_y(pos.x, pos.z, e_br[e] == 1)
		if not walking and _occupied(pos):
			continue
		agent["e"] = e
		agent["t"] = t
		if walking:
			agent["pos"] = pos + Vector3.UP * 0.15
			agent["side"] = side
			agent["cross"] = 0.0
			agent["fall"] = -1.0
		else:
			agent["xf"] = Transform3D(Basis.IDENTITY, pos)
			agent["d"] = point[1]
			agent["v"] = agent["vmax"]
			agent["limit"] = agent["vmax"]
			agent["cd"] = 0.0
		return true
	return false


func _occupied(pos: Vector3) -> bool:
	for c in cars:
		if (c["xf"] as Transform3D).origin.distance_squared_to(pos) < 6.0 * 6.0:
			return true
	return false


func _spawn_trams() -> void:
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


func _next(e: int, walking: bool) -> int:
	var a: int = e_from[e]
	var b: int = e_to[e]
	var cands: Array = []
	var back := -1
	for o in out_edges[b]:
		if walking and e_type[o] in [0, 12, 13]:
			continue
		if e_to[o] == a:
			back = o
		else:
			cands.append(o)
	return back if cands.is_empty() else cands[rng.randi() % cands.size()]


func _step(c: Dictionary, dt: float, walking: bool) -> void:
	var move := float(c["v"]) * dt
	var e: int = c["e"]
	if walking and c["cross"] > 0.0:
		# Erst die ganze Straßenbreite ablaufen, dann auf dem anderen Gehweg weiter.
		c["cross"] = maxf(0.0, float(c["cross"]) - move)
		if c["cross"] > 0.0:
			return
		c["side"] = -float(c["side"])
		move = 0.0
	c["t"] = float(c["t"]) + move
	for _i in range(6):
		if c["t"] < e_len[e]:
			break
		if walking and move > 0.0 and zebras.has(e_to[e]) and rng.randf() < 0.5:
			c["t"] = e_len[e]
			c["cross"] = 2.0 * (e_hw[e] + 1.6)
			return
		var next := _next(e, walking)
		if next < 0:
			_place_new(c, walking, Veh.PED_RANGE + 40.0 if walking else Veh.CAR_RANGE + 5.0)
			return
		if walking and e_to[next] == e_from[e]:
			c["side"] = -float(c["side"])
		c["t"] = float(c["t"]) - e_len[e]
		e = next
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


## Alle 100 ms die eigene Spur prüfen. Das Raster begrenzt die Suche auf
## die unmittelbare Umgebung, auch wenn beide Regler auf 300 stehen.
func _check_gaps() -> void:
	var grid := {}
	for c in cars:
		var p: Vector3 = c["xf"].origin
		var cell := Vector2i((Vector2(p.x, p.z) / 20.0).floor())
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(c)
	var crossings: Array[Vector3] = []
	for pd in peds:
		if pd["cross"] > 0.0 and pd["fall"] < 0.0:
			var mid := node_xy[e_to[pd["e"]]]
			crossings.append(Vector3(mid.x, pd["pos"].y, mid.y))
	for c in cars:
		var pos: Vector3 = c["xf"].origin
		var d: Vector2 = c["d"]
		var point := Vector2(pos.x, pos.z)
		var cell := Vector2i((point / 20.0).floor())
		var limit: float = c["vmax"]
		for x in range(cell.x - 1, cell.x + 2):
			for z in range(cell.y - 1, cell.y + 2):
				var key := Vector2i(x, z)
				if not grid.has(key):
					continue
				for other in grid[key]:
					var delta: Vector3 = other["xf"].origin - pos
					var to := Vector2(delta.x, delta.z)
					var gap := to.dot(d)
					if gap <= 0.01 or gap > 18.0 or absf(delta.y) >= LEVEL_GAP:
						continue
					if absf(to.cross(d)) < 1.8 and d.dot(other["d"]) > 0.7:
						limit = minf(limit, maxf(0.0, (gap - 6.0) * 0.8 + float(other["v"]) * 0.6))
		for mid in crossings:
			var to := Vector2(mid.x, mid.z) - point
			if absf(mid.y - pos.y) < LEVEL_GAP and absf(to.cross(d)) < 5.0 and to.dot(d) > 0.0 and to.dot(d) < 15.0:
				limit = 0.0
		c["limit"] = limit


func update(dt: float, bus_pos: Vector3) -> void:
	if view == null:
		return
	var bp := Vector2(bus_pos.x, bus_pos.z)
	var jumped := center.distance_squared_to(bp) > 250.0 * 250.0
	travel = (bp - center).normalized() if not jumped and bp.distance_to(center) > dt else Vector2.ZERO
	center = bp
	# Am Stadtrand oder außerhalb der Testkarte gibt es nicht überall Straßen.
	# Fehlende Plätze nur periodisch neu suchen, nicht jeden Frame.
	refill_timer -= dt
	var refill := jumped or refill_timer <= 0.0
	if refill:
		refill_timer = 0.5
		_fill()
	gap_timer -= dt
	if gap_timer <= 0.0 or jumped:
		gap_timer = 0.1
		_check_gaps()
	for c in cars:
		var prev: Vector3 = c["xf"].origin
		if jumped or (refill and prev.distance_squared_to(bus_pos) > RECYCLE_RADIUS * RECYCLE_RADIUS):
			if _place_new(c, false, 24.0 if jumped else Veh.CAR_RANGE + 5.0):
				prev = c["xf"].origin
		var dir: Vector2 = c["d"]
		var to := bp - Vector2(prev.x, prev.z)
		var ahead := to.dot(dir)
		var brake := absf(prev.y - bus_pos.y) < LEVEL_GAP and ahead > 0.0 and ahead < 16.0 and absf(to.cross(dir)) < 2.6
		var target: float = 0.0 if brake else c["limit"]
		c["v"] = move_toward(c["v"], target, (12.0 if target < c["v"] else 5.0) * dt)
		_step(c, dt, false)
		var res := _place(c["e"], c["t"], e_hw[c["e"]] * 0.5)
		var dest: Vector3 = res[0]
		# Beim Abbiegen springt der seitliche Spurversatz. Bis zur neuen Spur
		# fahren und die Karosserie mitdrehen, statt sie in einem Bild zu versetzen.
		var old: Vector3 = c["xf"].origin
		dest.y = old.y
		var next_pos := old.move_toward(dest, 1.5 * float(c["v"]) * dt)
		var heading: Vector2 = c["d"]
		var angle := rotate_toward(heading.angle(), (res[1] as Vector2).angle(), 4.0 * dt)
		c["d"] = Vector2.from_angle(angle)
		c["xf"] = _ground(old, next_pos, c["d"], 4.0, e_br[c["e"]] == 1, 0.0)
	for tr in trams:
		_update_tram(tr, dt, bus_pos)
	for pd in peds:
		var dist: float = pd["pos"].distance_squared_to(bus_pos)
		var radius := FALL_RADIUS if pd["fall"] >= 0.0 else RECYCLE_RADIUS
		if jumped or ((refill or pd["fall"] >= 0.0) and dist > radius * radius):
			_place_new(pd, true, 16.0 if jumped else Veh.PED_RANGE + 40.0)
		if pd["fall"] >= 0.0:
			pd["fall"] = minf(1.0, float(pd["fall"]) + dt / FALL_TIME)
			continue
		_walk(pd, dt)
	view.draw_traffic(cars, peds, bus_pos)


func _walk(pd: Dictionary, dt: float) -> void:
	_step(pd, dt, true)
	var e: int = pd["e"]
	var reach := e_hw[e] + 1.6
	var offset := reach if pd["cross"] == 0.0 else float(pd["cross"]) - reach
	var point := _place(e, pd["t"], offset * float(pd["side"]))
	var p: Vector3 = point[0]
	var d: Vector2 = point[1]
	var lift := 0.15
	if pd["cross"] > 0.0:
		d = Vector2(d.y, -d.x) * float(pd["side"])
		if absf(offset) < e_hw[e]:
			lift = 0.06
	# Auch beim Richtungswechsel am Eck die Strecke zwischen den Gehwegen laufen.
	var prev: Vector3 = pd["pos"]
	p.y = prev.y
	if pd["cross"] == 0.0 and dt > 0.0:
		var step := float(pd["v"]) * dt
		if prev.distance_squared_to(p) > 2.25 * step * step:
			d = Vector2(p.x - prev.x, p.z - prev.z).normalized()
			p = prev.move_toward(p, 1.5 * step)
	p.y = Terrain.surface(p.x, p.z, prev.y) + lift
	pd["pos"] = p
	pd["yaw"] = atan2(-d.x, -d.y)
	pd["ph"] = fmod(float(pd["ph"]) + dt * float(pd["v"]) * 3.6, TAU)


## Ein Sturz ist ein einmaliger Zustandswechsel, auch wenn der Bus darüber steht.
func check_ped_hits(inv: Transform3D, half_x: float, half_z: float, speed: float) -> void:
	if absf(speed) < 0.3:
		return
	for pd in peds:
		if pd["fall"] >= 0.0:
			continue
		var lp: Vector3 = inv * pd["pos"]
		if absf(lp.x) < half_x and absf(lp.z) < half_z and absf(lp.y) < LEVEL_GAP:
			pd["fall"] = 0.0
			var tilt := Terrain.tilt(pd["pos"], pd["yaw"], 2.0, 1.0)
			pd["ground"] = Basis.from_euler(Vector3(tilt.x, pd["yaw"], tilt.y))


func _update_tram(tr: Dictionary, dt: float, bus_pos: Vector3) -> void:
	var e: int = tr["e"]
	var a: Vector2 = tn_xy[te_from[e]]
	var b: Vector2 = tn_xy[te_to[e]]
	var d: Vector2 = (b - a) / maxf(te_len[e], 0.001)
	var head: Vector2 = a.lerp(b, clampf(float(tr["t"]) / te_len[e], 0.0, 1.0))
	# Vor dem Bus bremsen
	var to := Vector2(bus_pos.x, bus_pos.z) - head
	var ahead: float = to.dot(d)
	var same_level := absf(tr["sections"][0].position.y - bus_pos.y) < LEVEL_GAP
	if same_level and ahead > 0.0 and ahead < 22.0 and absf(to.cross(d)) < 3.0:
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
		node.transform = _ground(node.position, Vector3(mid.x, 0.0, mid.y), dir.normalized(), 9.0, false, 0.04)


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
func _ground(prev: Vector3, p: Vector3, d: Vector2, l: float, on_br: bool, lift: float) -> Transform3D:
	var hint: float = prev.y - lift
	if Vector2(prev.x, prev.z).distance_to(Vector2(p.x, p.z)) > 15.0:
		hint = Terrain.road_y(p.x, p.z, on_br)
	var y: float = Terrain.surface(p.x, p.z, hint)
	var hf: float = Terrain.surface(p.x + d.x * l * 0.5, p.z + d.y * l * 0.5, y)
	var hb: float = Terrain.surface(p.x - d.x * l * 0.5, p.z - d.y * l * 0.5, y)
	var rot := Vector3(atan2(hf - hb, l), atan2(-d.x, -d.y), 0.0)
	return Transform3D(Basis.from_euler(rot), Vector3(p.x, y + lift, p.z))
