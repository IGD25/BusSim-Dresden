extends RefCounted
## Gewicht (Etappe 34, Baukasten): Masse vorn und hinten je Fahrzeug und Teil, und was sie im Fahrmodell bewirkt.
## Bezug ist immer das Serienfahrzeug: Ohne Teile sind alle Faktoren genau 1, es fährt wie vor Etappe 34.
## Schwerer = träger, längerer Bremsweg, weitere Kurven, am Hang langsamer.
## Kopflastiger als Serie = schiebt geradeaus. Hecklastiger = das Heck bricht in schnellen Kurven aus.
## Alle Zahlen sind Vorschläge.

const Tuning = preload("res://tuning.gd")
const Models = preload("res://models.gd")

const GRIP_POW := 0.5          # Kurvenhaftung sinkt mit der Wurzel des Mehrgewichts
const UNDER_K := 1.5           # je 10 Prozentpunkte kopflastiger 15 % weniger Einlenken
const UNDER_MIN := 0.5
const TAIL_MIN := 0.03         # ab 3 Prozentpunkten hecklastiger bricht das Heck in schnellen Kurven aus
const HIT_MIN := 0.4           # Zusammenstoß zwischen Spielern: Schaden des Schweren mindestens, des Leichten höchstens
const HIT_MAX := 1.6


## Masse des ganzen Fahrzeugs als Vector2(vorn, hinten). extra: weitere kg (vorn, hinten), z. B. Tests
static func mass(model: int, tuning: Dictionary, extra := Vector2.ZERO) -> Vector2:
	var b: Array = Models.of(model)["kg"]
	var m := Vector2(float(b[0]), float(b[1])) + extra
	for p in Tuning.PARTS:
		m += Tuning.part_kg(model, p["key"], Tuning.level(tuning, p["key"]))
	return Vector2(maxf(m.x, 50.0), maxf(m.y, 50.0))


static func total(m: Vector2) -> float:
	return m.x + m.y


static func front_share(m: Vector2) -> float:
	return m.x / (m.x + m.y)


## Wirkung im Vergleich zum Serienfahrzeug
static func effects(model: int, m: Vector2) -> Dictionary:
	var m0: Vector2 = mass(model, {})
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
static func hint(model: int, m: Vector2) -> String:
	var e: Dictionary = effects(model, m)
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
