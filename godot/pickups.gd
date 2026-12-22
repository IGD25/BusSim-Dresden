extends Node3D
## Nitro zum Einsammeln: Flaschen liegen auf befahrbaren Straßen, der Tank füllt sich nicht mehr von selbst.
## Freie Fahrt: je 300-m-Feld eine Flasche. Nach dem Einsammeln liegt sie 60 s später an anderer Stelle im Feld.
## Alle Rechner berechnen dieselben Stellen aus denselben Straßen; übers Netz geht nur, wer welche genommen hat.
## Rennen: eigene Flaschen entlang der Strecke (statt der freien), jede gibt es nur einmal.
## Im LAN entscheidet der Spieler mit der kleinsten Nummer, wer eine Flasche bekommt.

const Terrain = preload("res://terrain.gd")
const NetScript = preload("res://net.gd")

const CELL := 300.0
const STEP := 40.0            # Abstand der möglichen Stellen auf einer Straße
const RESPAWN_MS := 60000
const AMOUNT := 25.0          # Prozent des Tanks je Flasche
const SHOW_R := 700.0         # Flaschen nur in der Nähe als Modell
const RACE_FIRST := 300.0     # erste Flasche im Rennen nach so vielen Metern
const RACE_STEP := 400.0

var main
var net
var spots: Dictionary = {}       # Vector2i Feld -> PackedVector3Array mögliche Stellen
var gen: Dictionary = {}         # Feld -> wie oft dort schon eingesammelt wurde
var ready_ms: Dictionary = {}    # Feld -> ab wann die nächste Flasche liegt
var race_spots: Array = []       # Vector3 je Rennflasche
var race_taken: Dictionary = {}  # Vector2i(Rennkennung, Nummer) -> true
var race_id := 0                 # 0 = kein Rennen
var nodes: Dictionary = {}       # Schlüssel (Feld oder int) -> Node3D
var asked: Dictionary = {}       # Schlüssel -> ms der letzten Anfrage beim Schiedsrichter
var collected := 0               # eigene Flaschen (Anzeige und Tests)
var _mesh: Mesh
var _cap: Mesh
var _t := 0.0
var _refresh := 0.0


func setup(m, n, traffic) -> void:
	main = m
	net = n
	for e in range(traffic.e_from.size()):
		var a: Vector2 = traffic.node_xy[traffic.e_from[e]]
		var b: Vector2 = traffic.node_xy[traffic.e_to[e]]
		var l: float = a.distance_to(b)
		if l < 1.0:
			continue
		var d: Vector2 = (b - a) / l
		var right := Vector2(-d.y, d.x)
		var s: float = minf(STEP * 0.5, l * 0.5)
		while s < l:
			var p: Vector2 = a + d * s + right * (float(traffic.e_hw[e]) * 0.45)
			var key := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
			if not spots.has(key):
				spots[key] = PackedVector3Array()
			var list: PackedVector3Array = spots[key]
			list.append(Vector3(p.x, Terrain.road_y(p.x, p.y, traffic.e_br[e] == 1), p.y))
			spots[key] = list
			s += STEP
	var bottle := CylinderMesh.new()
	bottle.top_radius = 0.35
	bottle.bottom_radius = 0.35
	bottle.height = 1.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.6, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.55, 1.0)
	mat.emission_energy_multiplier = 2.0
	bottle.material = mat
	_mesh = bottle
	var cap := CylinderMesh.new()
	cap.top_radius = 0.14
	cap.bottom_radius = 0.14
	cap.height = 0.3
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.9, 0.9, 0.95)
	cm.metallic = 0.8
	cap.material = cm
	_cap = cap


func spot(key: Vector2i) -> Vector3:
	var list: PackedVector3Array = spots[key]
	var n: int = list.size()
	var g: int = int(gen.get(key, 0))
	var i: int = posmod(hash([key.x, key.y, g]), n)
	# nach dem Einsammeln sicher an anderer Stelle
	if g > 0 and n > 1 and i == posmod(hash([key.x, key.y, g - 1]), n):
		i = (i + 1) % n
	return list[i]


func lying(key: Vector2i) -> bool:
	return Time.get_ticks_msec() >= int(ready_ms.get(key, 0))


## Liegende Flaschen als Liste von Orten (große Karte)
func all_spots() -> Array:
	var out: Array = []
	if race_id != 0:
		for i in range(race_spots.size()):
			if not race_taken.has(Vector2i(race_id, i)):
				out.append(race_spots[i])
		return out
	for key in spots:
		var p: Vector3 = spot(key)
		if lying(key):
			out.append(p)
	return out


## Rennflaschen entlang der Strecke. Gleiche Strecke = gleiche Stellen auf allen Rechnern.
func set_race(rid: int, route: PackedVector2Array) -> void:
	_clear_nodes()
	race_id = rid
	race_spots.clear()
	var want := RACE_FIRST
	var done := 0.0
	var y: float = Terrain.top(route[0].x, route[0].y) if route.size() > 0 else 0.0
	for i in range(route.size() - 1):
		var a: Vector2 = route[i]
		var b: Vector2 = route[i + 1]
		var l: float = a.distance_to(b)
		while l > 0.0 and done + l >= want:
			var p: Vector2 = a.lerp(b, (want - done) / l)
			y = Terrain.surface(p.x, p.y, y + 6.0)
			race_spots.append(Vector3(p.x, y, p.y))
			want += RACE_STEP
		done += l
		y = Terrain.surface(b.x, b.y, y + 6.0)


func end_race() -> void:
	if race_id != 0:
		_clear_nodes()
		race_id = 0
		race_spots.clear()


## KI-Gegner: nimmt eine Rennflasche mit, wenn er darüber fährt
func ai_take(pos: Vector2) -> bool:
	for i in range(race_spots.size()):
		var k := Vector2i(race_id, i)
		if not race_taken.has(k) and Vector2(race_spots[i].x, race_spots[i].z).distance_to(pos) < 4.5:
			race_taken[k] = true
			_drop_node(i)
			return true
	return false


## Jeden Schritt: Modelle nachführen und prüfen, ob der eigene Bus über eine Flasche fährt
func update(dt: float, bus) -> void:
	_t += dt
	_refresh -= dt
	var bp: Vector3 = bus.global_position
	if _refresh <= 0.0:
		_refresh = 0.5
		_sync_nodes(bp)
	for k in nodes:
		var node: Node3D = nodes[k]
		node.rotation.y = _t * 2.0
		node.position.y = node.get_meta("y") + 1.0 + 0.15 * sin(_t * 3.0)
	if bus.nitro >= 99.5:
		return
	var inv: Transform3D = bus.global_transform.affine_inverse()
	var half_x: float = float(bus.ped_x)
	var half_z: float = float(bus.ped_z)
	for k in nodes.keys():
		var node: Node3D = nodes[k]
		if absf(float(node.get_meta("y")) - bp.y) > 2.5:
			continue
		var lp: Vector3 = inv * Vector3(node.position.x, bp.y, node.position.z)
		if absf(lp.x) < half_x and absf(lp.z) < half_z:
			_want(k, bus)


func _sync_nodes(bp: Vector3) -> void:
	var need: Dictionary = {}
	if race_id != 0:
		for i in range(race_spots.size()):
			if not race_taken.has(Vector2i(race_id, i)) and race_spots[i].distance_to(bp) < SHOW_R:
				need[i] = race_spots[i]
	else:
		var r: int = ceili(SHOW_R / CELL)
		var c := Vector2i(floori(bp.x / CELL), floori(bp.z / CELL))
		for x in range(c.x - r, c.x + r + 1):
			for z in range(c.y - r, c.y + r + 1):
				var key := Vector2i(x, z)
				if spots.has(key) and lying(key):
					var p: Vector3 = spot(key)
					if Vector2(p.x - bp.x, p.z - bp.z).length() < SHOW_R:
						need[key] = p
	for k in nodes.keys():
		if not need.has(k):
			_drop_node(k)
	for k in need:
		if not nodes.has(k):
			var node := Node3D.new()
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh
			node.add_child(mi)
			var top := MeshInstance3D.new()
			top.mesh = _cap
			top.position.y = 0.7
			node.add_child(top)
			var p: Vector3 = need[k]
			node.position = Vector3(p.x, p.y + 1.0, p.z)
			node.set_meta("y", p.y)
			add_child(node)
			nodes[k] = node


func _drop_node(k) -> void:
	if nodes.has(k):
		(nodes[k] as Node).queue_free()
		nodes.erase(k)


func _clear_nodes() -> void:
	for k in nodes.keys():
		_drop_node(k)


# --- Wer bekommt die Flasche? --------------------------------------------------------

## Token des Schiedsrichters: der Spieler mit der kleinsten Nummer (allein: man selbst)
func _referee() -> int:
	var best: int = net.my_token
	var best_nr: int = net.my_number if net.my_number > 0 else 1000
	if net.active:
		for t in net.players:
			var nr: int = int(net.players[t]["number"])
			if nr > 0 and nr < best_nr:
				best_nr = nr
				best = t
	return best


func _want(k, bus) -> void:
	var ref: int = _referee()
	if not net.active or ref == net.my_token:
		_grant(k, race_id, int(gen.get(k, 0)) if race_id == 0 else 0, net.my_token, bus)
		return
	var now := Time.get_ticks_msec()
	if now - int(asked.get(k, -10000)) < 1000:
		return
	asked[k] = now
	net.send_to(ref, [NetScript.NITRO_TAKE, k, race_id, int(gen.get(k, 0)) if race_id == 0 else 0])


## Schiedsrichter: Flasche vergeben, falls sie noch liegt, und es allen sagen
func _grant(k, rid: int, g: int, token: int, bus) -> void:
	if rid == 0:
		if int(gen.get(k, 0)) != g or not lying(k):
			return
	elif race_taken.has(Vector2i(rid, int(k))):
		return
	if net.active:
		net.broadcast([NetScript.NITRO_GOT, k, rid, g, token])
	_taken(k, rid, g, token, bus)


func _taken(k, rid: int, g: int, token: int, bus) -> void:
	if rid == 0:
		gen[k] = g + 1
		ready_ms[k] = Time.get_ticks_msec() + RESPAWN_MS
		if race_id == 0:
			_drop_node(k)
	else:
		race_taken[Vector2i(rid, int(k))] = true
		if race_id == rid:
			_drop_node(int(k))
	if main.bot_mode and token != net.my_token:
		print("NITRO %s (Nr %d): Flasche %s ist weg, ein anderer hat sie" % [net.my_name, net.my_number, str(k)])
	if token == net.my_token:
		bus.nitro = minf(100.0, bus.nitro + AMOUNT)
		collected += 1
		main.toast("Nitro eingesammelt: Tank %.0f %%" % bus.nitro)
		if main.bot_mode:
			print("NITRO %s (Nr %d) bekommt Flasche %s, Tank %.0f %%" % [net.my_name, net.my_number, str(k), bus.nitro])


func on_message(typ: int, from: int, d: Array) -> void:
	if typ == NetScript.NITRO_TAKE:
		if _referee() == net.my_token:
			_grant(d[1], int(d[2]), int(d[3]), from, main.bus)
	elif typ == NetScript.NITRO_GOT:
		_taken(d[1], int(d[2]), int(d[3]), int(d[4]), main.bus)
	elif typ == NetScript.NITRO_SYNC:
		var now := Time.get_ticks_msec()
		for row in d[1]:
			gen[row[0]] = int(row[1])
			ready_ms[row[0]] = now + int(row[2])
		_clear_nodes()


## Neuem Mitspieler den Stand schicken (nur der Schiedsrichter)
func send_state(token: int) -> void:
	if _referee() != net.my_token:
		return
	var rows: Array = []
	for k in gen:
		rows.append([k, int(gen[k]), maxi(0, int(ready_ms.get(k, 0)) - Time.get_ticks_msec())])
	if rows.size() > 0:
		net.send_to(token, [NetScript.NITRO_SYNC, rows])
