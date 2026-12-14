extends RefCounted
## Buslinien (aus res://data/lines.json, erzeugt aus OpenStreetMap):
## Linie wählen, Halte in echter Reihenfolge anfahren, an der Endhaltestelle geht es in Gegenrichtung weiter.

const RADIUS := 12.0      # m um den Halt
const SPEED := 4.0        # m/s, langsamer muss der Bus sein
const TIME := 2.0         # s halten
const SKIP_MAX := 3       # so viele Halte darf man auslassen (der nächste zählt trotzdem)

var lines: Array = []
var active := false
var li := -1              # Linie
var di := 0               # Richtung (0 oder 1)
var next := 0             # Index des nächsten Halts
var served := 0           # in dieser Fahrt bediente Halte
var skipped := 0
var dwell := 0.0
var path := PackedVector2Array()
var stop_xy := PackedVector2Array()
var stop_names: Array = []


func load_data() -> void:
	var f := FileAccess.open("res://data/lines.json", FileAccess.READ)
	if f == null:
		push_warning("lines.json fehlt")
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		lines = d.get("lines", [])


## Liste aller Richtungen: [[linie, richtung], ...]
func all_dirs() -> Array:
	var out: Array = []
	for i in range(lines.size()):
		for j in range((lines[i]["dirs"] as Array).size()):
			out.append([i, j])
	return out


func dir_data(i: int, j: int) -> Dictionary:
	return lines[i]["dirs"][j]


func ref(i: int = -1) -> String:
	return str(lines[li if i < 0 else i]["ref"])


func color(i: int = -1) -> Color:
	return Color(str(lines[li if i < 0 else i]["color"]))


func label(i: int, j: int) -> String:
	var dd: Dictionary = dir_data(i, j)
	return "%s   %s → %s   (%d Halte, %.1f km)" % [ref(i), dd["from"], dd["to"], (dd["stops"] as Array).size(), float(dd["length"]) / 1000.0]


## Linie starten. Der erste Halt gilt als Abfahrt, gefahren wird ab dem zweiten.
func start(i: int, j: int) -> void:
	li = i
	di = j
	var dd: Dictionary = dir_data(i, j)
	path = PackedVector2Array()
	var flat: Array = dd["path"]
	for k in range(0, flat.size() - 1, 2):
		path.append(Vector2(float(flat[k]), float(flat[k + 1])))
	stop_xy = PackedVector2Array()
	stop_names = []
	for st in dd["stops"]:
		stop_xy.append(Vector2(float(st["x"]), float(st["z"])))
		stop_names.append(str(st["name"]))
	next = 1
	served = 0
	skipped = 0
	dwell = 0.0
	active = true


func stop() -> void:
	active = false
	li = -1


## Gegenrichtung (an der Endhaltestelle): man steht schon am ersten Halt
func turn_around() -> void:
	var nd: int = (di + 1) % (lines[li]["dirs"] as Array).size()
	start(li, nd)


func total() -> int:
	return stop_xy.size()


func finished() -> bool:
	return next >= stop_xy.size()


func to_name() -> String:
	return str(dir_data(li, di)["to"])


## Text für die Zielanzeige am Bus
func display_text() -> String:
	return "%s  %s" % [ref(), str(dir_data(li, di)["display"])]


func display_for(code: int) -> String:
	# code = 0: keine Linie, sonst 1 + Index in all_dirs()
	var ad: Array = all_dirs()
	if code <= 0 or code > ad.size():
		return ""
	var p: Array = ad[code - 1]
	return "%s  %s" % [str(lines[p[0]]["ref"]), str(dir_data(p[0], p[1])["display"])]


func code() -> int:
	if not active:
		return 0
	var ad: Array = all_dirs()
	for k in range(ad.size()):
		if int(ad[k][0]) == li and int(ad[k][1]) == di:
			return k + 1
	return 0


func next_xy() -> Vector2:
	return stop_xy[mini(next, stop_xy.size() - 1)]


func next_name() -> String:
	return str(stop_names[mini(next, stop_names.size() - 1)])


## Startpunkt: am ersten Halt, Blick in Fahrtrichtung
func start_pose() -> Array:
	return pose_at(0)


## Lage und Fahrtrichtung an Halt k (für Start und Zurücksetzen mit R)
func pose_at(si: int) -> Array:
	var p0: Vector2 = stop_xy[clampi(si, 0, stop_xy.size() - 1)]
	var best := 0
	var bd := 1.0e18
	for k in range(path.size()):
		var d: float = path[k].distance_squared_to(p0)
		if d < bd:
			bd = d
			best = k
	var a: Vector2 = path[best]
	var b: Vector2 = path[mini(best + 3, path.size() - 1)]
	if a.distance_to(b) < 0.5 and best > 0:
		a = path[best - 1]
	var dir: Vector2 = (b - a).normalized()
	return [Vector3(p0.x, 0.3, p0.y), atan2(-dir.x, -dir.y)]


## Halt prüfen. Gibt den Index des gerade bedienten Halts zurück, sonst -1.
func update(dt: float, pos: Vector2, speed: float) -> int:
	if not active or finished():
		return -1
	var hit := -1
	for k in range(next, mini(next + SKIP_MAX + 1, stop_xy.size())):
		if pos.distance_to(stop_xy[k]) < RADIUS:
			hit = k
			break
	if hit < 0 or absf(speed) >= SPEED:
		dwell = 0.0
		return -1
	dwell += dt
	if dwell < TIME:
		return -1
	dwell = 0.0
	skipped += hit - next
	served += 1
	next = hit + 1
	return hit


## Halten-Anzeige: läuft gerade die Wartezeit an einem Halt?
func holding(pos: Vector2, speed: float) -> bool:
	if not active or finished() or absf(speed) >= SPEED:
		return false
	for k in range(next, mini(next + SKIP_MAX + 1, stop_xy.size())):
		if pos.distance_to(stop_xy[k]) < RADIUS:
			return true
	return false
