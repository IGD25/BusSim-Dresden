extends RefCounted
## KI-Fahrer: sucht einen Weg über den Straßengraph (A*) und fährt ihn ab.
## Wird für KI-Gegner bei Rennen und für Test-Bots (--bot) genutzt.
## Fahrverhalten ähnlich wie der Spieler-Bus: Beschleunigung, Bremse, Kurventempo über Querbeschleunigung.
## Am Hang wirkt dieselbe Hangabtriebskraft wie beim Spieler (Etappe 23).

const Terrain = preload("res://terrain.gd")
const SLOPE_K := 0.6

var pts := PackedVector2Array()   # Wegpunkte
var idx := 0
var pos := Vector2.ZERO
var yaw := 0.0
var speed := 0.0
var vmax := 16.0
var accel := 1.15
var brake := 3.5
var a_lat := 3.2
var done := false
var steer := 0.0
var y := 0.0                  # Höhe auf Gelände oder Brücke
var pitch := 0.0
var stuck_t := 0.0
var best_d := 1.0e9
# Halte (Linienfahrt): an jedem Punkt anhalten und kurz warten
var halts := PackedVector2Array()
var halt_i := 0
var halt_t := 0.0
var halt_prev := 1.0e9
var halt_wait := 2.6
var halt_hold := false


static func nearest_node(tr, p: Vector2, min_type: int = 1) -> int:
	var best := 1.0e18
	var bi := -1
	for i in range(tr.node_xy.size()):
		var outs: Array = tr.out_edges[i]
		if outs.is_empty():
			continue
		var ok := false
		for e in outs:
			if tr.e_type[e] >= min_type:
				ok = true
				break
		if not ok:
			continue
		var d: float = p.distance_squared_to(tr.node_xy[i])
		if d < best:
			best = d
			bi = i
	return bi


## A* über gerichtete Kanten (Einbahnstraßen werden beachtet). Gibt Knotenliste als Punkte zurück.
static func find_path(tr, from: Vector2, to: Vector2, min_type: int = 1) -> PackedVector2Array:
	var a: int = nearest_node(tr, from, min_type)
	var b: int = nearest_node(tr, to, min_type)
	var out := PackedVector2Array()
	if a < 0 or b < 0:
		return out
	var goal: Vector2 = tr.node_xy[b]
	var g: Dictionary = {a: 0.0}
	var came: Dictionary = {}
	var heap_f: Array = [goal.distance_to(tr.node_xy[a])]
	var heap_n: Array = [a]
	var closed: Dictionary = {}
	var guard := 0
	while heap_n.size() > 0 and guard < 200000:
		guard += 1
		var cur: int = heap_n[0]
		_heap_pop(heap_f, heap_n)
		if cur == b:
			break
		if closed.has(cur):
			continue
		closed[cur] = true
		for e in tr.out_edges[cur]:
			if tr.e_type[e] < min_type:
				continue
			var nx: int = tr.e_to[e]
			if closed.has(nx):
				continue
			# Hauptstraßen bevorzugen: Nebenstraßen kosten etwas mehr
			var cost: float = tr.e_len[e] * (1.0 if tr.e_type[e] >= 3 else 1.35)
			var ng: float = float(g[cur]) + cost
			if not g.has(nx) or ng < float(g[nx]):
				g[nx] = ng
				came[nx] = cur
				_heap_push(heap_f, heap_n, ng + goal.distance_to(tr.node_xy[nx]), nx)
	if not came.has(b) and a != b:
		return out
	var cur2 := b
	var rev: Array = [b]
	while cur2 != a:
		cur2 = came[cur2]
		rev.append(cur2)
	rev.reverse()
	for n in rev:
		out.append(tr.node_xy[n])
	return out


static func _heap_push(hf: Array, hn: Array, f: float, n: int) -> void:
	hf.append(f)
	hn.append(n)
	var i := hf.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if hf[p] <= hf[i]:
			break
		var tf: float = hf[p]
		hf[p] = hf[i]
		hf[i] = tf
		var tn: int = hn[p]
		hn[p] = hn[i]
		hn[i] = tn
		i = p


static func _heap_pop(hf: Array, hn: Array) -> void:
	var last := hf.size() - 1
	hf[0] = hf[last]
	hn[0] = hn[last]
	hf.resize(last)
	hn.resize(last)
	var i := 0
	var n := hf.size()
	while true:
		var l := 2 * i + 1
		var r := l + 1
		var m := i
		if l < n and hf[l] < hf[m]:
			m = l
		if r < n and hf[r] < hf[m]:
			m = r
		if m == i:
			break
		var tf: float = hf[m]
		hf[m] = hf[i]
		hf[i] = tf
		var tn: int = hn[m]
		hn[m] = hn[i]
		hn[i] = tn
		i = m


func setup(path: PackedVector2Array, start_pos: Vector2, start_yaw: float, top: float) -> void:
	pts = path
	idx = 0
	pos = start_pos
	yaw = start_yaw
	speed = 0.0
	y = Terrain.at(start_pos.x, start_pos.y)
	pitch = 0.0
	vmax = top
	done = pts.is_empty()
	halts = PackedVector2Array()
	halt_i = 0
	halt_t = 0.0
	halt_prev = 1.0e9
	halt_hold = false


## Ein Schritt: gibt die neue Position zurück
func step(dt: float) -> void:
	if done:
		speed = move_toward(speed, 0.0, brake * dt)
		return
	# Wegpunkt erreicht? Punkte hinter dem Bus oder sehr nah überspringen
	while idx < pts.size():
		var dd: float = pos.distance_to(pts[idx])
		var behind: bool = dd < 15.0 and Vector2(-sin(yaw), -cos(yaw)).dot((pts[idx] - pos).normalized()) < -0.2
		if dd < 7.0 or behind:
			idx += 1
		else:
			break
	# Festgefahren: wenn der Abstand zum Wegpunkt lange nicht kleiner wird, weiter zum nächsten
	if idx < pts.size():
		var dcur: float = pos.distance_to(pts[idx])
		if dcur < best_d - 0.5:
			best_d = dcur
			stuck_t = 0.0
		else:
			stuck_t += dt
			if stuck_t > 4.0:
				idx += 1
				stuck_t = 0.0
				best_d = 1.0e9
	if idx >= pts.size() and halt_i >= halts.size():
		done = true
		return
	# Ziel ein Stück voraus (glattere Linie); nach dem letzten Wegpunkt direkt zum letzten Halt
	var target: Vector2 = pts[idx] if idx < pts.size() else halts[halt_i]
	if idx + 1 < pts.size() and pos.distance_to(target) < 14.0:
		target = target.lerp(pts[idx + 1], 0.35)
	var to: Vector2 = target - pos
	var want: float = atan2(-to.x, -to.y)
	var diff: float = wrapf(want - yaw, -PI, PI)
	# Kurventempo: Richtungsänderung auf dem Stück voraus messen und rechtzeitig bremsen
	var look: float = 14.0 + speed * 2.6
	var a1: Vector2 = point_ahead(10.0)
	var a2: Vector2 = point_ahead(look)
	var corner := 0.0
	if a1.distance_to(pos) > 0.5 and a2.distance_to(a1) > 0.5:
		corner = acos(clampf((a1 - pos).normalized().dot((a2 - a1).normalized()), -1.0, 1.0))
	var v_corner: float = lerpf(vmax, 6.5, clampf(corner / 1.1, 0.0, 1.0))
	var v_want: float = minf(vmax, v_corner)
	if absf(diff) > 0.5:
		v_want = minf(v_want, 6.5)
	# Halt voraus: rechtzeitig bremsen, anhalten, warten
	if halt_i < halts.size():
		var dh: float = pos.distance_to(halts[halt_i])
		if dh < 3.0 or (dh < 12.0 and dh > halt_prev + 0.001):
			halt_hold = true
		halt_prev = dh
		if halt_hold:
			v_want = 0.0
			stuck_t = 0.0
			if speed < 0.3:
				halt_t += dt
				if halt_t >= halt_wait:
					halt_i += 1
					halt_t = 0.0
					halt_prev = 1.0e9
					halt_hold = false
		else:
			v_want = minf(v_want, sqrt(2.0 * brake * 0.8 * maxf(0.0, dh - 2.5)))
	if speed < v_want:
		speed = minf(v_want, speed + accel * dt)
	else:
		speed = maxf(v_want, speed - brake * dt)
	speed = maxf(0.0, speed - 9.81 * SLOPE_K * sin(pitch) * dt)
	# Drehen, begrenzt durch Querbeschleunigung (wie beim Spieler-Bus) und eine Drehrate im Stand
	var max_rate: float = minf(1.1, a_lat / maxf(speed, 1.0))
	var rate: float = clampf(diff * 2.5, -max_rate, max_rate)
	yaw = wrapf(yaw + rate * dt, -PI, PI)
	steer = clampf(rate / 0.6, -1.0, 1.0)
	pos += Vector2(-sin(yaw), -cos(yaw)) * speed * dt
	y = Terrain.surface(pos.x, pos.y, y)
	pitch = Terrain.tilt(Vector3(pos.x, y, pos.y), yaw, 6.2, 2.2).x


## Punkt auf dem Weg, dist Meter voraus
func point_ahead(dist: float) -> Vector2:
	if idx >= pts.size():
		return pos
	var left: float = dist
	var cur: Vector2 = pos
	var i: int = idx
	while i < pts.size():
		var seg: float = cur.distance_to(pts[i])
		if seg >= left:
			return cur.lerp(pts[i], left / maxf(seg, 0.001))
		left -= seg
		cur = pts[i]
		i += 1
	return cur


func remaining() -> float:
	if done or idx >= pts.size():
		return 0.0
	var s: float = pos.distance_to(pts[idx])
	for i in range(idx, pts.size() - 1):
		s += pts[i].distance_to(pts[i + 1])
	return s
