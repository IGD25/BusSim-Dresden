extends RefCounted
## Werte-Balken der Werkstatt und Leistungsklassen (Etappen 35 und 39).
## Ausgangspunkt sind die Werte des Modells (models.gd), dazu kommen dieselben Faktoren, mit denen das Fahrmodell
## rechnet (Teile und Gewicht). Zahlen 1 bis 100, bei Gewicht, Reichweite, Verbrauch und Plätzen echte Einheiten.

const Tuning = preload("res://tuning.gd")
const Weight = preload("res://weight.gd")
const Models = preload("res://models.gd")

const GOOD := Color(0.35, 0.9, 0.4)
const BAD := Color(1.0, 0.42, 0.35)

# [Schlüssel, Name, mehr ist besser, Einheit]. Die ersten sechs stehen in der Werkstatt, der Rest unter „Details“.
const LIST := [
	["accel", "Beschleunigung", true, ""],
	["top", "Höchsttempo", true, ""],
	["grip", "Handling", true, ""],
	["brake", "Bremsen", true, ""],
	["robust", "Robustheit", true, ""],
	["kg", "Gewicht", false, " kg"],
	["nitro", "Nitro", true, ""],
	["drift", "Drift", true, ""],
	["wet", "Grip bei Nässe", true, ""],
	["comfort", "Komfort", true, ""],
	["range", "Reichweite", true, " km"],
	["fuel", "Verbrauch", false, ""],
	["seats", "Plätze", true, ""],
]
const MAIN := 6
const KM_MIN := 30.0           # kürzeste Reichweite in km, im Spiel (zehnfacher Verbrauch) also 3 km

# Leistungsindex und Klassen nach docs/Baukasten/Balance.csv
const INDEX := {"accel": 0.30, "top": 0.25, "grip": 0.20, "brake": 0.15, "wet": 0.10}
const KLASSEN := [["S", 75], ["A", 65], ["B", 50], ["C", 40], ["D", 0]]


## Tank und Verbrauch: {"tank": Liter oder kWh, "v100": je 100 km, "strom": bool, "km": Reichweite}
static func fuel(model: int, tuning: Dictionary) -> Dictionary:
	var md: Dictionary = Models.of(model)
	var e: Dictionary = Tuning.part_effects(model, tuning)
	var k: float = float(Weight.effects(model, Weight.mass(model, tuning))["k"])
	var tank: float = float(md["tank"]) * float(e["tank"])
	var v: float = float(md["v100"]) * float(e["fuel"]) * pow(k, 0.5)
	if e["strom"] and not md["strom"]:      # Umbau auf Strom: Akku statt Tank
		tank *= 0.9
		v *= 2.6
	elif md["strom"] and not e["strom"]:
		tank /= 0.9
		v /= 2.6
	v = minf(v, tank / KM_MIN * 100.0)      # auch der durstigste Umbau kommt bis zur nächsten Tankstelle
	return {"tank": tank, "v100": v, "strom": e["strom"], "km": tank / v * 100.0}


static func seats(model: int, tuning: Dictionary) -> int:
	return maxi(1, roundi(float(Models.of(model)["plaetze"]) * float(Tuning.part_effects(model, tuning)["seats"])))


## Werte eines Aufbaus als Dictionary, noch nicht begrenzt
static func raw(model: int, tuning: Dictionary) -> Dictionary:
	var e: Dictionary = Tuning.part_effects(model, tuning)
	var m: Vector2 = Weight.mass(model, tuning)
	var w: Dictionary = Weight.effects(model, m)
	var k: float = w["k"]
	var turn: float = float(e["grip"]) * float(w["grip"]) * float(w["turn"])
	var f: Dictionary = fuel(model, tuning)
	var f0: Dictionary = fuel(model, {})
	return {
		"accel": Models.wert(model, "accel") * float(e["accel"]) / k,
		"top": Models.wert(model, "top") + float(e["top"]) * 3.6 / 1.2,
		"grip": Models.wert(model, "grip") * turn,
		"brake": Models.wert(model, "brake") * float(e["brake"]) / k,
		"robust": Models.wert(model, "robust") / float(e["damage"]),
		"kg": clampf(100.0 * log(Weight.total(m) / 250.0) / log(120.0), 1.0, 100.0),
		"nitro": 0.0 if e["ohne_nitro"] else Models.wert(model, "nitro") * pow(float(e["boost"]), 1.5) / float(e["drain"]),
		"drift": Models.wert(model, "drift") * float(e["drift"]) * clampf(1.0 - 3.0 * float(w["shift"]), 0.4, 1.6),
		"wet": Models.wert(model, "wet") * turn * float(e["wet"]),
		"comfort": Models.wert(model, "comfort") / float(e["rough"]),
		"range": Models.wert(model, "range") * float(f["km"]) / float(f0["km"]),
		"fuel": Models.wert(model, "fuel") * float(f["v100"]) / float(f0["v100"]),
		"seats": float(seats(model, tuning)),
	}


## Für die Anzeige in der Reihenfolge von LIST: bar = Balkenlänge 1 bis 100, show = Zahl
static func values(model: int, tuning: Dictionary) -> Array:
	var v: Dictionary = raw(model, tuning)
	var out: Array = []
	for s in LIST:
		var b: float = clampf(v[s[0]], 1.0, 100.0)
		var z: int = roundi(b)
		if s[0] == "kg":
			z = roundi(Weight.total(Weight.mass(model, tuning)))
		elif s[0] == "range":
			z = roundi(float(fuel(model, tuning)["km"]))
		elif s[0] == "seats":
			z = roundi(v["seats"])
			b = clampf(v["seats"] / 1.3, 1.0, 100.0)
		out.append({"bar": b, "show": z, "val": float(v[s[0]])})
	return out


## Leistungsindex (gerundet wie in der Tabelle); jeder Wert zählt höchstens 100
static func index(model: int, tuning: Dictionary) -> int:
	var v: Dictionary = raw(model, tuning)
	var s := 0.0
	for k in INDEX:
		s += float(INDEX[k]) * clampf(v[k], 0.0, 100.0)
	return roundi(s)


static func klasse(model: int, tuning: Dictionary) -> String:
	var i: int = index(model, tuning)
	for k in KLASSEN:
		if i >= int(k[1]):
			return k[0]
	return "D"
