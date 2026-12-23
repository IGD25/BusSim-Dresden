extends RefCounted
## Lackierungen (Skins) für den Bus. Eigene Designs ohne Marken oder Logos.
## a = Hauptfarbe, b = Zweitfarbe, c = Zierlinie, pattern = Muster im Lack-Shader (bus_paint.gdshader)

const LIST := [
	{"id": "dresden", "name": "Dresden Gelb", "price": 0, "a": Color(0.98, 0.78, 0.1), "b": Color(0.32, 0.33, 0.35), "c": Color(0.92, 0.92, 0.9), "pattern": 1, "metal": 0.15, "rough": 0.32},
	{"id": "elbe", "name": "Elbblau", "price": 300, "a": Color(0.92, 0.93, 0.95), "b": Color(0.08, 0.3, 0.62), "c": Color(0.45, 0.75, 0.95), "pattern": 4, "metal": 0.15, "rough": 0.3},
	{"id": "retro", "name": "Retro Creme", "price": 500, "a": Color(0.93, 0.88, 0.72), "b": Color(0.55, 0.08, 0.08), "c": Color(0.85, 0.7, 0.3), "pattern": 2, "metal": 0.05, "rough": 0.4},
	{"id": "wald", "name": "Waldgrün", "price": 700, "a": Color(0.13, 0.38, 0.2), "b": Color(0.88, 0.88, 0.82), "c": Color(0.95, 0.78, 0.2), "pattern": 3, "metal": 0.15, "rough": 0.32},
	{"id": "nacht", "name": "Nachtfalke", "price": 1200, "a": Color(0.05, 0.05, 0.06), "b": Color(1.0, 0.42, 0.04), "c": Color(0.9, 0.9, 0.9), "pattern": 5, "metal": 0.55, "rough": 0.22},
	{"id": "kompakt", "name": "Modellreihe: Kompakt Rot", "price": 1500, "a": Color(0.75, 0.05, 0.07), "b": Color(0.07, 0.07, 0.08), "c": Color(0.86, 0.87, 0.9), "pattern": 8, "metal": 0.6, "rough": 0.2},
	{"id": "rallye", "name": "Rallye", "price": 1800, "a": Color(0.95, 0.95, 0.96), "b": Color(0.05, 0.2, 0.7), "c": Color(0.85, 0.08, 0.1), "pattern": 5, "metal": 0.2, "rough": 0.25},
	{"id": "tarn", "name": "Tarnmuster", "price": 2000, "a": Color(0.36, 0.4, 0.24), "b": Color(0.2, 0.22, 0.14), "c": Color(0.55, 0.5, 0.36), "pattern": 11, "metal": 0.05, "rough": 0.7},
	{"id": "mittelklasse", "name": "Modellreihe: Mittelklasse Silber", "price": 2500, "a": Color(0.72, 0.74, 0.77), "b": Color(0.24, 0.25, 0.27), "c": Color(0.96, 0.96, 0.98), "pattern": 8, "metal": 0.85, "rough": 0.18},
	{"id": "zielflagge", "name": "Zielflagge", "price": 2500, "a": Color(0.96, 0.96, 0.96), "b": Color(0.05, 0.05, 0.05), "c": Color(0.85, 0.1, 0.1), "pattern": 7, "metal": 0.1, "rough": 0.3},
	{"id": "abendrot", "name": "Abendrot", "price": 3000, "a": Color(1.0, 0.5, 0.1), "b": Color(0.45, 0.1, 0.45), "c": Color(1.0, 0.9, 0.4), "pattern": 6, "metal": 0.3, "rough": 0.25},
	{"id": "elektro", "name": "Modellreihe: Elektro Weiß", "price": 3000, "a": Color(0.94, 0.95, 0.96), "b": Color(0.1, 0.12, 0.15), "c": Color(0.2, 0.6, 1.0), "pattern": 13, "metal": 0.35, "rough": 0.2},
	{"id": "flammen", "name": "Flammen", "price": 3200, "a": Color(0.06, 0.06, 0.07), "b": Color(0.9, 0.12, 0.02), "c": Color(1.0, 0.82, 0.1), "pattern": 10, "metal": 0.4, "rough": 0.22},
	{"id": "kirsch", "name": "Kirschblüte", "price": 3500, "a": Color(0.96, 0.62, 0.72), "b": Color(0.97, 0.95, 0.95), "c": Color(0.7, 0.15, 0.38), "pattern": 4, "metal": 0.15, "rough": 0.3},
	{"id": "business", "name": "Modellreihe: Business Blau", "price": 3500, "a": Color(0.06, 0.12, 0.28), "b": Color(0.04, 0.04, 0.05), "c": Color(0.9, 0.91, 0.94), "pattern": 8, "metal": 0.8, "rough": 0.2},
	{"id": "neon", "name": "Neon", "price": 4000, "a": Color(0.04, 0.04, 0.06), "b": Color(0.12, 0.02, 0.2), "c": Color(0.1, 1.0, 0.85), "pattern": 12, "metal": 0.5, "rough": 0.3},
	{"id": "gelaende", "name": "Modellreihe: Gelände Oliv", "price": 4000, "a": Color(0.3, 0.33, 0.2), "b": Color(0.05, 0.05, 0.05), "c": Color(0.85, 0.85, 0.8), "pattern": 9, "metal": 0.1, "rough": 0.55},
	{"id": "sport", "name": "Modellreihe: Sport Mattgrau", "price": 5000, "a": Color(0.33, 0.34, 0.35), "b": Color(0.06, 0.06, 0.06), "c": Color(0.95, 0.78, 0.05), "pattern": 5, "metal": 0.3, "rough": 0.62},
	{"id": "oberklasse", "name": "Modellreihe: Oberklasse Schwarz", "price": 6000, "a": Color(0.02, 0.02, 0.025), "b": Color(0.12, 0.12, 0.13), "c": Color(0.95, 0.95, 0.97), "pattern": 8, "metal": 0.9, "rough": 0.12},
	{"id": "gold", "name": "Goldstück", "price": 8000, "a": Color(0.85, 0.66, 0.26), "b": Color(0.22, 0.16, 0.06), "c": Color(1.0, 0.95, 0.7), "pattern": 1, "metal": 0.92, "rough": 0.18},
]

# Freigeschaltete Lackierungen (Etappe 41), nicht käuflich. Regeln in garage.gd
const GOLD := "stufe_gold"
const DIAMANT := "stufe_diamant"
const SPECIAL := [
	{"id": GOLD, "name": "Gold", "price": 0, "a": Color(1.0, 0.72, 0.2), "b": Color(0.85, 0.52, 0.1), "c": Color(1.0, 0.93, 0.6), "pattern": 14, "metal": 0.45, "rough": 0.24},
	{"id": DIAMANT, "name": "Diamant", "price": 0, "a": Color(0.78, 0.9, 1.0), "b": Color(0.45, 0.65, 0.95), "c": Color(1.0, 1.0, 1.0), "pattern": 15, "metal": 0.5, "rough": 0.12},
]


static func by_id(id: String) -> Dictionary:
	for s in LIST + SPECIAL:
		if s["id"] == id:
			return s
	return LIST[0]


static func index_of(id: String) -> int:
	for i in range(LIST.size()):
		if LIST[i]["id"] == id:
			return i
	return 0


## Für das Netz: Skin als kurzes Array (ohne Color-Objekte)
static func pack(s: Dictionary) -> Array:
	var a: Color = s["a"]
	var b: Color = s["b"]
	var c: Color = s["c"]
	return [a.r, a.g, a.b, b.r, b.g, b.b, c.r, c.g, c.b, int(s["pattern"]), float(s["metal"]), float(s["rough"])]


static func unpack(v: Array) -> Dictionary:
	if v.size() < 12:
		return LIST[0]
	return {"a": Color(v[0], v[1], v[2]), "b": Color(v[3], v[4], v[5]), "c": Color(v[6], v[7], v[8]),
		"pattern": int(v[9]), "metal": float(v[10]), "rough": float(v[11])}
