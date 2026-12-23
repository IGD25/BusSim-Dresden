extends RefCounted
## Werte-Balken der Garage (Etappe 35). Die Zahlen kommen aus denselben Faktoren, mit denen das Fahrmodell
## rechnet (tuning.gd, weight.gd): Was der Balken zeigt, fährt sich auch so.
## 50 = Serie. Höchsttempo ist die halbe Zahl in km/h (120 km/h = 60). Reichweite und Verbrauch folgen mit Etappe 36.

const Tuning = preload("res://tuning.gd")
const Weight = preload("res://weight.gd")

const GOOD := Color(0.35, 0.9, 0.4)
const BAD := Color(1.0, 0.42, 0.35)
const KG_BAR := [70.0, 35.0, 15.0, 85.0]   # Länge des Gewichtsbalkens in Serie (docs/Baukasten/Fahrzeuge.csv)
const TOP_KMH := 120.0

# [Schlüssel, Name, mehr ist besser]
const LIST := [
	["accel", "Beschleunigung", true],
	["top", "Höchsttempo", true],
	["grip", "Handling", true],
	["brake", "Bremsen", true],
	["robust", "Robustheit", true],
	["kg", "Gewicht", false],
	["nitro", "Nitro-Dauer", true],
	["drift", "Drift", true],
	["wet", "Grip bei Nässe", true],
	["comfort", "Komfort", true],
]


## Werte eines Aufbaus in der Reihenfolge von LIST: bar = Balkenlänge 1 bis 100, show = angezeigte Zahl
static func values(kind: int, tuning: Dictionary) -> Array:
	var e: Dictionary = Tuning.effects(tuning, true)
	var m: Vector2 = Weight.mass(kind, tuning)
	var w: Dictionary = Weight.effects(kind, m)
	var k: float = w["k"]
	var turn: float = float(e["grip"]) * float(w["grip"]) * float(w["turn"])
	var v := {
		"accel": 50.0 * float(e["accel"]) / k,
		"top": (TOP_KMH + float(e["top"]) * 3.6) / 2.0,
		"grip": 50.0 * turn,
		"brake": 50.0 * float(e["brake"]) / k,
		"robust": 50.0 / float(e["damage"]),
		"kg": float(KG_BAR[clampi(kind, 0, 3)]) * k,
		"nitro": 50.0 / float(e["drain"]),
		"drift": 50.0 * float(e["drift"]) * clampf(1.0 - 3.0 * float(w["shift"]), 0.4, 1.6),
		"wet": 50.0 * turn * float(e["wet"]),
		"comfort": 50.0 / float(e["rough"]),
	}
	var out: Array = []
	for s in LIST:
		var b: float = clampf(v[s[0]], 1.0, 100.0)
		out.append({"bar": b, "show": roundi(Weight.total(m)) if s[0] == "kg" else roundi(b)})
	return out
