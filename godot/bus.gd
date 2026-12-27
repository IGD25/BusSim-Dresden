extends CharacterBody3D
## Der eigene Bus. Fahrmodell (Etappe 2) und Schadensmodell (Etappe 3 und 3b).
## Beschleunigung ist träge, Höchsttempo 120 km/h ohne Nitro. Die Betriebsbremse hat
## einen festen Wert. Die Querbeschleunigung begrenzt das Lenken bei hohem Tempo. Im
## Schritttempo dreht sich der Bus auch auf der Stelle (bewusst kein großer Kreis zum Wenden).
## Schäden verändern Fahrverhalten und Aussehen. Alle Werte stehen hier oben.

const BusModel = preload("res://bus_model.gd")
const Terrain = preload("res://terrain.gd")
const Tuning = preload("res://tuning.gd")
const Weight = preload("res://weight.gd")
const Models = preload("res://models.gd")
# Gelände (Etappe 23): Anteil der Hangabtriebskraft. 1,0 wäre echt; ein voller Bus käme dann
# an 10 % Steigung kaum über 30 km/h. 0,6 fühlt sich wie ein kräftiger Bus an.
const SLOPE_K := 0.6
const HOLD_V := 0.35           # m/s: darunter hält der Bus ohne Gas am Hang (Berganfahrhilfe)

const WHEELBASE := 6.2
const MAX_SPEED := 33.3        # m/s, ca. 120 km/h ohne Nitro (mit Nitro siehe NITRO_TOP)
const ACCEL := 1.0             # m/s² am Anfang; wird zum Höchsttempo hin flacher (0 bis 50 km/h ca. 14 s)
const BRAKE := 3.5             # m/s², Betriebsbremse: aus 50 km/h ca. 28 m
const COAST := 0.5             # m/s², Motorbremse und Rollen ohne Gas
const REVERSE_MAX := 4.0       # m/s, Rückwärtsgang: max. ca. 14 km/h
const REVERSE_ACCEL := 0.6     # m/s², Anfahren rückwärts
# Lenkung (Einstellung „Lenkung“): [Name, Querbeschleunigung in m/s², Einschlag-Tempo in 1/s].
# Die Querbeschleunigung begrenzt die Drehung bei hohem Tempo: Kurvenradius = Tempo² / Querbeschleunigung.
const HANDLING := [
	["Realistisch", 3.0, 3.0],   # wie ein echter Stadtbus (bis Version 17 der einzige Wert)
	["Normal", 5.0, 4.0],
	["Sportlich", 7.0, 5.0],
]
const ROLL_MAX_DEG := 7.0      # Wankwinkel höchstens so viel
const ROLL_DEG_PER_G := 10.0   # Wankwinkel der Karosserie in Grad pro g Querbeschleunigung
const GRAVITY := 9.81
const STEER_DEG := 36.0        # Lenkeinschlag der Vorderräder im Stand (wird mit Tempo kleiner)
const LOW_TURN := 1.1          # rad/s, Zusatzdrehung im Schritttempo: Wenden auf der Stelle
const LOW_V := 6.0             # m/s (ca. 22 km/h), darüber wirkt die Zusatzdrehung nicht mehr
const STEER_LOCK_TIME := 1.5   # s, Lenksperre nach einem Aufprall von vorn
const PARTS := ["front", "seite", "heck", "motor"]
const BODY_COL := Color(1.0, 0.75, 0.1)
const GLASS_COL := Color(0.12, 0.16, 0.22)
const CRACK_COL := Color(0.6, 0.62, 0.66)
const NITRO_TOP := 150.0 / 3.6 # m/s, Höchsttempo mit Nitro (ca. 150 km/h)
const NITRO_ACCEL := 2.5       # Faktor auf die Beschleunigung, solange Nitro läuft
const NITRO_DRAIN := 10.0      # % pro Sekunde, solange Nitro läuft (Tank leer nach 10 s)
const NITRO_START := 100.0 / 3.0 # % beim Spiel- und Rennstart; mehr gibt es nur durch Einsammeln (pickups.gd)
const ACC_MIN := 0.25           # auch der schlechteste Umbau fährt noch an
const ACC_MAX := 3.6            # mehr Kraft bringen die Reifen nicht auf die Straße
const EMPTY_TOP := 15.0 / 3.6  # m/s mit leerem Tank
const NITRO_DECAY := 3.0       # m/s², wie schnell das Tempo nach Nitro auf 120 km/h zurückgeht
const BRAKE_HI := 7.0          # m/s², Bremse bei 120 km/h (ab 50 km/h steigt sie linear bis dahin). Bremsen bricht Nitro ab
const HANDBRAKE := 9.0         # m/s², Handbremse (Leertaste): stärkste Verzögerung, bricht Nitro ab
# Extra-Turbo: Nitro genau um 20 km/h zünden
const SWEET_LO := 18.0 / 3.6   # m/s, Fenster für die Zündung
const SWEET_HI := 22.0 / 3.6
const SUPER_TIME := 3.0        # s
const SUPER_ACCEL := 2.0       # Faktor zusätzlich zum Nitro; der Tank verbraucht in dieser Zeit nichts
# Driften (Etappe 27): Leertaste bei Tempo mit Lenkeinschlag. Das Heck bricht aus, die Fahrtrichtung
# läuft der Ausrichtung hinterher. Im Stand oder geradeaus bleibt die Leertaste Handbremse.
const DRIFT_MIN := 25.0 / 3.6  # m/s, darunter kein Drift
const DRIFT_STEER := 0.25      # Mindest-Lenkeinschlag (0..1)
const DRIFT_YAW_K := 3.0       # so viel schneller darf sich das Fahrzeug im Drift drehen
const DRIFT_KICK := 0.7        # rad/s zusätzliche Drehung durch das ausbrechende Heck
const DRIFT_FOLLOW := 0.35     # rad/s: so schnell folgt die Fahrtrichtung im Drift der Ausrichtung
const DRIFT_RECOVER := 3.5     # rad/s: nach dem Loslassen fängt sich das Fahrzeug
const DRIFT_DRAG := 1.8        # m/s² Tempoverlust im Drift (statt der vollen Handbremse)
const DRIFT_MAX := deg_to_rad(65.0)   # größter Driftwinkel
const TAIL_SLIP := 4.0         # rad Driftwinkel je 100 % hecklastiger: bei 10 Prozentpunkten etwa 23°
# Nässe: weniger Haftung, größere Kurvenradien, Drift fängt sich langsamer (Vorschlag)
const WET_GRIP := 0.7          # Haftung bei voller Nässe (1 = trocken)
const WET_COBBLE := 0.8        # nasses Kopfsteinpflaster: noch einmal so viel weniger (Vorschlag)

var speed := 0.0               # m/s, negativ = rückwärts
var steer := 0.0               # -1 (rechts) bis +1 (links), geglättet
var lat_acc := 0.0             # m/s², aktuelle Querbeschleunigung (für Anzeige und Tests)
var life := 100.0              # Gesundheit in %: 100 minus Mittelwert der Schäden (Lebensleiste)
var parts := {"front": 0.0, "seite": 0.0, "heck": 0.0, "motor": 0.0}   # Schaden in %: 0 = intakt, 100 = kaputt
var controlled := false
var lane_assist := 0.0         # wird vom Hauptskript gesetzt (Spurhilfe)
var a_lat_max := 5.0           # m/s², aus HANDLING (Standard: Normal)
var steer_rate := 4.0          # 1/s, wie schnell das Lenkrad beim Drehen einschlägt
var handling := 1
var steer_lock := 0.0          # s, Lenksperre nach Aufprall von vorn
var side_hit := 1.0            # Seite der letzten Seitenberührung (+1 rechts, -1 links)
var front_pivots: Array = []
var wheels: Array = []
var model_root: Node3D
var visuals: Dictionary = {}
var lights: Dictionary = {}
var display: Label3D
var skin = null                # Dictionary aus skins.gd (null = Standard)
var wheel_angle := 0.0
var braking := false
var head_spots: Array = []
const DriverCab = preload("res://cockpit.gd")
var cockpit: DriverCab         # Fahrerplatz, erst beim ersten Blick gebaut
var cockpit_old: Node3D        # einfacher Fahrerplatz (Quad, Panzer, Formelwagen)
var steer_wheel: Node3D
var front_angle := 0.0
var nitro := NITRO_START       # Tankfüllung in %
var boost_on := false         # true, solange Nitro gerade wirkt (für HUD und Tests)
var boost_locked := false     # nach leerem Tank: erst nach dem Loslassen von Shift wieder Nitro
var impacts := 0              # zählt Unfälle (Auto oder Wand), für den Haltestellen-Bonus
var wet := 0.0                 # 0 trocken .. 1 nass (vom Hauptskript aus dem Wetter)
var belag := 0                 # Fahrbahn unter dem Fahrzeug, siehe belag.gd (vom Hauptskript)
var rumpeln := 0.0             # 0 bis etwa 1,5: Stärke des Rumpelns auf Kopfsteinpflaster (Kamera, Ton, Aufbau)
var rumpel_t := 0.0
var travel_yaw := 0.0          # Richtung der Bewegung (im Drift anders als die Ausrichtung rotation.y)
var drifting := false
var slip := 0.0                # Driftwinkel in rad (Fahrtrichtung minus Ausrichtung)
var drifts := 0                # zählt Drifts (für Anzeige und Tests)
var long_acc := 0.0            # m/s² Längsbeschleunigung im letzten Schritt (+ schneller, - Bremsen), für den Komfort
var model: Dictionary = {}    # Teile des Modells (für Flammen)
var flame_k := 0.0            # Stärke der Nitro-Flammen (über 1 = Zündstoß)
var force_fx := false         # nur für Screenshots: Flammen dauerhaft an
var ignitions := 0            # zählt Nitro-Zündungen (für Tests)
var super_t := 0.0            # Rest-Zeit des Extra-Turbos
var supers := 0               # zählt Extra-Turbos (für Anzeige und Tests)
var ignite_kmh := 0.0         # Tempo bei der letzten Zündung
var pitch := 0.0              # Steigung in Fahrtrichtung (rad, + = bergauf)
var bank := 0.0               # Querneigung des Geländes (rad)
var last_xz := Vector2(1.0e9, 1.0e9)
var bridge_at: Callable       # vom Hauptskript: liegt (x, z) auf einer Brückenstraße? (nach Versetzen)


var vehicle := 0               # Nummer in models.gd (0 Stadtbus). Fahrwerte: Modell mal Teile, siehe refresh_fx
var tuning: Dictionary = {}    # Etappe 31: eingebaute Teile (tuning.gd)
var tune_perf := true          # false: Serienwerte (organisierte Rennen)
var fx: Dictionary = Tuning.effects(0, {})   # Wirkung von Modell und Teilen (tuning.gd)
var fuel_ok := true            # Etappe 36: false = Tank leer, nur noch Schritttempo (vom Hauptskript)
var gas_on := false            # Gaspedal im letzten Schritt (für den Verbrauch)
var mass := Vector2(3900.0, 7100.0)   # kg vorn, hinten (Etappe 34, weight.gd)
var extra_kg := Vector2.ZERO   # weitere kg vorn, hinten (künftige Teile, Tests)
var wx: Dictionary = {"k": 1.0, "shift": 0.0, "grip": 1.0, "turn": 1.0, "tail": 0.0}   # Wirkung des Gewichts
var tail_slide := false        # hecklastig: Heck bricht gerade ohne Leertaste aus
var tail_slides := 0           # zählt das Ausbrechen (für Tests)
var built_look: Dictionary = {}   # Karosserie-Teile, mit denen das Modell gebaut ist
var art := 0.0                 # Knickwinkel des Gelenkbusses (rad)
var col_shape: CollisionShape3D
var hit_x := 2.4               # Trefferfläche gegen Verkehr (halbe Breite, halbe Länge) und Fußgänger
var hit_z := 6.0
var ped_x := 2.2
var ped_z := 5.5
var half_ext := Vector2(1.3, 5.9)   # halbe Breite und Länge für Zusammenstöße zwischen Spielern
var hit_zone := 3.0            # |z| im Fahrzeugrahmen, ab dem ein Treffer vorn/hinten zählt (sonst Seite)


func _ready() -> void:
	col_shape = CollisionShape3D.new()
	col_shape.shape = BoxShape3D.new()
	add_child(col_shape)
	_build_model()
	refresh_fx()


func _build_model() -> void:
	var m: Dictionary = BusModel.make(skin, vehicle, Tuning.look(tuning))
	built_look = Tuning.look(tuning)
	model = m
	var bx: Vector3 = m["box"]
	(col_shape.shape as BoxShape3D).size = bx
	col_shape.position = Vector3(0, float(m["box_y"]), 0)
	var hv: Vector4 = m["hit"]
	hit_x = hv.x
	hit_z = hv.y
	ped_x = hv.z
	ped_z = hv.w
	half_ext = m["half"]
	hit_zone = float(m["hit_zone"])
	model_root = m["root"]
	add_child(model_root)
	Tuning.decorate(m, tuning)
	model_root.position.y = -float(m.get("tune_low", 0.0))
	art = 0.0
	front_pivots = m["pivots"]
	wheels = m["wheels"]
	visuals = m["visuals"]
	lights = m["lights"]
	display = m["display"]
	cockpit = null
	cockpit_old = m.get("cockpit")
	steer_wheel = m.get("steer_wheel")
	head_spots.clear()
	var sv: Vector3 = m["spot"]
	for sgn in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(sgn * sv.x, sv.y, sv.z)
		sp.spot_range = 45.0
		sp.spot_angle = 32.0
		sp.light_energy = 0.0
		sp.light_color = Color(1.0, 0.96, 0.88)
		sp.shadow_enabled = false
		sp.visible = false
		model_root.add_child(sp)
		head_spots.append(sp)
	_refresh()


## Fahrzeug wechseln (Nummer in models.gd): Modell neu bauen, Fahrwerte des Modells übernehmen
func set_vehicle(k: int) -> void:
	k = clampi(k, 0, Models.LIST.size() - 1)
	if k == vehicle and model_root != null:
		return
	vehicle = k
	_rebuild()


func _rebuild() -> void:
	if model_root != null:
		remove_child(model_root)
		model_root.queue_free()
	flame_k = 0.0
	_build_model()
	refresh_fx()


## Tuning setzen (Optik sofort, Wirkung nach tune_perf)
func set_tuning(t: Dictionary) -> void:
	tuning = t.duplicate()
	refresh_fx()
	if not model.is_empty():
		if Tuning.look(tuning) != built_look:
			_rebuild()
		else:
			Tuning.decorate(model, tuning)
			model_root.position.y = -float(model.get("tune_low", 0.0))


## Organisierte Rennen: alle mit Serienwerten (false); sonst wirkt das Tuning (true)
func set_tune_perf(on: bool) -> void:
	tune_perf = on
	refresh_fx()


## Wirkung der Teile und des Gewichts neu berechnen (nach Fahrzeug- oder Teilewechsel)
func refresh_fx() -> void:
	fx = Tuning.effects(vehicle, tuning, tune_perf)
	mass = Weight.mass(vehicle, tuning if tune_perf else {}, extra_kg if tune_perf else Vector2.ZERO)
	wx = Weight.effects(vehicle, mass)


func set_handling(i: int) -> void:
	handling = clampi(i, 0, HANDLING.size() - 1)
	a_lat_max = float(HANDLING[handling][1])
	steer_rate = float(HANDLING[handling][2])


func set_skin(s) -> void:
	skin = s
	if visuals.has("paint"):
		BusModel.apply_skin(visuals["paint"], s if s is Dictionary else BusModel.DEFAULT_SKIN)
	for k in ["rear_paint", "rear_paint2"]:
		if model.has(k):
			BusModel.apply_skin(model[k], s if s is Dictionary else BusModel.DEFAULT_SKIN)


func set_cockpit(on: bool) -> void:
	if cockpit_old != null:
		cockpit_old.visible = on
		return
	if on and cockpit == null:
		cockpit = DriverCab.new()
		model_root.add_child(cockpit)
		cockpit.build(vehicle, model)
		cockpit.visible = false
	if cockpit and cockpit.visible != on:
		cockpit.visible = on
		cockpit.set_steering(front_angle)
		cockpit.interval = 0.0
		if model.get("innen") != null:
			(model["innen"] as Node3D).visible = not on
		if model.has("body_open"):      # PKW: Blech im Fahrgastraum auslassen, die Motorhaube bleibt
			(visuals["body"] as MeshInstance3D).mesh = model["body_open"] if on else model["body_mesh"]


func set_destination(text: String) -> void:
	if display:
		display.text = text


## Scheinwerfer bei Dunkelheit (nur eigener Bus mit echten Lichtkegeln)
func set_night(k: float, real_lights: bool) -> void:
	if lights.has("head"):
		(lights["head"] as StandardMaterial3D).emission_energy_multiplier = 0.6 + 5.0 * k
	for sp in head_spots:
		(sp as SpotLight3D).visible = real_lights and k > 0.2
		(sp as SpotLight3D).light_energy = 6.0 * k
		(sp as SpotLight3D).spot_range = 45.0 * float(fx["licht"])


## Schadensmodell

func damage_part(part: String, amount: float) -> void:
	parts[part] = minf(100.0, float(parts[part]) + amount)
	_refresh()


func take_car_hit(rel_speed: float, lp: Vector3) -> void:
	# lp: Position des Autos im Busrahmen (vorne = -Z, rechts = +X). Die Relativgeschwindigkeit bestimmt die Höhe.
	var dmg: float = clampf(2.0 + absf(rel_speed) * 1.5, 2.0, 30.0) * float(fx["damage"])
	impacts += 1
	if absf(lp.z) >= hit_zone:
		if lp.z < 0.0:
			damage_part("front", dmg)
			steer_lock = STEER_LOCK_TIME
		else:
			damage_part("heck", dmg)
	else:
		side_hit = 1.0 if lp.x >= 0.0 else -1.0
		damage_part("seite", dmg)
	damage_part("motor", dmg * 0.2)


func repair_part(part: String) -> void:
	parts[part] = 0.0
	_refresh()


func repair_all() -> void:
	for k in PARTS:
		parts[k] = 0.0
	steer_lock = 0.0
	_refresh()


func motor_power() -> float:
	# 1 = voller Motor. Ab fast 100 % Motorschaden fährt der Bus gar nicht mehr.
	var mp: float = 1.0 - float(parts["motor"]) / 100.0
	return 0.0 if mp < 0.02 else mp


func brake_factor() -> float:
	return 1.0 - 0.25 * float(parts["heck"]) / 100.0


func steer_factor() -> float:
	return 1.0 - 0.7 * float(parts["front"]) / 100.0


func _refresh() -> void:
	var s: float = 0.0
	for k in PARTS:
		s += float(parts[k])
	life = 100.0 - s / float(PARTS.size())
	_update_visuals()


## Aussehen: Schaden wird sichtbar (Karosseriefarbe, Frontscheibe, Dellen, Rauch)

func _update_visuals() -> void:
	if visuals.is_empty():
		return
	var fk: float = float(parts["front"]) / 100.0
	var sk: float = float(parts["seite"]) / 100.0
	var hk: float = float(parts["heck"]) / 100.0
	var mk: float = float(parts["motor"]) / 100.0
	var paint: ShaderMaterial = visuals["paint"]
	paint.set_shader_parameter("damage", sk)
	var glass: MeshInstance3D = visuals["glass_front"]
	var glass_mat := glass.material_override as StandardMaterial3D
	glass_mat.albedo_color = GLASS_COL.lerp(CRACK_COL, minf(1.0, fk * 1.5))
	_show_dent(visuals["dent_front"], fk)
	_show_dent(visuals["dent_rear"], hk)
	_show_dent(visuals["dent_side_l"], sk if side_hit < 0.0 else 0.0)
	_show_dent(visuals["dent_side_r"], sk if side_hit > 0.0 else 0.0)
	var smoke: MeshInstance3D = visuals["smoke"]
	smoke.visible = mk > 0.3
	smoke.scale = Vector3.ONE * (0.6 + 0.6 * mk)


func _show_dent(mi: MeshInstance3D, k: float) -> void:
	mi.visible = k > 0.02
	var s: float = 0.35 + 0.65 * k
	mi.scale = Vector3(s, s, s)


## Kopfsteinpflaster: Der Aufbau zittert mit dem Tempo, harte Fahrwerke stärker
func _rumpeln(dt: float) -> void:
	var soll: float = clampf(absf(speed) / 14.0, 0.0, 1.0) * clampf(float(fx["rough"]), 0.6, 1.5) if belag == 1 else 0.0
	var war: float = rumpeln
	rumpeln = lerpf(rumpeln, soll, minf(1.0, dt * 8.0))
	if rumpeln < 0.002:
		rumpeln = 0.0
		if war > 0.0:
			model_root.position.y = -float(model.get("tune_low", 0.0))
		return
	rumpel_t += dt
	model_root.position.y = -float(model.get("tune_low", 0.0)) + rumpeln * 0.009 * (sin(rumpel_t * 71.0) + 0.6 * sin(rumpel_t * 113.0 + 1.0))
	model_root.rotation.z += rumpeln * 0.0016 * sin(rumpel_t * 87.0)


## Exakt derselbe Winkel für Vorderachse und Lenkrad, auch beim Rückwärtsfahren.
func _apply_steering(angle: float) -> void:
	front_angle = angle
	for p in front_pivots:
		(p as Node3D).rotation.y = angle
	if cockpit and cockpit.visible:
		cockpit.set_steering(angle)
	elif steer_wheel:
		steer_wheel.rotation.y = angle * 3.65


## Fahrmodell

func _physics_process(dt: float) -> void:
	var gas: bool = controlled and Input.is_action_pressed("gas")
	var brk: bool = controlled and Input.is_action_pressed("brake")
	var hb: bool = controlled and Input.is_action_pressed("handbrake")
	var st_in: float = Input.get_axis("steer_right", "steer_left") if controlled else 0.0
	var drift_req: bool = hb and speed > DRIFT_MIN and absf(st_in) >= DRIFT_STEER
	if drift_req and not drifting:
		drifting = true
		drifts += 1
		travel_yaw = rotation.y
	var nass: float = minf(1.0, WET_GRIP * float(fx["wet"])) * (WET_COBBLE if belag == 1 else 1.0)
	var grip: float = lerpf(1.0, nass, clampf(wet, 0.0, 1.0))
	var mp: float = motor_power()
	var st: float = 0.0
	if controlled:
		st = Input.get_axis("steer_right", "steer_left")
		if absf(st) < 0.01:
			st = lane_assist   # sanfte Spurhilfe, wenn nicht gelenkt wird
	if steer_lock > 0.0:
		steer_lock = maxf(0.0, steer_lock - dt)
		st = 0.0               # Lenksperre nach Aufprall von vorn

	# Längsbewegung: Gas beschleunigt langsam, die Bremse verzögert mit festem Wert.
	# Nitro (Shift, solange der Tank reicht) hebt Höchsttempo und Beschleunigung an.
	var shift: bool = Input.is_action_pressed("nitro")
	if not shift:
		boost_locked = false
	var was_on: bool = boost_on
	boost_on = gas and mp > 0.0 and shift and nitro > 0.0 and fuel_ok and not bool(fx["ohne_nitro"]) and not boost_locked and not brk and not hb
	if boost_on and not was_on:
		ignitions += 1
		ignite_kmh = speed * 3.6
		flame_k = 1.6         # Zündstoß: lange Stichflamme
		if speed >= SWEET_LO and speed <= SWEET_HI:
			super_t = SUPER_TIME
			supers += 1
			flame_k = 2.2
	if not boost_on:
		super_t = 0.0
	var f_goal: float = (1.5 if super_t > 0.0 else 1.0) if (boost_on or force_fx) else 0.0
	flame_k = move_toward(flame_k, f_goal, dt * (2.0 if flame_k > f_goal else 8.0))
	BusModel.set_flames(model, flame_k)
	var top: float = ((NITRO_TOP if boost_on else MAX_SPEED) + float(fx["top"])) * mp
	if not fuel_ok:
		top = minf(top, EMPTY_TOP)
	gas_on = gas
	var prev_speed: float = speed
	if boost_on:
		if super_t > 0.0:
			super_t = maxf(0.0, super_t - dt)   # Extra-Turbo: Tank verbraucht nichts
		else:
			nitro = maxf(0.0, nitro - NITRO_DRAIN * float(fx["drain"]) * dt)
		if nitro <= 0.0:
			boost_locked = true
	if gas and mp > 0.0:
		var r: float = clampf(speed / top, 0.0, 1.0)
		var acc: float = ACCEL * clampf(float(fx["accel"]) / float(wx["k"]), ACC_MIN, ACC_MAX) * mp * (1.0 - r * r * r * r) * (NITRO_ACCEL * float(fx["boost"]) if boost_on else 1.0) * (SUPER_ACCEL if super_t > 0.0 else 1.0)
		if speed < top:
			speed = minf(speed + acc * dt, top)
	elif drifting and speed > 0.5 and not brk:
		speed = maxf(0.0, speed - DRIFT_DRAG * dt)   # im Drift bremst die Leertaste nur wenig
	elif brk or hb:
		if speed > 0.5:
			var t_b: float = clampf((speed - 13.9) / (MAX_SPEED - 13.9), 0.0, 1.0)
			var dec: float = lerpf(BRAKE, BRAKE_HI, t_b) * brake_factor() * float(fx["brake"]) / float(wx["k"])
			if hb:
				dec = maxf(dec, HANDBRAKE / float(wx["k"]))
			speed = maxf(0.0, speed - dec * dt)
		elif brk and mp > 0.0:
			speed = move_toward(speed, -REVERSE_MAX, REVERSE_ACCEL * dt)
		else:
			speed = move_toward(speed, 0.0, COAST * dt)
	else:
		speed = move_toward(speed, 0.0, COAST * dt)

	# Über dem erlaubten Tempo (Nitro aus oder leer) baut sich das Tempo sanft ab
	if mp > 0.0 and speed > top and not brk and not hb:
		speed = move_toward(speed, top, NITRO_DECAY * dt)
	if tail_slide and speed > 0.5:
		speed = maxf(0.0, speed - DRIFT_DRAG * dt)   # querstehendes Heck kostet Tempo

	# Gelände: Hangabtrieb (bergauf langsamer, bergab schneller), Berganfahrhilfe im Stand
	var tl: Vector2 = Terrain.tilt(global_position, rotation.y, WHEELBASE, 2.2)
	pitch = tl.x
	bank = tl.y
	if absf(pitch) > 0.001:
		var hold: bool = not gas and (not brk or hb) and absf(speed) < HOLD_V and absf(prev_speed) < HOLD_V
		if hold:
			speed = 0.0
		else:
			speed -= GRAVITY * SLOPE_K * sin(pitch) * dt

	# Lenkung: der Lenkwinkel bestimmt die Drehrate, die Querbeschleunigung begrenzt sie.
	var rate: float = steer_rate if absf(st) > 0.01 else 2.0 + absf(speed) * 0.06
	steer = move_toward(steer, st, rate * dt)
	var sf: float = steer_factor()
	var max_deg: float = STEER_DEG * (1.0 - 0.5 * minf(1.0, absf(speed) / 20.0)) * sf
	var a: float = steer * deg_to_rad(max_deg)
	var yaw_rate: float = speed * tan(a) / WHEELBASE
	# Kopflastig: Die Vorderräder schieben, je schneller desto mehr (im Schritttempo nicht)
	var turn: float = lerpf(1.0, float(wx["turn"]), clampf(absf(speed) / 10.0, 0.0, 1.0))
	yaw_rate *= turn
	# Schritttempo: zusätzliche Drehung, damit man auf der Stelle wenden kann
	var dir: float = -1.0 if speed < -0.05 else 1.0
	var low: float = clampf(1.0 - absf(speed) / LOW_V, 0.0, 1.0)
	yaw_rate += steer * LOW_TURN * low * dir * sf
	var yaw_lim: float = a_lat_max * grip * float(fx["grip"]) * float(wx["grip"]) * turn / maxf(absf(speed), 1.0)
	var lat_lim: float = yaw_lim * maxf(absf(speed), 1.0)
	# Hecklastig: An der Haftgrenze bricht das Heck auch ohne Leertaste aus. Die Bahn bleibt gleich weit,
	# das Fahrzeug stellt sich nur quer und verliert Tempo. Lenkung loslassen fängt es wieder.
	var tail: float = float(wx["tail"])
	var was_slide: bool = tail_slide
	tail_slide = tail > 0.0 and not drift_req and speed > DRIFT_MIN and absf(steer) >= DRIFT_STEER and absf(yaw_rate) > yaw_lim
	if tail_slide and not was_slide:
		tail_slides += 1
		if not drifting:
			drifting = true
			travel_yaw = rotation.y
	if tail_slide:
		if absf(slip) < minf(tail * TAIL_SLIP, DRIFT_MAX):
			yaw_rate += steer * DRIFT_KICK * clampf(tail * 5.0, 0.0, 1.0)
			yaw_lim *= 1.0 + clampf(tail * 10.0, 0.0, DRIFT_YAW_K - 1.0)
	elif drifting:
		yaw_rate += steer * DRIFT_KICK * (1.0 if drift_req else 0.3) * clampf(1.0 - 3.0 * float(wx["shift"]), 0.4, 1.6) * float(fx["drift"])
		yaw_lim *= DRIFT_YAW_K * float(fx["drift"])
	yaw_rate = clampf(yaw_rate, -yaw_lim, yaw_lim)
	rotation.y += yaw_rate * dt
	if drifting:
		# Fahrtrichtung läuft hinterher: im Drift langsam, nach dem Loslassen schneller (bei Nässe langsamer)
		var follow: float = (DRIFT_FOLLOW if drift_req else DRIFT_RECOVER) * grip
		if tail_slide:
			follow = lat_lim / maxf(absf(speed), 1.0)   # die Bahn folgt genau an der Haftgrenze
		var diff: float = wrapf(rotation.y - travel_yaw, -PI, PI)
		diff = clampf(diff, -DRIFT_MAX, DRIFT_MAX)
		travel_yaw = rotation.y - move_toward(diff, 0.0, follow * dt)
		slip = wrapf(travel_yaw - rotation.y, -PI, PI)
		if not drift_req and not tail_slide and absf(slip) < deg_to_rad(1.0):
			drifting = false
	if not drifting:
		travel_yaw = rotation.y
		slip = 0.0
	lat_acc = speed * yaw_rate if not tail_slide else lat_lim * signf(yaw_rate)
	long_acc = (speed - prev_speed) / dt if dt > 0.0 else 0.0

	# Wankwinkel: Die Karosserie neigt sich zur Kurveninnenseite.
	if model_root:
		var roll: float = clampf(-deg_to_rad(ROLL_DEG_PER_G * float(fx["roll"])) * lat_acc / GRAVITY, -deg_to_rad(ROLL_MAX_DEG), deg_to_rad(ROLL_MAX_DEG))
		model_root.rotation.z = lerpf(model_root.rotation.z, roll + bank, minf(1.0, dt * 5.0))
		model_root.rotation.x = lerpf(model_root.rotation.x, pitch, minf(1.0, dt * 8.0))
		_rumpeln(dt)

	_apply_steering(a)
	# Gelenkbus: Nachläufer folgt dem Vorderwagen (Knickwinkel aus der Fahrt, höchstens 50°)
	if model.has("joint"):
		art = clampf(art + (-yaw_rate - speed / (2.0 * BusModel.REAR_LEN) * sin(art)) * dt, -deg_to_rad(50.0), deg_to_rad(50.0))
		(model["joint"] as Node3D).rotation.y = art
		if model.has("joint2"):
			(model["joint2"] as Node3D).rotation.y = art * 0.85
	wheel_angle = fmod(wheel_angle - speed * dt / 0.5, TAU)
	for w in wheels:
		(w as Node3D).rotation.x = wheel_angle
	var br_now: bool = (brk and speed > 0.3) or hb
	if br_now != braking and lights.has("tail"):
		braking = br_now
		(lights["tail"] as StandardMaterial3D).emission_energy_multiplier = 3.0 if braking else 0.5

	var fwd: Vector3 = -global_transform.basis.z
	if drifting:
		fwd = Vector3(-sin(travel_yaw), 0.0, -cos(travel_yaw))
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	velocity.y = 0.0
	move_and_slide()
	_follow_ground()
	if is_on_wall():
		# Aufprall an einer Wand: vorne beschädigt (bei Rückwärtsfahrt hinten)
		var impact: float = absf(prev_speed)
		if impact > 2.0:
			impacts += 1
			var front_hit: bool = prev_speed >= 0.0
			damage_part("front" if front_hit else "heck", (impact - 2.0) * 1.2 * float(fx["damage"]))
			if front_hit:
				steer_lock = STEER_LOCK_TIME
		speed *= 0.6


## Höhe aufs Gelände (oder Brückendeck) setzen. Nach einem Sprung (Versetzen, Rennstart,
## Linienstart) gilt die Straße an der neuen Stelle: Brückenstraße -> Deck, sonst Gelände.
func _follow_ground() -> void:
	var p: Vector3 = global_position
	var xz := Vector2(p.x, p.z)
	var hint: float = p.y
	if xz.distance_to(last_xz) > 15.0:
		var on_br: bool = bridge_at.is_valid() and bool(bridge_at.call(p.x, p.z))
		hint = Terrain.road_y(p.x, p.z, on_br)
	last_xz = xz
	p.y = Terrain.surface(p.x, p.z, hint)
	global_position = p


## Sofort auf den Boden setzen (nach dem Versetzen durch das Spiel)
func snap_to_ground() -> void:
	drifting = false
	tail_slide = false
	art = 0.0
	slip = 0.0
	travel_yaw = rotation.y
	last_xz = Vector2(1.0e9, 1.0e9)
	_follow_ground()
