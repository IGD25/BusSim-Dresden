extends RefCounted
## Aufträge (Etappe 32): Schüler des Beruflichen Schulzentrums für Elektrotechnik (BSZ ET,
## Strehlener Platz 2) abholen und wegbringen. Taste O nimmt den nächsten Auftrag an.
## Abwechselnd: morgens Schüler an einem Halt abholen und zum BSZ ET bringen, nachmittags am BSZ ET
## abholen und nach Hause bringen. Die Ziele sind Halte der Linie 66 (Mockritz – Südhöhe – Hauptbahnhof –
## Strehlener Platz – Marie-Wittich-Straße, der Teil auf der Karte).
## Bezahlung: Grundbetrag plus je Schüler, pünktlich mit Bonus nach Komfort, zu spät die Hälfte.

const AI = preload("res://ai_driver.gd")
const SCHOOL := "Strehlener Platz"
const SCHOOL_NAME := "BSZ Elektrotechnik"
const PLACES := ["Mockritz", "Campingplatz Mockritz", "Südhöhe", "Mommsenstraße", "Technische Universität (Fritz-Foerster-Platz)",
	"Reichenbachstraße (Studentenwerk)", "Hauptbahnhof", "Gret-Palucca-Straße", "Uhlandstraße", "Weberplatz",
	"Caspar-David-Friedrich-Straße", "Corinthstraße", "Spitzwegstraße", "Marie-Wittich-Straße"]
const BASE_PAY := 200.0
const PER_PUPIL := 8.0
const ON_TIME := 150.0          # Bonus bei Pünktlichkeit, mal Komfort
const SPEED_REF := 7.0          # m/s angenommenes Tempo für die Zeitvorgabe (etwa 25 km/h mit Halten)
const SPARE := 90.0             # s Reserve
const RADIUS := 14.0
const STOP_V := 4.0
const HOLD := 2.0

var city
var traffic
var active := false
var phase := 0                  # 1 = zum Abholen, 2 = zum Ziel
var pick := -1                  # Index des Halts in city.stop_*
var drop := -1
var pupils := 0
var time_left := 0.0
var limit := 0.0
var dwell := 0.0
var count := 0                  # angenommene Aufträge (wechselt morgens/nachmittags)
var done_jobs := 0
var last_text := ""


func setup(c, tr) -> void:
	city = c
	traffic = tr


func find_stop(name: String) -> int:
	for i in range(city.stop_names.size()):
		if str(city.stop_names[i]) == name:
			return i
	for i in range(city.stop_names.size()):
		if str(city.stop_names[i]).contains(name):
			return i
	return -1


## Neuen Auftrag anlegen. near: Position des Busses (für die Anfahrt zur Zeitvorgabe)
func start(near: Vector3, rng_seed: int = -1) -> String:
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	var school: int = find_stop(SCHOOL)
	var other := -1
	for tries in range(10):
		other = find_stop(PLACES[rng.randi_range(0, PLACES.size() - 1)])
		if other >= 0 and other != school:
			break
	if school < 0 or other < 0:
		return "Kein Auftrag möglich: Haltestellen nicht gefunden."
	count += 1
	var to_school: bool = count % 2 == 1
	pick = other if to_school else school
	drop = school if to_school else other
	pupils = rng.randi_range(10, 28)
	var d1: float = _route_len(near, city.stop_pos[pick])
	var d2: float = _route_len(city.stop_pos[pick], city.stop_pos[drop])
	limit = (d1 + d2) / SPEED_REF + SPARE
	time_left = limit
	phase = 1
	dwell = 0.0
	active = true
	var txt := "Auftrag BSZ ET: %d Schüler %s abholen und %s bringen. Zeit: %d:%02d" % [
		pupils, ("an „%s“" % city.stop_names[pick]) if to_school else "am %s" % SCHOOL_NAME,
		"zum %s" % SCHOOL_NAME if to_school else ("nach „%s“" % city.stop_names[drop]), int(limit) / 60, int(limit) % 60]
	return txt


func cancel() -> void:
	active = false
	phase = 0


func _route_len(a: Vector3, b: Vector3) -> float:
	var rt: PackedVector2Array = AI.find_path(traffic, Vector2(a.x, a.z), Vector2(b.x, b.z), 1)
	if rt.size() < 2:
		return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) * 1.4
	var l := 0.0
	for i in range(1, rt.size()):
		l += rt[i - 1].distance_to(rt[i])
	return l


func target() -> int:
	return pick if phase == 1 else drop


## Jeden Frame. Gibt {} zurück oder ein Ergebnis {"event": "pickup"/"done", "pay": €, "text": ...}
func update(dt: float, pos: Vector3, speed: float, comfort: float, clean: bool) -> Dictionary:
	if not active:
		return {}
	time_left -= dt
	var tp: Vector3 = city.stop_pos[target()]
	if Vector2(pos.x - tp.x, pos.z - tp.z).length() < RADIUS and absf(speed) < STOP_V:
		dwell += dt
	else:
		dwell = 0.0
	if dwell < HOLD:
		return {}
	dwell = 0.0
	if phase == 1:
		phase = 2
		return {"event": "pickup", "pay": 0.0, "text": "%d Schüler eingestiegen. Jetzt nach „%s“." % [pupils, _name(drop)]}
	active = false
	phase = 0
	done_jobs += 1
	var on_time: bool = time_left >= 0.0
	var pay: float = BASE_PAY + PER_PUPIL * float(pupils)
	if on_time:
		pay += round(ON_TIME * comfort / 100.0) if clean else 0.0
	else:
		pay = round(pay * 0.5)
	last_text = "Auftrag erledigt%s: +%d €  (%d Schüler, Komfort %d %%)" % ["" if on_time else " (zu spät)", int(pay), pupils, int(comfort)]
	return {"event": "done", "pay": pay, "text": last_text, "on_time": on_time}


func _name(i: int) -> String:
	if i == find_stop(SCHOOL):
		return "%s (%s)" % [SCHOOL_NAME, SCHOOL]
	return str(city.stop_names[i])


func hud_text(pos: Vector3) -> String:
	if not active:
		return ""
	var tp: Vector3 = city.stop_pos[target()]
	var d: float = Vector2(pos.x - tp.x, pos.z - tp.z).length()
	var tl: float = time_left
	var ts: String = "%d:%02d" % [int(absf(tl)) / 60, int(absf(tl)) % 60]
	return "Auftrag: %s %s  (%d m)   Zeit %s%s" % ["abholen an" if phase == 1 else "bringen nach", _name(target()), int(d),
		"-" if tl < 0.0 else "", ts]
