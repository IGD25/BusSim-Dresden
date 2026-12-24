extends Node
## LAN-Netz (Etappe 9 und 10): Vollvernetzung ohne festen Host.
## - Suche: jeder Rechner meldet sich jede Sekunde per Broadcast auf UDP 7789.
## - Verbindung: ENet über UDP (Spielport 7788). Von zwei Rechnern verbindet sich der mit der kleineren
##   Kennung (token) zum anderen. So gibt es zu jedem Paar genau eine Verbindung.
## - Spieler-Nummer 1 bis 12: kleinste freie Nummer. Bei Gleichstand wählt der mit der größeren Kennung neu.
## - Jeder schickt 15-mal pro Sekunde den Zustand seines Busses an alle (unzuverlässig, Kanal 1).
##   Ereignisse (Chat, Bus-gegen-Bus, Rennen) gehen zuverlässig über Kanal 0.
## - Bus gegen Bus: den Schaden für beide berechnet der Spieler mit der kleineren Nummer (Regel 2).

const Skins = preload("res://skins.gd")
const Tuning = preload("res://tuning.gd")
const Weight = preload("res://weight.gd")
const Stats = preload("res://stats.gd")
const BusModel = preload("res://bus_model.gd")
const Terrain = preload("res://terrain.gd")

const GAME_PORT := 7788
const DISC_PORT := 7789
const ALT_GAME_PORTS := [7801, 7802, 7803, 7804, 7805, 7806, 7807, 7808, 7809, 7810, 7811, 7812]
const ALT_DISC_PORTS := [7790, 7791, 7792, 7793, 7794, 7795, 7796, 7797, 7798, 7799, 7800]
const TAG := "BUSSIM-DD2"
const MAX_PLAYERS := 12
const STATE_RATE := 1.0 / 15.0
const INTERP_DELAY := 120.0      # ms: Fremde Busse werden mit dieser Verzögerung gezeigt (glatt)

enum { HELLO = 1, STATE, CHAT, BUSHIT, NUM, PING, PONG, RACE_PROPOSE, RACE_GO, RACE_FINISH, RACE_RESULT, RACE_ABORT, BYE, RACE_LEAVE, RACE_INVITE, RECORD, TOW, NITRO_TAKE, NITRO_GOT, NITRO_SYNC, PARKING }

signal joined(token: int, pname: String)
signal left(token: int, pname: String)
signal chat_in(pname: String, text: String)
signal bus_hit(rel: float, lp: Vector3)
signal message(type: int, from_token: int, d: Array)
signal number_changed(n: int)

var active := false
var host: ENetConnection          # wartet auf eingehende Verbindungen (Spielport)
var outgoing: Array = []          # je ausgehender Verbindung eine eigene ENetConnection (ENet erlaubt nur eine pro Host)
var disc: PacketPeerUDP
var my_token := 0
var my_name := "Spieler"
var my_skin: Array = []
var my_vehicle := 0              # Nummer in models.gd (im Zustand Bits 16 bis 21)
var my_tuning: Array = []        # Etappe 31: Tuning-Stufen (Optik für die Mitspieler), im HELLO
var my_number := 0
var game_port := GAME_PORT
var disc_port := DISC_PORT
var players: Dictionary = {}      # token -> Dictionary
var peer_token: Dictionary = {}   # ENetPacketPeer -> token
var pending: Dictionary = {}      # token -> ENetPacketPeer (ausgehende Verbindung läuft)
var started_ms := 0
var ann_t := 0.0
var state_t := 0.0
var world: Node3D
var hit_cd: Dictionary = {}
var sent_bytes := 0
var recv_bytes := 0
var stat_t := 0.0
var kbps_out := 0.0
var kbps_in := 0.0
var full := false
var seen: Dictionary = {}          # Kennungen, die sich per Broadcast gemeldet haben (für „Spiel voll“)


func now_ms() -> int:
	return Time.get_ticks_msec()


func start(pname: String, skin_packed: Array) -> String:
	stop()
	my_name = pname.strip_edges().substr(0, 20)
	if my_name == "":
		my_name = "Spieler"
	my_skin = skin_packed
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	my_token = (rng.randi() & 0x3FFFFFFF) * 1073741824 + (rng.randi() & 0x3FFFFFFF) + 1
	host = ENetConnection.new()
	var ok := false
	for p in [GAME_PORT] + ALT_GAME_PORTS:
		if host.create_host_bound("*", p, 16, 2) == OK:
			game_port = p
			ok = true
			break
	if not ok:
		host = null
		return "Netz nicht möglich: Port 7788 ist belegt."
	disc = PacketPeerUDP.new()
	var dok := false
	for p in [DISC_PORT] + ALT_DISC_PORTS:
		if disc.bind(p) == OK:
			disc_port = p
			dok = true
			break
	if not dok:
		disc = null
	else:
		disc.set_broadcast_enabled(true)
	active = true
	started_ms = now_ms()
	my_number = 0
	full = false
	_announce()
	return ""


func stop() -> void:
	if not active:
		return
	_broadcast([BYE], true)
	for c in ([host] if host else []) + outgoing:
		var conn: ENetConnection = c
		conn.flush()
		for p in conn.get_peers():
			p.peer_disconnect_later()
		conn.flush()
		conn.destroy()
	host = null
	outgoing.clear()
	if disc:
		disc.close()
	disc = null
	for t in players.keys():
		_remove_player(t)
	players.clear()
	peer_token.clear()
	pending.clear()
	active = false
	my_number = 0


## true, wenn schon 12 andere Spieler im Netz sind und keiner mit uns verbunden ist
func session_full() -> bool:
	if not active or now_ms() - started_ms < 6000:
		return false
	var n := 0
	for t in seen:
		if now_ms() - int(seen[t]) < 3000:
			n += 1
	return n >= MAX_PLAYERS and players.size() < MAX_PLAYERS - 1


func player_count() -> int:
	return players.size() + 1


func _announce() -> void:
	if disc == null:
		return
	var msg := ("%s|%d|%d|%s" % [TAG, my_token, game_port, my_name.replace("|", "/")]).to_utf8_buffer()
	disc.set_dest_address("255.255.255.255", DISC_PORT)
	disc.put_packet(msg)
	# Für mehrere Instanzen auf einem PC (Tests): auch an die Ersatzports auf diesem Rechner
	for p in [DISC_PORT] + ALT_DISC_PORTS:
		if p == disc_port:
			continue
		disc.set_dest_address("127.0.0.1", p)
		disc.put_packet(msg)


func _poll_discovery() -> void:
	if disc == null:
		return
	while disc.get_available_packet_count() > 0:
		var pkt := disc.get_packet()
		var ip := disc.get_packet_ip()
		var parts := pkt.get_string_from_utf8().split("|")
		if parts.size() < 4 or parts[0] != TAG:
			continue
		var tok := int(parts[1])
		var port := int(parts[2])
		if tok == my_token or tok <= 0:
			continue
		seen[tok] = now_ms()
		if players.has(tok) or pending.has(tok):
			continue
		# Nur der mit der kleineren Kennung baut die Verbindung auf
		if my_token < tok:
			if players.size() + pending.size() >= MAX_PLAYERS - 1:
				continue
			var c := ENetConnection.new()
			if c.create_host(1, 2) != OK:
				continue
			var p: ENetPacketPeer = c.connect_to_host(ip, port, 2, 0)
			if p:
				pending[tok] = p
				peer_token[p] = tok
				outgoing.append(c)
			else:
				c.destroy()


func poll(dt: float, bus) -> void:
	if not active or host == null:
		return
	ann_t -= dt
	if ann_t <= 0.0:
		ann_t = 1.0
		_announce()
	_poll_discovery()
	for c in [host] + outgoing:
		_service(c)
	# Ausgehende Verbindungen ohne Gegenstelle aufräumen
	for c in outgoing.duplicate():
		var conn: ENetConnection = c
		if conn.get_peers().is_empty():
			conn.destroy()
			outgoing.erase(c)
	_pick_number()
	state_t -= dt
	if state_t <= 0.0 and bus != null:
		state_t = STATE_RATE
		_send_state(bus)
	stat_t += dt
	if stat_t >= 2.0:
		var sent := 0
		var recv := 0
		for c in [host] + outgoing:
			sent += (c as ENetConnection).pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
			recv += (c as ENetConnection).pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
		kbps_out = float(sent) / stat_t / 1024.0
		kbps_in = float(recv) / stat_t / 1024.0
		stat_t = 0.0


func _service(c: ENetConnection) -> void:
	for _i in range(200):
		var ev: Array = c.service(0)
		var et: int = ev[0]
		if et == ENetConnection.EVENT_NONE:
			break
		var peer: ENetPacketPeer = ev[1]
		match et:
			ENetConnection.EVENT_CONNECT:
				peer.set_timeout(32, 10000, 30000)
				_send(peer, [HELLO, my_token, my_name, my_skin, my_number, my_tuning], true)
			ENetConnection.EVENT_DISCONNECT:
				_on_disconnect(peer)
			ENetConnection.EVENT_RECEIVE:
				while peer.get_available_packet_count() > 0:
					var pkt := peer.get_packet()
					recv_bytes += pkt.size()
					var d = bytes_to_var(pkt)
					if d is Array and d.size() > 0:
						_on_msg(peer, d)
			ENetConnection.EVENT_ERROR:
				break


func _pick_number() -> void:
	if my_number != 0:
		return
	if now_ms() - started_ms < 1500 and players.size() == 0:
		return
	var used := {}
	for t in players:
		used[int(players[t]["number"])] = true
	for n in range(1, MAX_PLAYERS + 1):
		if not used.has(n):
			my_number = n
			_broadcast([NUM, my_number], true)
			number_changed.emit(my_number)
			return
	full = true


func _send(peer: ENetPacketPeer, d: Array, reliable: bool) -> void:
	if peer == null:
		return
	var b := var_to_bytes(d)
	sent_bytes += b.size()
	peer.send(0 if reliable else 1, b, ENetPacketPeer.FLAG_RELIABLE if reliable else 0)


func _broadcast(d: Array, reliable: bool) -> void:
	for t in players:
		_send(players[t]["peer"], d, reliable)


func send_to(token: int, d: Array) -> void:
	if players.has(token):
		_send(players[token]["peer"], d, true)


func broadcast(d: Array) -> void:
	_broadcast(d, true)


## Leistungsklasse eines Mitspielers (Etappe 39), aus Modell und Teilen berechnet
func klasse_of(tok: int) -> String:
	var pl: Dictionary = players.get(tok, {})
	if pl.is_empty():
		return "C"
	var key: Array = [int(pl.get("veh", 0)), pl.get("tune", [])]
	if pl.get("kl_key", null) != key:
		pl["kl_key"] = key
		pl["kl"] = Stats.klasse(key[0], Tuning.unpack(key[1]))
	return pl["kl"]


## Allen den eigenen Aufbau schicken (nach Umbau, Lack- oder Fahrzeugwechsel)
func send_look() -> void:
	if active:
		_broadcast([HELLO, my_token, my_name, my_skin, my_number, my_tuning], true)


func send_chat(text: String) -> void:
	var t := text.strip_edges().substr(0, 120)
	if t == "":
		return
	_broadcast([CHAT, my_name, t], true)
	chat_in.emit(my_name, t)


func _send_state(bus) -> void:
	if players.is_empty():
		return
	var p: Vector3 = bus.global_position
	var parts: Dictionary = bus.parts
	var flags := 0
	if bus.boost_on:
		flags |= 1
	if bus.braking:
		flags |= 2
	flags |= (int(bus.get_meta("field", 0)) & 255) << 8   # Nummer des Rennfeldes
	if bus.super_t > 0.0:
		flags |= 16          # Extra-Turbo
	flags |= (int(bus.vehicle) & 63) << 16   # Fahrzeug: Nummer in models.gd
	var packet := [STATE, my_number, p.x, p.y, p.z, bus.rotation.y, bus.speed, bus.steer,
		parts["front"], parts["seite"], parts["heck"], parts["motor"], flags, now_ms(), int(bus.get_meta("money", 0)),
		int(bus.get_meta("line", 0))]
	if world and world.walk.walking:
		packet.append(world.walk.position)
		packet.append(world.walk.rotation.y)
	_broadcast(packet, false)


func _on_disconnect(peer: ENetPacketPeer) -> void:
	if not peer_token.has(peer):
		return
	var t: int = peer_token[peer]
	peer_token.erase(peer)
	pending.erase(t)
	if players.has(t):
		var nm: String = players[t]["name"]
		_remove_player(t)
		left.emit(t, nm)


func _on_msg(peer: ENetPacketPeer, d: Array) -> void:
	var typ: int = int(d[0])
	if typ == HELLO:
		if d.size() < 5:
			return
		var tok: int = int(d[1])
		if tok == my_token:
			return
		peer_token[peer] = tok
		pending.erase(tok)
		var is_new := not players.has(tok)
		if is_new:
			players[tok] = {"peer": peer, "name": str(d[2]).substr(0, 20), "skin": d[3], "number": int(d[4]), "tune": d[5] if d.size() > 5 else [],
				"buf": [], "node": null, "field": 0, "money": 0, "last_ms": now_ms()}
			_send(peer, [HELLO, my_token, my_name, my_skin, my_number, my_tuning], true)
			_make_remote(tok)
			joined.emit(tok, players[tok]["name"])
		else:
			players[tok]["peer"] = peer
			players[tok]["number"] = int(d[4])
			# Umbau oder Lackierung geändert: Modell neu bauen
			var tn: Array = d[5] if d.size() > 5 else []
			if tn != players[tok]["tune"] or d[3] != players[tok]["skin"]:
				players[tok]["tune"] = tn
				players[tok]["skin"] = d[3]
				if players[tok]["node"] != null:
					_swap_remote_vehicle(tok, int(players[tok].get("veh", 0)))
		_check_number_conflict(tok)
		return
	if not peer_token.has(peer):
		return
	var from: int = peer_token[peer]
	if not players.has(from):
		return
	var pl: Dictionary = players[from]
	match typ:
		STATE:
			if d.size() < 15:
				return
			pl["number"] = int(d[1])
			pl["last_ms"] = now_ms()
			pl["field"] = (int(d[12]) >> 8) & 255
			pl["money"] = int(d[14])
			pl["line"] = int(d[15]) if d.size() > 15 else 0
			pl["walking"] = d.size() >= 18 and d[16] is Vector3 and d[16].is_finite() and d[17] is float
			if pl["walking"]:
				pl["foot"] = d[16]
				pl["heading"] = d[17]
			var buf: Array = pl["buf"]
			buf.append([now_ms(), Vector3(d[2], d[3], d[4]), float(d[5]), float(d[6]), float(d[7]),
				[float(d[8]), float(d[9]), float(d[10]), float(d[11])], int(d[12])])
			while buf.size() > 12:
				buf.pop_front()
			_check_number_conflict(from)
		NUM:
			pl["number"] = int(d[1])
			_check_number_conflict(from)
		CHAT:
			chat_in.emit(str(d[1]).substr(0, 20), str(d[2]).substr(0, 120))
		BUSHIT:
			bus_hit.emit(float(d[1]), Vector3(float(d[2]), 0.0, float(d[3])))
		PING:
			_send(peer, [PONG, d[1], now_ms()], true)
		BYE:
			var nm: String = pl["name"]
			_remove_player(from)
			peer_token.erase(peer)
			left.emit(from, nm)
		_:
			message.emit(typ, from, d)


func _check_number_conflict(tok: int) -> void:
	if my_number == 0 or not players.has(tok):
		return
	if int(players[tok]["number"]) == my_number and tok < my_token:
		my_number = 0
		_pick_number()


## Fremde Busse ----------------------------------------------------------------

func _make_remote(tok: int) -> void:
	if world == null:
		return
	var pl: Dictionary = players[tok]
	var skin: Dictionary = Skins.unpack(pl["skin"]) if pl["skin"] is Array else Skins.LIST[0]
	var veh: int = int(pl.get("veh", 0))
	var tune: Dictionary = Tuning.unpack(pl.get("tune", []))
	var m: Dictionary = BusModel.make(skin, veh, Tuning.look(tune))
	Tuning.decorate(m, tune)
	var root: Node3D = m["root"]
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var bx: Vector3 = m["box"]
	box.size = Vector3(bx.x, bx.y, bx.z + (0.6 if m["big"] else 0.0))
	cs.shape = box
	cs.position = Vector3(0, float(m["box_y"]), 0)
	cs.name = "Box"
	body.add_child(cs)
	body.add_child(root)
	var tag := Label3D.new()
	tag.text = pl["name"]
	tag.font_size = 56
	tag.pixel_size = 0.012
	tag.outline_size = 12
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.position = Vector3(0.0, float(m["tag_y"]), 0.0)
	tag.modulate = Color(1, 1, 1)
	body.add_child(tag)
	body.visible = false
	world.add_child(body)
	pl["node"] = body
	pl["model"] = m
	pl["tag"] = tag


## Mitspieler wechselt das Fahrzeug (Bus <-> Auto): Modell und Kollisionsbox neu bauen
func _swap_remote_vehicle(tok: int, veh: int) -> void:
	var pl: Dictionary = players[tok]
	pl["veh"] = veh
	var body: AnimatableBody3D = pl["node"]
	var skin: Dictionary = Skins.unpack(pl["skin"]) if pl["skin"] is Array else Skins.LIST[0]
	var old: Dictionary = pl["model"]
	body.remove_child(old["root"])
	(old["root"] as Node).queue_free()
	var tune: Dictionary = Tuning.unpack(pl.get("tune", []))
	var m: Dictionary = BusModel.make(skin, veh, Tuning.look(tune))
	Tuning.decorate(m, tune)
	body.add_child(m["root"])
	var cs: CollisionShape3D = body.get_node("Box")
	var bx: Vector3 = m["box"]
	(cs.shape as BoxShape3D).size = Vector3(bx.x, bx.y, bx.z + (0.6 if m["big"] else 0.0))
	cs.position = Vector3(0, float(m["box_y"]), 0)
	(pl["tag"] as Label3D).position = Vector3(0.0, float(m["tag_y"]), 0.0)
	pl["model"] = m
	pl["flame"] = 0.0


## Geisterstart: Mitspieler-Bus durchlässig (keine Physik, kein Schaden) oder wieder normal
func set_ghost(tok: int, on: bool) -> void:
	if not players.has(tok):
		return
	var pl: Dictionary = players[tok]
	pl["ghost"] = on
	var node: CollisionObject3D = pl["node"]
	if node != null:
		node.collision_layer = 0 if on else 1


func _remove_player(tok: int) -> void:
	if not players.has(tok):
		return
	var pl: Dictionary = players[tok]
	if pl["node"] != null and is_instance_valid(pl["node"]):
		(pl["node"] as Node).queue_free()
	players.erase(tok)


## Pose eines fremden Busses zum Zeitpunkt jetzt minus Verzögerung (Interpolation)
func remote_pose(tok: int) -> Array:
	var pl: Dictionary = players[tok]
	var buf: Array = pl["buf"]
	if buf.is_empty():
		return []
	var t: float = float(now_ms()) - INTERP_DELAY
	if buf.size() == 1 or t <= float(buf[0][0]):
		var s: Array = buf[0] if t <= float(buf[0][0]) else buf[buf.size() - 1]
		return [s[1], s[2], s[3], s[4], s[5], s[6]]
	for i in range(buf.size() - 1):
		var a: Array = buf[i]
		var b: Array = buf[i + 1]
		if t >= float(a[0]) and t <= float(b[0]):
			var k: float = (t - float(a[0])) / maxf(1.0, float(b[0]) - float(a[0]))
			var pos: Vector3 = (a[1] as Vector3).lerp(b[1], k)
			var yaw: float = lerp_angle(float(a[2]), float(b[2]), k)
			return [pos, yaw, lerpf(a[3], b[3], k), lerpf(a[4], b[4], k), b[5], b[6]]
	# Neuer als der letzte Stand: kurz weiterrechnen (höchstens 0,3 s)
	var last: Array = buf[buf.size() - 1]
	var dt: float = minf(0.3, (t - float(last[0])) / 1000.0)
	var yaw2: float = float(last[2])
	var fwd := Vector3(-sin(yaw2), 0.0, -cos(yaw2))
	return [(last[1] as Vector3) + fwd * float(last[3]) * dt, yaw2, last[3], last[4], last[5], last[6]]


func update_remotes(dt: float) -> void:
	for tok in players:
		var pl: Dictionary = players[tok]
		var node: AnimatableBody3D = pl["node"]
		if node == null:
			continue
		var pose: Array = remote_pose(tok)
		if pose.is_empty():
			continue
		node.visible = true
		var tag: Label3D = pl["tag"]
		var walking: bool = pl.get("walking", false)
		if not walking and pl.has("foot_pos"):
			pl.erase("foot_pos")
			tag.position = Vector3(0, pl["model"]["tag_y"], 0)
		var tl: Vector2 = Terrain.tilt(pose[0], float(pose[1]), float(pl["model"]["wb"]), 2.2)
		node.global_transform = Transform3D(Basis.from_euler(Vector3(tl.x, float(pose[1]), tl.y)), pose[0])
		var veh_now: int = (int(pose[5]) >> 16) & 63
		if veh_now != int(pl.get("veh", 0)):
			_swap_remote_vehicle(tok, veh_now)
		if walking:
			var last: Vector3 = pl.get("foot_pos", pl["foot"])
			var here: Vector3 = last.lerp(pl["foot"], minf(1.0, dt * 14.0))
			pl["step"] = float(pl.get("step", 0.0)) + last.distance_to(here) * 2.8
			pl["foot_pos"] = here
			tag.global_position = here + Vector3.UP * 2.3
		var m: Dictionary = pl["model"]
		var spd: float = float(pose[2])
		pl["spin"] = fmod(float(pl.get("spin", 0.0)) - spd * dt / 0.5, TAU)
		for w in m["wheels"]:
			(w as Node3D).rotation.x = pl["spin"]
		for p in m["pivots"]:
			(p as Node3D).rotation.y = float(pose[3]) * deg_to_rad(30.0)
		var parts: Array = pose[4]
		var vis: Dictionary = m["visuals"]
		(vis["paint"] as ShaderMaterial).set_shader_parameter("damage", parts[1] / 100.0)
		(vis["dent_front"] as Node3D).visible = parts[0] > 2.0
		(vis["dent_rear"] as Node3D).visible = parts[2] > 2.0
		(vis["smoke"] as Node3D).visible = parts[3] > 30.0
		# Nitro-Flammen des Mitspielers (Bit 1 im Zustand)
		var boost: bool = (int(pose[5]) & 1) != 0
		var fk: float = float(pl.get("flame", 0.0))
		if boost and not bool(pl.get("boost", false)):
			fk = 1.6
		pl["boost"] = boost
		var fg: float = (1.5 if (int(pose[5]) & 16) != 0 else 1.0) if boost else 0.0
		fk = move_toward(fk, fg, dt * (2.0 if fk > fg else 8.0))
		pl["flame"] = fk
		BusModel.set_flames(m, fk)
		tag.text = "%s  (%d)  %s" % [pl["name"], int(pl["number"]), klasse_of(tok)]


## Bus gegen Bus (Regel 2): Überlappung prüfen. Gibt Liste [token, rel, lp_bei_mir, lp_beim_anderen] zurück.
func check_bus_hits(bus, dt: float) -> Array:
	var out: Array = []
	for tok in hit_cd.keys():
		hit_cd[tok] = float(hit_cd[tok]) - dt
		if float(hit_cd[tok]) <= 0.0:
			hit_cd.erase(tok)
	if my_number == 0:
		return out
	var my_xf: Transform3D = bus.global_transform
	for tok in players:
		var pl: Dictionary = players[tok]
		var node: Node3D = pl["node"]
		if node == null or not node.visible or hit_cd.has(tok) or bool(pl.get("ghost", false)):
			continue
		var other: Transform3D = node.global_transform
		if my_xf.origin.distance_to(other.origin) > 14.0:
			continue
		var their_half: Vector2 = pl["model"]["half"]
		if not _obb_overlap(my_xf, other, bus.half_ext, 0.15, their_half):
			continue
		hit_cd[tok] = 2.0
		# Nur der Spieler mit der kleineren Nummer rechnet (Regel 2)
		if my_number < int(pl["number"]):
			var pose: Array = remote_pose(tok)
			var other_speed: float = float(pose[2]) if not pose.is_empty() else 0.0
			var my_v: Vector3 = -my_xf.basis.z * float(bus.speed)
			var ot_v: Vector3 = -other.basis.z * other_speed
			var rel: float = (my_v - ot_v).length()
			if rel < 1.5:
				continue   # leichtes Anlehnen im Stand: kein Schaden
			var lp_me: Vector3 = my_xf.affine_inverse() * other.origin
			var lp_ot: Vector3 = other.affine_inverse() * my_xf.origin
			# Gewicht (Etappe 34): Der Leichtere nimmt mehr Schaden, der Schwerere weniger
			var m_me: float = Weight.total(bus.mass)
			var m_ot: float = Weight.total(Weight.mass(int(pl.get("veh", 0)), Tuning.unpack(pl.get("tune", []))))
			out.append([tok, rel * Weight.hit_factor(m_me, m_ot), lp_me, lp_ot])
			send_to(tok, [BUSHIT, rel * Weight.hit_factor(m_ot, m_me), lp_ot.x, lp_ot.z])
	return out


func _obb_overlap(a: Transform3D, b: Transform3D, half: Vector2, margin: float, half_b := Vector2(-1.0, -1.0)) -> bool:
	if half_b.x < 0.0:
		half_b = half
	var ca := Vector2(a.origin.x, a.origin.z)
	var cb := Vector2(b.origin.x, b.origin.z)
	var ax := [Vector2(a.basis.x.x, a.basis.x.z).normalized(), Vector2(a.basis.z.x, a.basis.z.z).normalized(),
		Vector2(b.basis.x.x, b.basis.x.z).normalized(), Vector2(b.basis.z.x, b.basis.z.z).normalized()]
	var hx := half.x + margin
	var hz := half.y + margin
	for axis in ax:
		var ra: float = hx * absf(axis.dot(ax[0])) + hz * absf(axis.dot(ax[1]))
		var rb: float = (half_b.x + margin) * absf(axis.dot(ax[2])) + (half_b.y + margin) * absf(axis.dot(ax[3]))
		if absf(axis.dot(cb - ca)) > ra + rb:
			return false
	return true
