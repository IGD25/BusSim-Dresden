extends RefCounted
## Gewicht (Etappe 34, Baukasten): Masse vorn und hinten je Fahrzeug und Teil, und was sie im Fahrmodell bewirkt.
## Bezug ist immer das Serienfahrzeug: Ohne Teile sind alle Faktoren genau 1, es fährt wie vor Etappe 34.
## Schwerer = träger, längerer Bremsweg, weitere Kurven, am Hang langsamer.
## Kopflastiger als Serie = schiebt geradeaus. Hecklastiger = das Heck bricht in schnellen Kurven aus.
## Alle Zahlen sind Vorschläge.

const Tuning = preload("res://tuning.gd")

# Leergewicht in kg [vorn, hinten]: Stadtbus, Limousine, Kleinwagen, Gelenkbus. Bei Bussen sitzt der Motor hinten.
const BASE := [
	[3900.0, 7100.0],
	[650.0, 550.0],
	[550.0, 350.0],
	[7000.0, 10000.0],
]
# Mehrgewicht der Tuning-Teile je Stufe in kg für PKW. Beim Bus sind die Teile größer (BUS_K).
const PART_KG := {
	"motor": [0.0, 20.0, 45.0, 80.0],
	"bremse": [0.0, 10.0, 18.0],
	"nitro": [0.0, 12.0, 25.0],
	"spoiler": [0.0, 4.0, 10.0, 16.0],
	"fahrwerk": [0.0, -4.0, -8.0],
	"felgen": [0.0, 0.0, 0.0, 0.0, 0.0],
}
const FRONT_PART := {"motor": 1.0, "bremse": 0.5, "nitro": 0.0, "spoiler": 0.0, "fahrwerk": 0.5, "felgen": 0.5}   # Anteil vorn (PKW)
const BUS_K := 8.0

const GRIP_POW := 0.5          # Kurvenhaftung sinkt mit der Wurzel des Mehrgewichts
const UNDER_K := 1.5           # je 10 Prozentpunkte kopflastiger 15 % weniger Einlenken
const UNDER_MIN := 0.5
const TAIL_MIN := 0.03         # ab 3 Prozentpunkten hecklastiger bricht das Heck in schnellen Kurven aus
const HIT_MIN := 0.4           # Zusammenstoß zwischen Spielern: Schaden des Schweren mindestens, des Leichten höchstens
const HIT_MAX := 1.6


static func is_bus(kind: int) -> bool:
	return kind == 0 or kind == 3


## Mehrgewicht eines Teils in kg als Vector2(vorn, hinten)
static func part_kg(kind: int, key: String, lv: int) -> Vector2:
	var list: Array = PART_KG.get(key, [0.0])
	var kg: float = float(list[clampi(lv, 0, list.size() - 1)]) * (BUS_K if is_bus(kind) else 1.0)
	var f: float = float(FRONT_PART.get(key, 0.5))
	if key == "motor" and is_bus(kind):
		f = 0.0
	return Vector2(kg * f, kg * (1.0 - f))


## Masse des ganzen Fahrzeugs als Vector2(vorn, hinten). extra: weitere kg (vorn, hinten) für künftige Teile und Tests
static func mass(kind: int, tuning: Dictionary, extra := Vector2.ZERO) -> Vector2:
	var b: Array = BASE[clampi(kind, 0, BASE.size() - 1)]
	var m := Vector2(float(b[0]), float(b[1])) + extra
	for key in PART_KG:
		m += part_kg(kind, key, Tuning.level(tuning, key))
	return Vector2(maxf(m.x, 50.0), maxf(m.y, 50.0))


static func total(m: Vector2) -> float:
	return m.x + m.y


static func front_share(m: Vector2) -> float:
	return m.x / (m.x + m.y)


## Wirkung im Vergleich zum Serienfahrzeug
static func effects(kind: int, m: Vector2) -> Dictionary:
	var m0: Vector2 = mass(kind, {})
	var k: float = total(m) / total(m0)
	var d: float = front_share(m) - front_share(m0)
	return {
		"k": k,                                                        # Gewicht im Verhältnis zur Serie
		"shift": d,                                                    # + kopflastiger, - hecklastiger
		"grip": pow(k, -GRIP_POW),                                     # Kurvenhaftung
		"turn": clampf(1.0 - UNDER_K * maxf(0.0, d), UNDER_MIN, 1.0),  # Einlenken bei Tempo
		"tail": -d if d < -TAIL_MIN else 0.0,                          # Neigung zum Ausbrechen
	}


## Zusammenstoß zweier Spieler: Faktor auf den eigenen Schaden. Gleich schwer = 1, der Leichtere nimmt mehr.
static func hit_factor(mine: float, other: float) -> float:
	return clampf(2.0 * other / maxf(mine + other, 1.0), HIT_MIN, HIT_MAX)


## Kurzer Satz für die Garage
static func hint(kind: int, m: Vector2) -> String:
	var e: Dictionary = effects(kind, m)
	var out: Array = []
	var pct: int = roundi((float(e["k"]) - 1.0) * 100.0)
	if pct >= 1:
		out.append("%d %% schwerer als Serie: träger, längerer Bremsweg" % pct)
	elif pct <= -1:
		out.append("%d %% leichter als Serie: flotter, kürzerer Bremsweg" % -pct)
	if float(e["shift"]) > 0.03:
		out.append("kopflastig: schiebt in Kurven geradeaus")
	elif float(e["tail"]) > 0.0:
		out.append("hecklastig: Heck bricht in schnellen Kurven aus")
	return "Gewicht wie Serie" if out.is_empty() else ", ".join(out)
