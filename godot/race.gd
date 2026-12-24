extends Node3D
## Rennen (Etappe 11, 12 und 21).
## Rennfelder in der ganzen Stadt, jedes mit eigenem Ziel (FIELD_DEFS). Organisiertes Rennen (fester Preis,
## ohne Einsatz) und Illegales Straßenrennen (jeder zahlt einen Einsatz in den Topf, der Sieger bekommt den Topf).
## Im LAN: Stehen mindestens zwei Spieler 2 s im selben Feld, löst der mit der kleinsten Nummer das
## Rennen aus. Der Rennhost wird zufällig unter den Teilnehmern bestimmt und führt Countdown,
## Zeitnahme, Ziel und Topf. Zeitabgleich über Ping zum Rennhost.
## Allein (oder wenn niemand dazukommt): nach einigen Sekunden im Feld startet ein KI-Gegner.
## Start: Beim Countdown stehen alle Teilnehmer (auch die KI) am selben Startpunkt des Feldes mit derselben
## Richtung und fahren denselben Weg. Bis sie sich getrennt haben, fahren die Busse durcheinander durch
## (Geisterstart), danach gelten wieder normale Zusammenstöße.

const ECON = preload("res://economy.gd")
const Models = preload("res://models.gd")
const Stats = preload("res://stats.gd")
const AI = preload("res://ai_driver.gd")
const BusModel = preload("res://bus_model.gd")
const Terrain = preload("res://terrain.gd")
const NetScript = preload("res://net.gd")
const Records = preload("res://records.gd")
const Account = preload("res://account.gd")

const FIELD_R := 14.0
const READY_TIME := 2.0
const START_WAIT := 2.0
const AI_WAIT := 6.0          # nur für Test-Bots: so lange allein, dann KI-Gegner von selbst
const COUNTDOWN_MS := 7000
const FINISH_R := 22.0
const MAX_TIME := 600.0
const GHOST_SEP := 14.0      # m Abstand, ab dem der Geisterstart für ein Paar endet
const GHOST_MIN_T := 1.5     # s nach dem Start mindestens
# Etappe 39: KI-Gegner nach Klasse. Tempo und Beschleunigung gegenüber Klasse C (Vorschlag)
const AI_KLASSE := {"D": [0.88, 0.85], "C": [1.0, 1.0], "B": [1.12, 1.35], "A": [1.25, 1.8], "S": [1.4, 2.4]}
const FIELD_BLOCK := 15.0    # s nach einem Rennen, in denen Rennfelder nicht reagieren (Ziel liegt oft neben einem Feld)
const AI_BOOST_S := 2.5     # s Schub der KI je Nitro-Flasche (Vorschlag)
# Rennfelder: [Art (1 organisiert, 2 illegal), Start (ungefähr, x/z), Name des Starts, Ziel (ungefähr), Name des Ziels]
# Die Nummer eines Feldes (id) ist seine Position in dieser Liste + 1 und geht so auch ins Netz.
const FIELD_DEFS := [
	[1, Vector2(-395.0, 1105.0), "Hauptbahnhof", Vector2(412.7, -1156.7), "Albertplatz"],
	[2, Vector2(-470.0, 1135.0), "Hauptbahnhof", Vector2(412.7, -1156.7), "Albertplatz"],
	[2, Vector2(400.0, -1420.0), "Albertplatz", Vector2(-412.8, 1189.6), "Hauptbahnhof"],
	[2, Vector2(-460.0, 116.0), "Postplatz", Vector2(1061.6, 428.9), "Straßburger Platz"],
	[2, Vector2(507.5, 1414.4), "Großer Garten", Vector2(-477.4, 41.3), "Postplatz"],
	[2, Vector2(-2446.6, 995.4), "Löbtau", Vector2(89.6, 92.8), "Altmarkt"],
	[2, Vector2(5207.1, -354.0), "Körnerplatz", Vector2(7911.5, -1245.6), "Bühlau"],
	[2, Vector2(-673.7, 3424.5), "Südhöhe", Vector2(-412.8, 1189.6), "Hauptbahnhof"],
	[1, Vector2(4492.2, -159.5), "Schillerplatz", Vector2(255.9, 68.5), "Pirnaischer Platz"],
]

enum { NONE, SYNC, COUNT, RUN, FINISHED }

var main
var net
var traffic
var fields: Array = []      # [{id, kind, pos, name, finish, finish_name, route, yaw}]
var finish := Vector3.ZERO
var finish_name := "Albertplatz"
var finish_node: Node3D
var my_field := 0           # Nummer des Rennfeldes, in dem ich bereit stehe (0 = keins)
var in_field := 0
var field_t := 0.0
var stable_t := 0.0
var alone_t := 0.0
var ai_auto := false        # Etappe 26: KI nur auf Wunsch (Taste K). true nur für Bots und Tests
var race: Dictionary = {}   # aktives Rennen, an dem ich teilnehme
var hosting: Dictionary = {}  # Rennen, die ich als Rennhost führe: id -> Daten
var state := NONE
var ai: Dictionary = {}     # KI-Gegner: driver, node, finished_t
var route := PackedVector2Array()
var proposed_ids: Dictionary = {}
var last_result := ""
var ghosts: Array = []       # Tokens der Mitspieler, die gerade durchlässig sind (Geisterstart)
var field_block := 0.0
# Einladung zum Rennen (LAN): Taste I lädt alle ein, Taste J nimmt an
const INVITE_TIME := 20.0
# Eigene Rennen (Etappe 28): Art 3, ohne Geld, nur Bestzeit. Start und Ziel auf der großen Karte gesetzt.
const CUSTOM_KIND := 3
const CUSTOM_MIN := 400.0     # m Luftlinie Start–Ziel mindestens
const CUSTOM_KEEP := 5        # so viele eigene Strecken bleiben gespeichert
const CUSTOM_FILE := "strecken.dat"
var custom_defs: Array = []   # eigene Strecken: [sx, sz, fx, fz, Startname, Zielname]
var last_rank := 0            # Platz in der Bestenliste beim letzten Rennen (für Tests)
var invite: Dictionary = {}  # {fid, name, until_ms}
var invites_sent := 0
var invites_accepted := 0


func setup(m, n, tr, city) -> void:
	main = m
	net = n
	traffic = tr
	var taken: Array = []
	for i in range(FIELD_DEFS.size()):
		var dfn: Array = FIELD_DEFS[i]
		var ni: int = _nearest_free(tr, dfn[1], 4, taken)
		var fi: int = AI.nearest_node(tr, dfn[3], 4)
		if ni < 0 or fi < 0:
			push_warning("Rennfeld %d ohne Straße" % (i + 1))
			continue
		var p2: Vector2 = tr.node_xy[ni]
		taken.append(p2)
		var fpos := Vector3(p2.x, Terrain.at(p2.x, p2.y), p2.y)
		var kind: int = dfn[0]
		var title: String = ("Rennen: " if kind == 1 else "Illegales Rennen: ") + str(dfn[2]) + " → " + str(dfn[4])
		var sub: String = ("Preis %d €" % int(ECON.RACE_PRIZE)) if kind == 1 else ("Einsatz %d €" % int(ECON.RACE_STAKE))
		var col: Color = Color(0.2, 0.75, 1.0) if kind == 1 else Color(1.0, 0.25, 0.15)
		var node := _field_marker(fpos, col, title, sub)
		fields.append({"id": i + 1, "kind": kind, "pos": fpos, "node": node, "name": title, "start_name": str(dfn[2]),
			"finish": Vector3(tr.node_xy[fi].x, Terrain.at(tr.node_xy[fi].x, tr.node_xy[fi].y), tr.node_xy[fi].y), "finish_name": str(dfn[4])})
	finish_node = _finish_marker(Vector3.ZERO)
	finish_node.visible = false
	_load_custom()
	if not fields.is_empty():
		finish = fields[0]["finish"]
		finish_name = fields[0]["finish_name"]


## Nächster Straßenknoten, der nicht zu nah an einem anderen Rennfeld liegt
func _nearest_free(tr, p: Vector2, min_type: int, taken: Array) -> int:
	var best := 1.0e18
	var bi := -1
	for i in range(tr.node_xy.size()):
		var outs: Array = tr.out_edges[i]
		var ok := false
		for e in outs:
			if tr.e_type[e] >= min_type:
				ok = true
				break
		if not ok:
			continue
		var q: Vector2 = tr.node_xy[i]
		var near := false
		for t in taken:
			if q.distance_to(t) < 60.0:
				near = true
				break
		if near:
			continue
		var d: float = p.distance_squared_to(q)
		if d < best:
			best = d
			bi = i
	return bi


func field_of(fid: int) -> Dictionary:
	for fd in fields:
		if int(fd["id"]) == fid:
			return fd
	return {}


func kind_of(fid: int) -> int:
	var fd: Dictionary = field_of(fid)
	return int(fd.get("kind", 0))


## Weg vom Feld zum Ziel und Startrichtung (beim ersten Bedarf berechnet, auf allen Rechnern gleich)
func prepare_field(fid: int) -> Dictionary:
	var fd: Dictionary = field_of(fid)
	if fd.is_empty() or fd.has("route"):
		return fd
	var fp2: Vector3 = fd["pos"]
	var fin: Vector3 = fd["finish"]
	var rt: PackedVector2Array = AI.find_path(traffic, Vector2(fp2.x, fp2.z), Vector2(fin.x, fin.z), 1)
	fd["route"] = rt
	var yaw := 0.0
	if rt.size() >= 2:
		var ahead: Vector2 = rt[rt.size() - 1]
		for q in rt:
			if q.distance_to(Vector2(fp2.x, fp2.z)) > 15.0:
				ahead = q
				break
		var dv: Vector2 = (ahead - Vector2(fp2.x, fp2.z)).normalized()
		yaw = atan2(-dv.x, -dv.y)
	fd["yaw"] = yaw
	return fd


## Ziel des Feldes aktiv setzen, Bus an den gemeinsamen Startpunkt; gibt den Weg zum Ziel zurück
func _place_at_start(fid: int) -> PackedVector2Array:
	var fd: Dictionary = prepare_field(fid)
	if fd.is_empty():
		return PackedVector2Array()
	finish = fd["finish"]
	finish_name = fd["finish_name"]
	finish_node.position = finish
	main.place_bus(fd["pos"], float(fd["yaw"]))
	main.bus.nitro = main.bus.NITRO_START   # alle starten mit einem Drittel
	main.bus.boost_locked = false
	return fd["route"]


func _set_ghosts(on: bool) -> void:
	if not on:
		for t in ghosts:
			net.set_ghost(int(t), false)
		ghosts = []
		if not ai.is_empty():
			(ai["node"] as CollisionObject3D).collision_layer = 1
			ai["ghost"] = false
		return
	ghosts = []
	if not race.is_empty() and race.has("parts"):
		for t in race["parts"]:
			if int(t) != net.my_token:
				ghosts.append(int(t))
				net.set_ghost(int(t), true)


## Im Rennfeld stehen oft mehrere Busse aufeinander (Einladung, Rennstart): dort durchlässig
func _ghost_in_ring(fd: Dictionary) -> void:
	if fd.is_empty():
		return
	var fp: Vector3 = fd["pos"]
	for t in net.players:
		if ghosts.has(int(t)):
			continue
		var node: Node3D = net.players[t].get("node", null)
		if node != null and Vector2(node.global_position.x - fp.x, node.global_position.z - fp.z).length() < FIELD_R + 2.0:
			ghosts.append(int(t))
			net.set_ghost(int(t), true)


## Nächstes Rennfeld zu einem Punkt
func nearest_field(p: Vector3) -> int:
	var best := 1.0e18
	var fid := 0
	for fd in fields:
		var fp: Vector3 = fd["pos"]
		var d: float = Vector2(fp.x - p.x, fp.z - p.z).length()
		if d < best:
			best = d
			fid = int(fd["id"])
	return fid


## Bus in die Mitte eines Rennfeldes setzen (Einladung)
func _enter_field(fid: int) -> void:
	var fd: Dictionary = prepare_field(fid)
	if fd.is_empty():
		return
	main.place_bus(fd["pos"], float(fd["yaw"]))
	main.on_entered_field()
	field_block = 0.0
	field_t = 0.0
	_ghost_in_ring(fd)


## Taste I: alle im LAN zum Rennen einladen (Feld, in dem man steht, sonst das nächste)
func send_invite() -> void:
	if net == null or not net.active:
		main.toast("Einladen geht nur im LAN.")
		return
	if state != NONE:
		main.toast("Während eines Rennens geht das nicht.")
		return
	var fid: int = in_field
	if fid == 0:
		fid = nearest_field(main.bus.global_position)
		_enter_field(fid)
	var fd: Dictionary = field_of(fid)
	var msg := [NetScript.RACE_INVITE, fid, net.my_name]
	if kind_of(fid) == CUSTOM_KIND:
		msg.append(fd["def"])   # eigene Strecke: die anderen legen das Feld bei sich an
	net.broadcast(msg)
	invites_sent += 1
	print("EINLADUNG %s: an alle, Feld %d" % [net.my_name, fid])
	main.toast("Einladung an alle: %s. Im Ring stehen bleiben." % str(fd.get("name", "Rennen")))


## Taste J: Einladung annehmen
func accept_invite() -> bool:
	if invite.is_empty() or state != NONE or main.state != main.ST_ROUND:
		return false
	var fid: int = int(invite["fid"])
	invite = {}
	_enter_field(fid)
	invites_accepted += 1
	print("EINLADUNG %s: angenommen, Feld %d" % [net.my_name, fid])
	var msg := "Im Rennfeld. Kurz stehen bleiben, gleich geht's los."
	if kind_of(fid) == 2 and main.money < ECON.RACE_STAKE:
		msg = "Im Rennfeld, aber zu wenig Geld für den Einsatz (%d €)." % int(ECON.RACE_STAKE)
	main.toast(msg)
	return true


## Geisterstart beenden, sobald sich die Busse getrennt haben (auch nach dem Rennen, z. B. im Ziel)
func _update_ghosts() -> void:
	if ghosts.is_empty() and (ai.is_empty() or not bool(ai.get("ghost", false))):
		return
	if state == RUN:
		var run_s: float = float(Time.get_ticks_msec() - _local_start_ms()) / 1000.0
		if run_s < GHOST_MIN_T:
			return
	elif state != NONE:
		return
	var bp: Vector3 = main.bus.global_position
	for t in ghosts.duplicate():
		var pl: Dictionary = net.players.get(int(t), {})
		var node: Node3D = pl.get("node", null)
		if node == null or Vector2(node.global_position.x - bp.x, node.global_position.z - bp.z).length() > GHOST_SEP:
			net.set_ghost(int(t), false)
			ghosts.erase(t)
	if not ai.is_empty() and bool(ai.get("ghost", false)):
		var an: Node3D = ai["node"]
		if Vector2(an.global_position.x - bp.x, an.global_position.z - bp.z).length() > GHOST_SEP:
			(an as CollisionObject3D).collision_layer = 1
			ai["ghost"] = false


func _field_marker(p: Vector3, col: Color, title: String, sub: String) -> Node3D:
	var root := Node3D.new()
	root.position = p
	add_child(root)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = FIELD_R - 0.5
	tm.outer_radius = FIELD_R
	tm.rings = 48
	tm.ring_segments = 6
	ring.mesh = tm
	ring.scale = Vector3(1.0, 0.15, 1.0)
	ring.position.y = 0.2
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.5
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	var lbl := Label3D.new()
	lbl.text = title + "\n" + sub
	lbl.font_size = 64
	lbl.pixel_size = 0.02
	lbl.outline_size = 14
	lbl.modulate = col.lightened(0.4)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 7.0, 0.0)
	lbl.visibility_range_end = 600.0
	root.add_child(lbl)
	return root


func _finish_marker(p: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = p
	add_child(root)
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.6
	cm.height = 80.0
	col.mesh = cm
	col.position.y = 40.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 1.0, 1.0, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.9, 0.95, 1.0)
	m.emission_energy_multiplier = 1.2
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	col.material_override = m
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(col)
	var lbl := Label3D.new()
	lbl.text = "ZIEL " + finish_name
	lbl.font_size = 72
	lbl.pixel_size = 0.03
	lbl.outline_size = 16
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = Vector3(0.0, 12.0, 0.0)
	root.add_child(lbl)
	return root


func is_racing() -> bool:
	return state != NONE


## Text für das HUD (leer, wenn nichts anzuzeigen ist)
func hud_text() -> String:
	var bus = main.bus
	match state:
		NONE:
			if in_field == 0:
				if not invite.is_empty():
					var left_s: float = float(int(invite["until_ms"]) - Time.get_ticks_msec()) / 1000.0
					var fdi: Dictionary = field_of(int(invite["fid"]))
					return "%s lädt zum Rennen ein: %s.  J = annehmen (%d s)" % [str(invite["name"]), str(fdi.get("name", "Rennen")), int(ceilf(maxf(left_s, 0.0)))]
				return ""
			var nm: String = str(field_of(in_field).get("name", "Rennen"))
			if kind_of(in_field) == 2 and main.money < ECON.RACE_STAKE:
				return "%s: zu wenig Geld für den Einsatz (%d €)" % [nm, int(ECON.RACE_STAKE)]
			if absf(bus.speed) > 2.0:
				return "%s: anhalten, um teilzunehmen" % nm
			if field_t < READY_TIME:
				return "%s: bereit in %.0f s ..." % [nm, ceilf(READY_TIME - field_t)]
			var others: int = _ready_count(in_field) - 1
			var rec: String = Records.best_text("race", rkey(in_field))
			nm += "  (Klasse %s%s)" % [main.my_klasse, ", Bestzeit " + rec if rec != "" else ""]
			var fremd: Array = _other_klasse()
			if others <= 0 and not fremd.is_empty():
				return "%s: %s warten in anderer Klasse. Organisiert fährt jede Klasse für sich.  K = KI" % [nm, ", ".join(fremd)]
			if others > 0:
				return "%s: %d Fahrer bereit, Start gleich" % [nm, others + 1]
			if ai_auto:
				return "%s: warte auf Mitspieler. KI-Gegner in %.0f s" % [nm, ceilf(maxf(0.0, AI_WAIT - alone_t))]
			return "%s: warte auf Mitspieler (%d s).  K = gegen die KI fahren   I = alle einladen" % [nm, int(alone_t)]
		SYNC:
			return "Rennen wird vorbereitet (Zeitabgleich) ..."
		COUNT:
			var left: float = float(_local_start_ms() - net_now()) / 1000.0
			return "Start in %d" % int(ceilf(maxf(left, 0.0)))
		RUN:
			var d: float = Vector2(bus.global_position.x - finish.x, bus.global_position.z - finish.z).length()
			var t: float = float(net_now() - _local_start_ms()) / 1000.0
			var txt := "RENNEN  Ziel %s: %d m   Zeit %d:%02d" % [finish_name, int(d), int(t) / 60, int(t) % 60]
			if race.get("kind", 1) == 2:
				txt += "   Topf %d €" % int(race.get("pot", 0))
			return txt
		FINISHED:
			return "Im Ziel. Warte auf das Ergebnis ..."
	return ""


func net_now() -> int:
	return Time.get_ticks_msec()


func _local_start_ms() -> int:
	return int(race.get("t_start", 0)) - int(race.get("offset", 0))


func _ready_count(kind: int) -> int:
	var n := 1 if my_field == kind else 0
	if net and net.active:
		var now: int = net.now_ms()
		for t in net.players:
			var pl: Dictionary = net.players[t]
			if int(pl["field"]) == kind and now - int(pl["last_ms"]) < 1500 and _same_klasse(kind, int(t)):
				n += 1
	return n


## Organisierte Rennen laufen je Klasse: Es starten nur Fahrer mit derselben Leistungsklasse zusammen.
## Illegale und eigene Rennen sind für alle offen. Kein Teil und kein Fahrzeug ist verboten.
func _same_klasse(fid: int, tok: int) -> bool:
	return kind_of(fid) != 1 or net.klasse_of(tok) == main.my_klasse


## Mitspieler, die im selben organisierten Feld warten, aber in anderer Klasse: ["Anna (A)", ...]
func _other_klasse() -> Array:
	var out: Array = []
	if net and net.active and kind_of(my_field) == 1:
		for t in net.players:
			if int(net.players[t]["field"]) == my_field and not _same_klasse(my_field, int(t)):
				out.append("%s (%s)" % [str(net.players[t]["name"]), net.klasse_of(int(t))])
	return out


func update(dt: float) -> void:
	var bus = main.bus
	# Feld erkennen
	in_field = 0
	field_block = maxf(0.0, field_block - dt)
	if state == NONE and main.state == main.ST_ROUND and field_block <= 0.0:
		for f in fields:
			var fp: Vector3 = f["pos"]
			if Vector2(bus.global_position.x - fp.x, bus.global_position.z - fp.z).length() < FIELD_R:
				in_field = int(f["id"])
	if in_field != 0 and absf(bus.speed) < 2.0 and (kind_of(in_field) != 2 or main.money >= ECON.RACE_STAKE):
		field_t += dt
	else:
		field_t = 0.0
	my_field = in_field if field_t >= READY_TIME else 0
	bus.set_meta("field", my_field)
	if not invite.is_empty() and (Time.get_ticks_msec() > int(invite["until_ms"]) or state != NONE):
		invite = {}
	if in_field != 0 and net and net.active:
		_ghost_in_ring(field_of(in_field))
	if state == NONE:
		_try_start(dt)
	_update_race(dt)
	_update_ai(dt)
	_update_ghosts()
	_update_hosting()


func _try_start(dt: float) -> void:
	if my_field == 0:
		stable_t = 0.0
		alone_t = 0.0
		return
	var cands: Array = [[net.my_number if net and net.active else 0, net.my_token if net and net.active else 0]]
	if net and net.active:
		var now: int = net.now_ms()
		for t in net.players:
			var pl: Dictionary = net.players[t]
			if int(pl["field"]) == my_field and now - int(pl["last_ms"]) < 1500 and int(pl["number"]) > 0 and _same_klasse(my_field, int(t)):
				cands.append([int(pl["number"]), int(t)])
	if cands.size() >= 2 and net.my_number > 0:
		alone_t = 0.0
		cands.sort_custom(func(x, y): return x[0] < y[0])
		if int(cands[0][1]) != net.my_token:
			stable_t = 0.0
			return
		stable_t += dt
		if stable_t < START_WAIT:
			return
		stable_t = -30.0
		var parts: Array = []
		for c in cands:
			parts.append(int(c[1]))
		var host_tok: int = parts[randi() % parts.size()]
		var id: int = randi()
		var d := [NetScript.RACE_PROPOSE, id, my_field, parts, host_tok]
		for t in parts:
			if int(t) != net.my_token:
				net.send_to(int(t), d)
		on_message(NetScript.RACE_PROPOSE, net.my_token, d)
	else:
		stable_t = 0.0
		alone_t += dt
		if ai_auto and alone_t >= AI_WAIT:
			alone_t = 0.0
			_start_ai_race(my_field)


## Taste K im Ring: Rennen gegen die KI bestätigen (Etappe 26). false, wenn es gerade nicht geht
func start_ai_wanted() -> bool:
	if state != NONE or my_field == 0 or _ready_count(my_field) > 1:
		return false
	alone_t = 0.0
	_start_ai_race(my_field)
	return state != NONE


## Nachrichten aus dem Netz (und lokal ausgelöste)
func on_message(typ: int, from: int, d: Array) -> void:
	match typ:
		NetScript.RACE_PROPOSE:
			var id: int = int(d[1])
			if proposed_ids.has(id):
				return
			proposed_ids[id] = true
			var parts: Array = d[3]
			var host_tok: int = int(d[4])
			if host_tok == net.my_token:
				hosting[id] = {"kind": kind_of(int(d[2])), "field": int(d[2]), "parts": parts.duplicate(), "go_at": net.now_ms() + 900,
					"sent_go": false, "finishes": {}, "first_ms": 0, "t_start": 0, "pot": 0, "done": false}
			if not parts.has(net.my_token) or state != NONE or main.walk.walking or not main.walk.delivery.is_empty():
				return
			race = {"id": id, "kind": kind_of(int(d[2])), "field": int(d[2]), "parts": parts, "host": host_tok, "offset": 0, "pings": [],
				"paid": false, "pot": 0, "ai": false}
			print("RENNEN %s: Vorschlag %d, Feld %d, %d Teilnehmer, Rennhost %s" % [net.my_name, id, int(d[2]), parts.size(), "ich" if host_tok == net.my_token else str(host_tok)])
			state = SYNC
			main.bus.controlled = false
			race["imp"] = main.bus.impacts
			if host_tok != net.my_token:
				for i in range(5):
					get_tree().create_timer(0.12 * i).timeout.connect(func(): net.send_to(host_tok, [NetScript.PING, net.now_ms()]))
			main.toast("Rennen! Teilnehmer: %d. Gleich geht's los." % parts.size())
		NetScript.PONG:
			if state == SYNC or state == COUNT:
				var t0: int = int(d[1])
				var th: int = int(d[2])
				var t1: int = net.now_ms()
				var rtt: int = t1 - t0
				var pings: Array = race["pings"]
				pings.append([rtt, th - (t0 + t1) / 2])
				pings.sort_custom(func(x, y): return x[0] < y[0])
				race["offset"] = int(pings[0][1])
		NetScript.RACE_GO:
			if race.is_empty() or int(d[1]) != int(race["id"]):
				return
			race["t_start"] = int(d[2])
			race["pot"] = int(d[3])
			print("RENNEN %s: Start um Host-Zeit %d, Uhrabweichung %d ms, Topf/Preis %d €" % [net.my_name, int(d[2]), int(race["offset"]), int(d[3])])
			state = COUNT
			main.bus.controlled = false
			route = _place_at_start(int(race["field"]))
			main.pickups.set_race(int(race["id"]), route)
			if route.size() < 2:
				route = AI.find_path(traffic, Vector2(main.bus.global_position.x, main.bus.global_position.z), Vector2(finish.x, finish.z), 1)
			_set_ghosts(true)
			print("RENNEN %s: Startpunkt (%.1f, %.1f), Richtung %.2f, Weg %d Punkte, durchlässig für %d Mitspieler" % [net.my_name,
				main.bus.global_position.x, main.bus.global_position.z, main.bus.rotation.y, route.size(), ghosts.size()])
			finish_node.visible = true
		NetScript.RACE_FINISH:
			var id2: int = int(d[1])
			if hosting.has(id2):
				var h: Dictionary = hosting[id2]
				if not h["finishes"].has(int(d[2])):
					h["finishes"][int(d[2])] = [int(d[3]), str(d[4])]
					if int(h["first_ms"]) == 0:
						h["first_ms"] = net.now_ms()
		NetScript.RACE_LEAVE:
			var id3: int = int(d[1])
			if hosting.has(id3):
				(hosting[id3]["parts"] as Array).erase(from)
		NetScript.RACE_RESULT:
			_on_result(d)
		NetScript.RACE_INVITE:
			if d.size() > 3 and d[3] is Array and field_of(int(d[1])).is_empty():
				var cd: Array = d[3]
				if cd.size() >= 6:
					var nf: int = add_custom(Vector2(float(cd[0]), float(cd[1])), Vector2(float(cd[2]), float(cd[3])), str(cd[4]), str(cd[5]), false)
					if main.bot_mode:
						print("EINLADUNG %s: eigene Strecke bekommen, Feld %d (gesendet %d), %s → %s" % [net.my_name, nf, int(d[1]), str(cd[4]), str(cd[5])])
			if state != NONE or field_of(int(d[1])).is_empty():
				return
			invite = {"fid": int(d[1]), "name": str(d[2]).substr(0, 20), "until_ms": Time.get_ticks_msec() + int(INVITE_TIME * 1000.0)}
			main.on_invite(invite)
		NetScript.RACE_ABORT:
			if not race.is_empty() and int(d[1]) == int(race["id"]):
				_abort_local(str(d[2]))
		NetScript.TOW:
			if d.size() >= 2:
				main.on_towed(str(d[1]).substr(0, 20))
		NetScript.RECORD:
			# Bestenliste eines Mitspielers: [RECORD, Liste, Schlüssel, Eintrag]
			if d.size() >= 4 and d[3] is Dictionary and str(d[1]) in ["race", "line"]:
				var e: Dictionary = d[3]
				if e.has("t") and e.has("name"):
					var rk: int = Records.add(str(d[1]), str(d[2]).substr(0, 80), {"t": float(e["t"]), "name": str(e["name"]).substr(0, 20),
						"veh": int(e.get("veh", 0)), "vn": str(e.get("vn", "")).substr(0, 24), "date": str(e.get("date", "")).substr(0, 10),
						"score": int(e.get("score", 0)), "safe": float(e.get("safe", 0.0))}, not main.no_save)
					if main.bot_mode:
						print("BESTENLISTE %s: von %s bekommen: %s %.1f s, Platz %d, Liste jetzt %d Einträge" % [str(main.acc["name"]), str(e["name"]), str(d[2]), float(e["t"]), rk, Records.top(str(d[1]), str(d[2])).size()])


func _update_hosting() -> void:
	if not net or not net.active:
		return
	var now: int = net.now_ms()
	for id in hosting.keys():
		var h: Dictionary = hosting[id]
		if h["done"]:
			continue
		if not h["sent_go"] and now >= int(h["go_at"]):
			h["sent_go"] = true
			h["t_start"] = now + COUNTDOWN_MS
			h["pot"] = int(ECON.RACE_STAKE) * (h["parts"] as Array).size() if int(h["kind"]) == 2 else (int(ECON.RACE_PRIZE) if int(h["kind"]) == 1 else 0)
			var d := [NetScript.RACE_GO, id, h["t_start"], h["pot"]]
			for t in h["parts"]:
				if int(t) != net.my_token:
					net.send_to(int(t), d)
			on_message(NetScript.RACE_GO, net.my_token, d)
			continue
		if not h["sent_go"]:
			continue
		var fin: Dictionary = h["finishes"]
		if not fin.is_empty() and now - int(h["first_ms"]) > 1500:
			var best_t := 1 << 62
			var best_tok := 0
			var best_name := ""
			for t in fin:
				if int(fin[t][0]) < best_t:
					best_t = int(fin[t][0])
					best_tok = int(t)
					best_name = str(fin[t][1])
			h["done"] = true
			var secs: float = float(best_t - int(h["t_start"])) / 1000.0
			var d2 := [NetScript.RACE_RESULT, id, best_tok, best_name, int(h["pot"]), int(h["kind"]), secs]
			net.broadcast(d2)
			on_message(NetScript.RACE_RESULT, net.my_token, d2)
		elif now - int(h["t_start"]) > int(MAX_TIME * 1000.0):
			h["done"] = true
			var d3 := [NetScript.RACE_ABORT, id, "Zeit abgelaufen"]
			net.broadcast(d3)
			on_message(NetScript.RACE_ABORT, net.my_token, d3)


func _update_race(_dt: float) -> void:
	if state == NONE or race.is_empty():
		return
	var bus = main.bus
	if race.get("ai", false):
		return
	match state:
		SYNC:
			bus.speed = move_toward(bus.speed, 0.0, 5.0 * _dt)
		COUNT:
			bus.speed = 0.0
			if net.now_ms() >= _local_start_ms():
				state = RUN
				bus.controlled = true
				if int(race["kind"]) == 2 and not race["paid"]:
					main.money -= ECON.RACE_STAKE
					race["paid"] = true
				print("RENNEN %s: LOS (lokal %d, Geld jetzt %d €)" % [net.my_name, net.now_ms(), int(main.money)])
				main.stat_add("races", 1)
				main.toast("LOS!")
		RUN:
			if Vector2(bus.global_position.x - finish.x, bus.global_position.z - finish.z).length() < FINISH_R:
				state = FINISHED
				_record(float(net.now_ms() - _local_start_ms()) / 1000.0)
				var t_host: int = net.now_ms() + int(race["offset"])
				print("RENNEN %s: im Ziel nach %.1f s" % [net.my_name, float(net.now_ms() - _local_start_ms()) / 1000.0])
				var d := [NetScript.RACE_FINISH, race["id"], net.my_token, t_host, net.my_name]
				if int(race["host"]) == net.my_token:
					on_message(NetScript.RACE_FINISH, net.my_token, d)
				else:
					net.send_to(int(race["host"]), d)


func _on_result(d: Array) -> void:
	var winner: int = int(d[2])
	var wname: String = str(d[3])
	var prize: int = int(d[4])
	var kind: int = int(d[5])
	var secs: float = float(d[6])
	var mine: bool = not race.is_empty() and int(d[1]) == int(race["id"])
	print("RENNEN %s: Ergebnis Rennen %d: Sieger %s, %d €, Zeit %.1f s%s" % [net.my_name if net else "-", int(d[1]), wname, prize, secs, " (meins)" if mine else ""])
	var what: String = "Topf" if kind == 2 else "Preis"
	if mine:
		if winner == net.my_token:
			main.money += prize
			main.stat_add("wins", 1)
			last_result = "Gewonnen! %s: +%d € (Zeit %d:%02d)" % [what, prize, int(secs) / 60, int(secs) % 60] if prize > 0 else "Gewonnen! (Zeit %d:%02d)" % [int(secs) / 60, int(secs) % 60]
			last_result += _perfekt()
		else:
			last_result = "%s hat gewonnen (Zeit %d:%02d)." % [wname, int(secs) / 60, int(secs) % 60] + ("" if prize <= 0 else " Du bekommst diesmal nichts.")
		if last_rank > 0:
			last_result += "  ·  Deine Zeit: Platz %d in der Bestenliste" % last_rank
		main.toast(last_result)
		main.save_now()
		_end_race()
	else:
		main.toast("Rennen: %s gewinnt %d €" % [wname, prize])


func _abort_local(reason: String) -> void:
	print("RENNEN %s: abgebrochen (%s), Einsatz bezahlt: %s" % [net.my_name if net else "-", reason, str(race.get("paid", false))])
	if race.get("paid", false):
		main.money += ECON.RACE_STAKE
		main.toast("Rennen abgebrochen (%s). Einsatz zurück." % reason)
	else:
		main.toast("Rennen abgebrochen (%s)." % reason)
	_end_race()


func _end_race() -> void:
	# Durchlässige Mitspieler bleiben es, bis sie getrennt sind (sonst Zusammenstoß im Ziel)
	field_block = FIELD_BLOCK
	race = {}
	state = NONE
	main.pickups.end_race()
	main.bus.set_tune_perf(true)
	route = PackedVector2Array()
	finish_node.visible = false
	main.bus.controlled = main.state == main.ST_ROUND
	field_t = 0.0
	alone_t = 0.0
	_clear_ai()


## Mitspieler hat das Spiel verlassen
func on_peer_left(tok: int) -> void:
	for id in hosting:
		(hosting[id]["parts"] as Array).erase(tok)
	if race.is_empty() or race.get("ai", false):
		return
	if int(race["host"]) == tok and state != NONE:
		_abort_local("Rennhost hat das Spiel verlassen")


## Aufgeben: Einsatz bleibt im Topf
func give_up() -> void:
	if state == NONE:
		return
	if not race.get("ai", false) and int(race.get("host", 0)) != net.my_token:
		net.send_to(int(race["host"]), [NetScript.RACE_LEAVE, race["id"]])
	main.toast("Rennen aufgegeben.")
	_end_race()


## KI-Gegner -------------------------------------------------------------------

func _start_ai_race(fid: int) -> void:
	var bus = main.bus
	var kind: int = kind_of(fid)
	route = _place_at_start(fid)
	if route.size() < 2:
		main.toast("Kein Weg zum Ziel gefunden.")
		return
	var drv = AI.new()
	# KI startet am selben Punkt wie der Spieler (Geisterstart, bis beide getrennt sind)
	var sp: Vector3 = bus.global_position
	var kf: Array = AI_KLASSE[main.my_klasse]
	var ai_model: int = _ai_model(main.my_klasse)
	drv.setup(route, Vector2(sp.x, sp.z), bus.rotation.y, (19.0 if kind == 1 else 21.0) * float(kf[0]))
	drv.accel *= float(kf[1])
	drv.a_lat = (bus.a_lat_max + 0.2) * clampf(float(Models.base(ai_model)["grip"]), 0.7, 1.8)   # KI lenkt so gut wie ihr Fahrzeug
	var m: Dictionary = BusModel.make({"a": Color(0.85, 0.1, 0.1), "b": Color(0.1, 0.1, 0.1), "c": Color(1, 1, 1), "pattern": 5, "metal": 0.4, "rough": 0.25}, ai_model)
	var node: Node3D = m["root"]
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = m["box"]
	cs.shape = box
	cs.position = Vector3(0, float(m["box_y"]), 0)
	body.add_child(cs)
	body.add_child(node)
	var tag := Label3D.new()
	tag.text = "KI-Gegner (%s)" % main.my_klasse
	tag.font_size = 56
	tag.pixel_size = 0.012
	tag.outline_size = 12
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, float(m["tag_y"]), 0)
	body.add_child(tag)
	add_child(body)
	body.global_position = sp
	body.rotation.y = bus.rotation.y
	body.collision_layer = 0
	ai = {"driver": drv, "node": body, "model": m, "finished_ms": 0, "ghost": true}
	print("RENNEN gegen KI: Startpunkt Spieler (%.1f, %.1f), KI (%.1f, %.1f), gleiche Richtung %s" % [bus.global_position.x, bus.global_position.z, sp.x, sp.z, str(is_equal_approx(drv.yaw, bus.rotation.y))])
	var pot: int = int(ECON.AI_RACE_PRIZE) if kind == 1 else (int(ECON.RACE_STAKE) * 2 if kind == 2 else 0)
	race = {"id": randi(), "kind": kind, "field": fid, "ai": true, "t_start": Time.get_ticks_msec() + 5000, "offset": 0,
		"paid": false, "pot": pot}
	main.pickups.set_race(maxi(1, int(race["id"])), route)
	state = COUNT
	bus.controlled = false
	race["imp"] = bus.impacts
	finish_node.visible = true
	main.toast("Rennen gegen die KI! Ziel: %s%s" % [finish_name, "  (Klasse %s)" % main.my_klasse])


func _update_ai(dt: float) -> void:
	if ai.is_empty() or not race.get("ai", false):
		return
	var bus = main.bus
	var now := Time.get_ticks_msec()
	var drv = ai["driver"]
	match state:
		COUNT:
			bus.speed = 0.0
			if now >= _local_start_ms():
				state = RUN
				bus.controlled = true
				if int(race["kind"]) == 2:
					main.money -= ECON.RACE_STAKE
					race["paid"] = true
				main.stat_add("races", 1)
				main.toast("LOS!")
		RUN:
			# Die KI sammelt mit: eine Flasche gibt ihr so lange Schub wie ein Viertel Tank
			var boost_left: float = float(ai.get("boost", 0.0))
			if main.pickups.ai_take(drv.pos):
				boost_left = AI_BOOST_S
				ai["pickups"] = int(ai.get("pickups", 0)) + 1
			if boost_left > 0.0:
				if not ai.has("vmax"):
					ai["vmax"] = drv.vmax
					ai["accel"] = drv.accel
				drv.vmax = float(ai["vmax"]) * 1.25
				drv.accel = float(ai["accel"]) * 2.5
				ai["boost"] = maxf(0.0, boost_left - dt)
			elif ai.has("vmax"):
				drv.vmax = float(ai["vmax"])
				drv.accel = float(ai["accel"])
			drv.step(dt)
			if drv.done and int(ai["finished_ms"]) == 0:
				ai["finished_ms"] = now
			if Vector2(bus.global_position.x - finish.x, bus.global_position.z - finish.z).length() < FINISH_R:
				var secs: float = float(now - _local_start_ms()) / 1000.0
				var won: bool = int(ai["finished_ms"]) == 0
				var pot: int = int(race["pot"])
				_record(secs)
				if won:
					main.money += pot
					main.stat_add("wins", 1)
					last_result = "Gegen die KI gewonnen! +%d € (Zeit %d:%02d)" % [pot, int(secs) / 60, int(secs) % 60] if pot > 0 else "Gegen die KI gewonnen! (Zeit %d:%02d)" % [int(secs) / 60, int(secs) % 60]
					last_result += _perfekt()
				else:
					last_result = "Die KI war schneller. Zeit %d:%02d" % [int(secs) / 60, int(secs) % 60]
				if last_rank > 0:
					last_result += "  ·  Platz %d in der Bestenliste" % last_rank
				main.toast(last_result)
				main.save_now()
				_end_race()
				return
			if now - _local_start_ms() > int(MAX_TIME * 1000.0):
				_abort_local("Zeit abgelaufen")
				return
	if ai.is_empty():
		return
	var body: Node3D = ai["node"]
	body.global_position = Vector3(drv.pos.x, drv.y, drv.pos.y)
	var tl: Vector2 = Terrain.tilt(body.global_position, drv.yaw, 6.2, 2.2)
	body.rotation = Vector3(tl.x, drv.yaw, tl.y)
	var m: Dictionary = ai["model"]
	ai["spin"] = fmod(float(ai.get("spin", 0.0)) - drv.speed * dt / 0.5, TAU)
	for w in m["wheels"]:
		(w as Node3D).rotation.x = ai["spin"]
	for p in m["pivots"]:
		(p as Node3D).rotation.y = drv.steer * 0.5


func _clear_ai() -> void:
	if not ai.is_empty():
		(ai["node"] as Node).queue_free()
	ai = {}


## Bestenliste -------------------------------------------------------------------

## Schlüssel eines Feldes in der Bestenliste: feste Felder "F1".."F9", eigene Strecken nach Lage. Dahinter die
## Leistungsklasse (Etappe 39), in der Freien Werkstatt eine eigene Liste
func rkey(fid: int, kl := "") -> String:
	if kl == "":
		kl = main.my_klasse + (" frei" if main.garage.is_free() else "")
	var fd: Dictionary = field_of(fid)
	return "%s/%s" % [str(fd["rkey"]) if fd.has("rkey") else "F%d" % fid, kl]


## KI-Gegner: ein Fahrzeug derselben Klasse, wenn möglich auch Bus gegen Bus oder PKW gegen PKW
func _ai_model(kl: String) -> int:
	var gut: Array = []
	var alle: Array = []
	for i in range(Models.LIST.size()):
		if Stats.klasse(i, {}) == kl:
			alle.append(i)
			if Models.is_bus(i) == Models.is_bus(main.bus.vehicle):
				gut.append(i)
	if not gut.is_empty():
		return gut[randi() % gut.size()]
	return alle[randi() % alle.size()] if not alle.is_empty() else 0


## Perfektes Rennen (PKW, zählt für Diamant): gewonnen ohne einen Unfall. Eigene Strecken zählen nicht.
func _perfekt() -> String:
	if int(race.get("kind", 3)) == 3 or main.bus.impacts != int(race.get("imp", -1)) or Models.is_bus(main.bus.vehicle):
		return ""
	return "  ·  " + main.garage.add_perfect(main.bus.vehicle) if not main.garage.is_free() else ""


## Eigene Zeit eintragen und im LAN an alle schicken
func _record(secs: float) -> void:
	last_rank = 0
	if race.is_empty() or secs <= 0.0:
		return
	var fid: int = int(race.get("field", 0))
	var e := {"t": snappedf(secs, 0.1), "name": str(main.acc["name"]).substr(0, 20), "veh": int(main.bus.vehicle), "vn": str(main.garage.name_of(main.bus.vehicle)), "date": Records.today()}
	last_rank = Records.add("race", rkey(fid), e, not main.no_save)
	if main.bot_mode:
		print("BESTENLISTE %s: eigene Zeit %.1f s auf %s, Platz %d" % [str(main.acc["name"]), secs, rkey(fid), last_rank])
	if net and net.active:
		net.broadcast([NetScript.RECORD, "race", rkey(fid), e])


## Eigene Rennen ------------------------------------------------------------------

func _custom_file() -> String:
	return Account.folder().path_join(CUSTOM_FILE)


func _load_custom() -> void:
	if main.no_save:
		return
	var r: Dictionary = Account.load_blob(_custom_file())
	if r["ok"] and r["data"].get("list") is Array:
		for cd in r["data"]["list"]:
			if cd is Array and cd.size() >= 6:
				add_custom(Vector2(float(cd[0]), float(cd[1])), Vector2(float(cd[2]), float(cd[3])), str(cd[4]), str(cd[5]), false)


func _save_custom() -> void:
	if main.no_save:
		return
	Account.save_blob(_custom_file(), {"list": custom_defs})


## Eigene Strecke anlegen. Gibt die Feldnummer zurück, 0 wenn es nicht geht (Text in main.toast).
## mine = selbst angelegt (wird gespeichert); false = von einer Einladung oder aus der Datei
func add_custom(s: Vector2, f: Vector2, sname: String, fname: String, mine: bool) -> int:
	if s.distance_to(f) < CUSTOM_MIN:
		if mine:
			main.toast("Start und Ziel liegen zu nah beieinander (mindestens %d m)." % int(CUSTOM_MIN))
		return 0
	# Dieselbe Strecke gibt es schon (z. B. zweite Einladung): dasselbe Feld
	for fd0 in fields:
		var d0: Array = fd0.get("def", [])
		if d0.size() >= 4 and Vector2(float(d0[0]), float(d0[1])).distance_to(s) < 1.0 and Vector2(float(d0[2]), float(d0[3])).distance_to(f) < 1.0:
			return int(fd0["id"])
	var taken: Array = []
	for fd in fields:
		taken.append(Vector2((fd["pos"] as Vector3).x, (fd["pos"] as Vector3).z))
	var ni: int = _nearest_free(traffic, s, 2, taken)
	var fi: int = AI.nearest_node(traffic, f, 2)
	if ni < 0 or fi < 0:
		if mine:
			main.toast("Dort ist keine Straße.")
		return 0
	var sp: Vector2 = traffic.node_xy[ni]
	var fp: Vector2 = traffic.node_xy[fi]
	var key: String = "C%d,%d>%d,%d" % [int(round(sp.x)), int(round(sp.y)), int(round(fp.x)), int(round(fp.y))]
	for fd in fields:
		if str(fd.get("rkey", "")) == key:
			return int(fd["id"])
	var fid: int = 100 + absi(hash(key)) % 150
	while not field_of(fid).is_empty():
		fid = 100 + (fid - 99) % 150
	var title: String = "Eigenes Rennen: %s → %s" % [sname, fname]
	var fpos := Vector3(sp.x, Terrain.at(sp.x, sp.y), sp.y)
	var node := _field_marker(fpos, Color(0.3, 0.95, 0.35), title, "ohne Geld, nur Bestzeit")
	var cdef: Array = [snappedf(s.x, 0.1), snappedf(s.y, 0.1), snappedf(f.x, 0.1), snappedf(f.y, 0.1), sname, fname]
	var fd2 := {"id": fid, "kind": CUSTOM_KIND, "pos": fpos, "node": node, "name": title, "start_name": sname,
		"finish": Vector3(fp.x, Terrain.at(fp.x, fp.y), fp.y), "finish_name": fname, "rkey": key, "def": cdef}
	fields.append(fd2)
	prepare_field(fid)
	if (fd2["route"] as PackedVector2Array).size() < 2:
		fields.erase(fd2)
		node.queue_free()
		if mine:
			main.toast("Kein Weg vom Start zum Ziel gefunden.")
		return 0
	if mine:
		custom_defs.append(cdef)
		while custom_defs.size() > CUSTOM_KEEP:
			var old: Array = custom_defs.pop_front()
			_remove_custom_def(old)
		_save_custom()
	elif not custom_defs.has(cdef) and not main.no_save:
		custom_defs.append(cdef)
		_save_custom()
	return fid


func _remove_custom_def(cd: Array) -> void:
	for fd in fields:
		if fd.get("def", []) == cd:
			if fd.has("node"):
				(fd["node"] as Node).queue_free()
			fields.erase(fd)
			return


## Länge des Weges zum Ziel in Metern
func route_length(fid: int) -> float:
	var fd: Dictionary = prepare_field(fid)
	var rt: PackedVector2Array = fd.get("route", PackedVector2Array())
	var l := 0.0
	for i in range(1, rt.size()):
		l += rt[i - 1].distance_to(rt[i])
	return l
