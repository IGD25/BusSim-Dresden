extends RefCounted
## Gelände (Etappe 23): Höhenraster aus res://data/terrain.bin und Brückendecks aus city.json.
## Alle Werte in Spielmetern, y = Höhe über NN - href (Altmarkt etwa 0).
## Die Python-Werkzeuge legen Straßen, Boden und Gebäude mit denselben Daten aufs Gelände,
## deshalb passen Fahrzeuge und Geometrie zusammen.
##
## Abfragen:
##   at(x, z)               Gelände (bilinear)
##   surface(x, z, hint)    Fahrfläche: höchste Fläche (Gelände oder Brückendeck), die nicht mehr
##                          als STEP über hint liegt. So fährt man über eine Brücke, wenn man von
##                          ihr kommt, und unter ihr durch, wenn man unten fährt.
##   top(x, z)              höchste Fläche (Deck, sonst Gelände)

const STEP := 1.6
const CELL := 40.0

static var ready := false
static var flat := false          # --flach: alles auf y = 0 (Tests wie vor Etappe 23)
static var nx := 0
static var nz := 0
static var x0 := 0.0
static var z0 := 0.0
static var g := 20.0
static var h := PackedFloat32Array()
static var segs: Array = []       # je Abschnitt: [ax, az, ah, bx, bz, bh, hw]
static var shash: Dictionary = {} # Vector2i(Zelle 40 m) -> PackedInt32Array der Abschnitte


static func load_data(city: Dictionary) -> void:
	if ready:
		return
	ready = true
	var f := FileAccess.open("res://data/terrain.bin", FileAccess.READ)
	if f == null:
		push_warning("terrain.bin fehlt: Stadt ist flach")
		flat = true
		return
	var magic := f.get_buffer(4).get_string_from_ascii()
	if magic != "DDHM":
		push_warning("terrain.bin: falsches Format")
		flat = true
		return
	nx = f.get_32()
	nz = f.get_32()
	x0 = f.get_float()
	z0 = f.get_float()
	g = f.get_float()
	f.get_float()   # href (nur zur Info)
	h = f.get_buffer(nx * nz * 4).to_float32_array()
	if h.size() != nx * nz:
		push_warning("terrain.bin: zu kurz")
		flat = true
		return
	for br in city.get("bridges", []):
		var hw: float = float(br[0])
		var fl: Array = br[1]
		for i in range(0, fl.size() - 5, 3):
			var s := [float(fl[i]), float(fl[i + 1]), float(fl[i + 2]), float(fl[i + 3]), float(fl[i + 4]), float(fl[i + 5]), hw]
			var si: int = segs.size()
			segs.append(s)
			var cx0: int = floori((minf(s[0], s[3]) - hw) / CELL)
			var cx1: int = floori((maxf(s[0], s[3]) + hw) / CELL)
			var cz0: int = floori((minf(s[1], s[4]) - hw) / CELL)
			var cz1: int = floori((maxf(s[1], s[4]) + hw) / CELL)
			for ix in range(cx0, cx1 + 1):
				for iz in range(cz0, cz1 + 1):
					var k := Vector2i(ix, iz)
					if not shash.has(k):
						shash[k] = PackedInt32Array()
					var arr: PackedInt32Array = shash[k]
					arr.append(si)
					shash[k] = arr


static func at(x: float, z: float) -> float:
	if flat or h.is_empty():
		return 0.0
	var fx: float = clampf((x - x0) / g, 0.0, float(nx) - 1.001)
	var fz: float = clampf((z - z0) / g, 0.0, float(nz) - 1.001)
	var i: int = int(fx)
	var j: int = int(fz)
	var tx: float = fx - float(i)
	var tz: float = fz - float(j)
	var o: int = j * nx + i
	var a: float = lerpf(h[o], h[o + 1], tx)
	var b: float = lerpf(h[o + nx], h[o + nx + 1], tx)
	return lerpf(a, b, tz)


## Alle Brückendecks über (x, z): Liste der Höhen
static func decks(x: float, z: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if flat:
		return out
	var k := Vector2i(floori(x / CELL), floori(z / CELL))
	if not shash.has(k):
		return out
	for si in shash[k]:
		var s: Array = segs[si]
		var ax: float = s[0]
		var az: float = s[1]
		var dx: float = float(s[3]) - ax
		var dz: float = float(s[4]) - az
		var l2: float = dx * dx + dz * dz
		if l2 < 0.0001:
			continue
		var t: float = ((x - ax) * dx + (z - az) * dz) / l2
		if t < 0.0 or t > 1.0:
			continue
		var px: float = ax + dx * t - x
		var pz: float = az + dz * t - z
		var hw: float = s[6]
		if px * px + pz * pz > hw * hw:
			continue
		out.append(lerpf(float(s[2]), float(s[5]), t))
	return out


static func surface(x: float, z: float, hint: float) -> float:
	var best: float = at(x, z)
	for d in decks(x, z):
		if d > best and d <= hint + STEP:
			best = d
	return best


static func top(x: float, z: float) -> float:
	var best: float = at(x, z)
	for d in decks(x, z):
		best = maxf(best, d)
	return best


## Fahrfläche für Straßen: auf Brückenstraßen das Deck, sonst Gelände (für Startpunkte)
static func road_y(x: float, z: float, on_bridge: bool) -> float:
	return top(x, z) if on_bridge else at(x, z)


static func normal(x: float, z: float) -> Vector3:
	var e := 3.0
	var dx: float = (at(x + e, z) - at(x - e, z)) / (2.0 * e)
	var dz: float = (at(x, z + e) - at(x, z - e)) / (2.0 * e)
	return Vector3(-dx, 1.0, -dz).normalized()


## Neigung eines Fahrzeugs: [Nicken, Rollen] aus vier Punkten um die Mitte (Länge l, Breite w)
static func tilt(pos: Vector3, yaw: float, l: float, w: float) -> Vector2:
	if flat:
		return Vector2.ZERO
	var fx: float = -sin(yaw)
	var fz: float = -cos(yaw)
	var rx: float = cos(yaw)
	var rz: float = -sin(yaw)
	var hy: float = pos.y
	var hf: float = surface(pos.x + fx * l * 0.5, pos.z + fz * l * 0.5, hy)
	var hb: float = surface(pos.x - fx * l * 0.5, pos.z - fz * l * 0.5, hy)
	var hr: float = surface(pos.x + rx * w * 0.5, pos.z + rz * w * 0.5, hy)
	var hl: float = surface(pos.x - rx * w * 0.5, pos.z - rz * w * 0.5, hy)
	return Vector2(atan2(hf - hb, l), atan2(hr - hl, w))
