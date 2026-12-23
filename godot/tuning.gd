extends RefCounted
## Baukasten: alle Teile in einer Liste (Etappen 31, 35, 37). Daten nach docs/Baukasten/Teilekatalog.csv, alles Vorschläge.
## Ein neues Teil ist ein neuer Eintrag: Preis, kg, Wirkung, ein Satz für Plus und Minus.
## Gespeichert wird die eingebaute Stufe je Platz und die gekauften "platz:stufe", übers Netz geht die Liste der Stufen.
## Deshalb: Plätze nicht umsortieren, neue Plätze und Teile nur hinten anhängen.
##
## Stufe 0 ist immer das Serienteil des Modells (models.gd "serie") und ändert nichts. Baut man ein anderes Teil ein,
## zählt der Unterschied zum Serienteil. Motoren rechnen mit ihrer echten Leistung (ps) gegen den Serienmotor.
##
## wirkung: Faktoren, nur "top" ist ein Zuschlag in km/h.
##   accel Beschleunigung · brake Bremse · grip Kurvenhaftung · drift Ausbrechen mit der Leertaste · wet Haftung bei Nässe
##   roll Wanken · rough Unruhe (Komfort sinkt schneller) · damage Schaden bei Unfällen · fuel Verbrauch · tank Tankgröße
##   drain Nitro-Verbrauch · boost Nitro-Schub · seats Plätze · dwell Haltezeit · licht Reichweite der Scheinwerfer · tow Lohn fürs Abschleppen
## kg gilt für PKW, beim Bus mal BUS_K (außer Motoren und "fest"). vorn: Anteil auf der Vorderachse.
## bus: nur für Busse · optik: ohne Fahrwirkung · strom: Elektroantrieb · mf: Verbrauch gegenüber dem Vierzylinder

const Models = preload("res://models.gd")

const NEUTRAL := {"accel": 1.0, "top": 0.0, "brake": 1.0, "drain": 1.0, "grip": 1.0, "roll": 1.0, "drift": 1.0, "wet": 1.0,
	"rough": 1.0, "damage": 1.0, "fuel": 1.0, "tank": 1.0, "boost": 1.0, "seats": 1.0, "dwell": 1.0, "licht": 1.0, "tow": 1.0}
const BUS_K := 8.0
const PS_POW := 0.9            # Beschleunigung steigt etwas schwächer als die Leistung
const GRUPPEN := [["antrieb", "Antrieb"], ["fahren", "Fahrverhalten"], ["karosserie", "Karosserie"], ["innen", "Innen"]]

const EXTRAS := [
	{"name": "Leer", "preis": 0},
	{"name": "Klimaanlage", "preis": 1500, "kg": 40.0, "wirkung": {"top": -1.2, "fuel": 1.08, "rough": 0.75}, "plus": "mehr Komfort", "minus": "mehr Verbrauch", "vorn": 0.5},
	{"name": "Musikanlage", "preis": 600, "kg": 15.0, "wirkung": {"fuel": 1.03, "rough": 0.857}, "plus": "Stimmung", "minus": "etwas Gewicht", "vorn": 0.5},
	{"name": "Überrollkäfig", "preis": 2200, "kg": 80.0, "wirkung": {"top": -2.4, "grip": 1.05, "fuel": 1.04, "damage": 0.688, "rough": 1.333}, "plus": "viel Schutz", "minus": "schwer, unbequem", "vorn": 0.5},
	{"name": "Anhängerkupplung", "preis": 500, "kg": 20.0, "wirkung": {"top": -1.2, "fuel": 1.01, "drift": 1.05, "tow": 2.0, "rough": 1.04}, "plus": "schneller abschleppen", "minus": "hecklastig, etwas träger", "vorn": 0.0},
	{"name": "Zusatztank", "preis": 2500, "kg": 160.0, "wirkung": {"top": -3.6, "drift": 1.083, "damage": 1.1, "rough": 1.053, "tank": 1.7}, "plus": "sehr weit", "minus": "sehr schwer, sitzt im Heck", "vorn": 0.0},
	{"name": "Zweite Nitro-Flasche", "preis": 1800, "kg": 30.0, "wirkung": {"drain": 0.7, "damage": 1.1}, "plus": "Nitro hält viel länger", "minus": "Gewicht im Heck, mehr Schaden bei Unfällen", "vorn": 0.0},
]

const PARTS := [
	{"key": "motor", "name": "Motor", "gruppe": "antrieb", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Stufe 1", "preis": 1500, "kg": 20.0, "wirkung": {"accel": 1.12, "top": 6.0, "rough": 1.08, "wet": 0.97, "fuel": 1.08}, "plus": "zieht besser, schneller", "minus": "etwas unruhiger, durstiger, schwerer"},
		{"name": "Stufe 2", "preis": 3500, "kg": 45.0, "wirkung": {"accel": 1.24, "top": 12.0, "rough": 1.18, "wet": 0.94, "fuel": 1.18}, "plus": "zieht kräftig, deutlich schneller", "minus": "unruhig, durstig, rutscht eher bei Nässe"},
		{"name": "Stufe 3", "preis": 7000, "kg": 80.0, "wirkung": {"accel": 1.36, "top": 18.0, "rough": 1.3, "wet": 0.9, "fuel": 1.3}, "plus": "sehr viel Kraft, höchstes Tempo", "minus": "sehr unruhig und durstig, bei Nässe heikel"},
		{"name": "Spar-Vierzylinder", "preis": 900, "kg": 110.0, "wirkung": {"top": -9.6, "drift": 0.917, "wet": 1.05, "rough": 0.952}, "plus": "sehr sparsam", "minus": "schwach", "ps": 115, "mf": 0.75},
		{"name": "Vierzylinder", "preis": 1500, "kg": 140.0, "plus": "ausgewogen", "minus": "nichts besonders gut", "ps": 150, "mf": 1.0},
		{"name": "Sechszylinder", "preis": 3500, "kg": 190.0, "wirkung": {"top": 12.0, "drift": 1.083, "wet": 0.95, "rough": 0.923}, "plus": "kräftig, laufruhig", "minus": "schwerer, durstiger", "ps": 190, "mf": 1.2},
		{"name": "Achtzylinder", "preis": 7000, "kg": 260.0, "wirkung": {"top": 21.6, "drift": 1.25, "wet": 0.867}, "plus": "sehr viel Leistung", "minus": "schwer, sehr durstig", "ps": 235, "mf": 1.45},
		{"name": "Busdiesel", "preis": 6000, "kg": 900.0, "wirkung": {"top": -12.0, "drift": 1.167, "wet": 1.083, "damage": 0.846, "rough": 1.2}, "plus": "riesige Zugkraft", "minus": "sehr schwer, langsam drehend", "ps": 300, "mf": 5.7},
		{"name": "Sportmotor", "preis": 6500, "kg": 160.0, "wirkung": {"top": 18.0, "drain": 0.909, "drift": 1.133, "wet": 0.917, "damage": 1.17, "rough": 1.154}, "plus": "dreht hoch, schnell", "minus": "anfällig, durstig", "ps": 200, "mf": 1.3},
		{"name": "Elektromotor", "preis": 6000, "kg": 250.0, "wirkung": {"top": -7.2, "drift": 1.083, "wet": 0.95, "rough": 0.857}, "plus": "sofort volle Kraft, leise", "minus": "kurze Reichweite, schwerer Akku", "strom": true, "ps": 195, "mf": 1.0},
		{"name": "Hybridmotor", "preis": 3000, "kg": 220.0, "wirkung": {"rough": 0.952}, "plus": "spart, schiebt mit", "minus": "zusätzliches Gewicht", "ps": 175, "mf": 0.8},
		{"name": "Großer Elektromotor", "preis": 12000, "kg": 700.0, "wirkung": {"top": -7.0, "rough": 0.86, "wet": 0.95}, "plus": "sofort sehr viel Kraft, leise", "minus": "sehr schwer, kurze Reichweite", "ps": 340, "mf": 2.6, "strom": true},
		{"name": "Formelmotor", "preis": 20000, "kg": 150.0, "wirkung": {"top": 30.0, "rough": 2.2, "wet": 0.6, "damage": 1.4}, "plus": "unglaubliche Kraft", "minus": "säuft Sprit, laut, zerbrechlich, bei Nässe kaum fahrbar", "ps": 900, "mf": 8.0},
		{"name": "Panzerdiesel", "preis": 15000, "kg": 2200.0, "wirkung": {"top": -12.0, "rough": 1.5}, "plus": "zieht alles weg", "minus": "wiegt über 2 Tonnen, säuft wie ein Panzer", "ps": 1500, "mf": 40.0},
	]},
	{"key": "bremse", "name": "Bremsen", "gruppe": "fahren", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Sport", "preis": 1200, "kg": 10.0, "wirkung": {"brake": 1.12, "rough": 1.05}, "plus": "kürzerer Bremsweg", "minus": "bremst ruppiger, etwas schwerer"},
		{"name": "Rennbremse", "preis": 3000, "kg": 18.0, "wirkung": {"brake": 1.24, "rough": 1.15}, "plus": "sehr kurzer Bremsweg", "minus": "bremst hart, Fahrgäste mögen das nicht, schwerer"},
		{"name": "Trommel", "preis": 200, "kg": -5.0, "wirkung": {"brake": 0.8, "drift": 1.083, "wet": 0.917, "damage": 0.948, "rough": 1.053}, "plus": "billig", "minus": "schwach"},
		{"name": "Keramik", "preis": 6000, "kg": -15.0, "wirkung": {"accel": 1.036, "grip": 1.083, "brake": 1.367, "fuel": 0.98, "wet": 1.05, "damage": 1.1, "rough": 1.091}, "plus": "stark und leicht", "minus": "sehr teuer"},
		{"name": "Drift-Handbremse", "preis": 900, "kg": 8.0, "wirkung": {"fuel": 1.03, "drift": 1.333, "wet": 0.917, "rough": 1.091}, "plus": "Drift auf Knopfdruck", "minus": "verschleißt Reifen, unruhig"},
	]},
	{"key": "nitro", "name": "Nitro-Tank", "gruppe": "antrieb", "vorn": 0.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Groß", "preis": 1500, "kg": 12.0, "wirkung": {"drain": 0.8, "damage": 1.1}, "plus": "Nitro hält länger", "minus": "mehr Schaden bei Unfällen, Gewicht im Heck"},
		{"name": "Riesig", "preis": 4000, "kg": 25.0, "wirkung": {"drain": 0.6, "damage": 1.25}, "plus": "Nitro hält viel länger", "minus": "viel mehr Schaden bei Unfällen, Gewicht im Heck"},
		{"name": "Ohne", "preis": 0, "kg": -15.0, "wirkung": {"drain": 1000.0, "damage": 0.9}, "plus": "leichter, sicherer bei Unfällen", "minus": "gar kein Nitro", "ohne": true},
		{"name": "Kurzschub", "preis": 2000, "kg": 8.0, "wirkung": {"boost": 1.7, "drain": 2.6, "rough": 1.1}, "plus": "sehr starker Stoß", "minus": "nur kurz, unruhig"},
	]},
	{"key": "spoiler", "name": "Spoiler", "gruppe": "fahren", "vorn": 0.0, "teile": [
		{"name": "Ohne", "preis": 0},
		{"name": "Klein", "preis": 800, "kg": 4.0, "wirkung": {"grip": 1.05, "top": -2.0, "drift": 0.95}, "plus": "etwas mehr Halt in Kurven", "minus": "etwas weniger Höchsttempo"},
		{"name": "Groß", "preis": 2000, "kg": 10.0, "wirkung": {"grip": 1.1, "top": -5.0, "drift": 0.88, "fuel": 1.05}, "plus": "mehr Halt in Kurven", "minus": "weniger Höchsttempo, driftet schlechter"},
		{"name": "Rennflügel", "preis": 4500, "kg": 16.0, "wirkung": {"grip": 1.15, "top": -9.0, "drift": 0.8, "fuel": 1.1}, "plus": "klebt in Kurven", "minus": "deutlich weniger Höchsttempo, driftet kaum"},
	]},
	{"key": "fahrwerk", "name": "Fahrwerk", "gruppe": "fahren", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Sport (tiefer)", "preis": 1500, "kg": -4.0, "wirkung": {"roll": 0.7, "grip": 1.03, "rough": 1.15}, "plus": "straffer in Kurven, weniger Wanken", "minus": "härter für Fahrgäste"},
		{"name": "Tief", "preis": 3000, "kg": -8.0, "wirkung": {"roll": 0.4, "grip": 1.06, "rough": 1.35}, "plus": "sehr straff, kaum Wanken", "minus": "sehr hart für Fahrgäste"},
		{"name": "Komfort", "preis": 1000, "kg": 5.0, "wirkung": {"grip": 0.867, "drift": 0.917, "wet": 1.05, "damage": 0.948, "rough": 0.706, "roll": 1.4}, "plus": "ruhig für Fahrgäste", "minus": "wankt"},
		{"name": "Höhergelegt", "preis": 1200, "kg": 10.0, "wirkung": {"accel": 0.964, "top": -6.0, "grip": 0.833, "fuel": 1.04, "drift": 1.083, "wet": 1.05, "damage": 0.873, "rough": 0.923, "roll": 1.5}, "plus": "gut am Bordstein", "minus": "kippelig", "hoch": 0.12},
		{"name": "Luftfederung", "preis": 4500, "kg": 45.0, "wirkung": {"accel": 0.96, "grip": 1.067, "fuel": 1.03, "wet": 1.05, "damage": 1.1, "rough": 0.75, "roll": 0.8}, "plus": "Höhe einstellbar", "minus": "schwer, teuer"},
	]},
	{"key": "felgen", "name": "Felgenfarbe", "gruppe": "karosserie", "vorn": 0.5, "optik": true, "teile": [
		{"name": "Silber", "preis": 0},
		{"name": "Schwarz", "preis": 400},
		{"name": "Rot", "preis": 600},
		{"name": "Gold", "preis": 900},
		{"name": "Chrom", "preis": 1200},
	]},
	{"key": "aufladung", "name": "Aufladung", "gruppe": "antrieb", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Kleiner Turbo", "preis": 1200, "kg": 15.0, "wirkung": {"accel": 1.145, "top": 3.6, "fuel": 1.08, "drift": 1.05, "damage": 1.058}, "plus": "zieht früh", "minus": "etwas durstiger"},
		{"name": "Großer Turbo", "preis": 3000, "kg": 25.0, "wirkung": {"accel": 1.182, "top": 14.4, "grip": 0.95, "fuel": 1.18, "drift": 1.133, "wet": 0.917, "damage": 1.1, "rough": 1.091}, "plus": "viel Leistung oben", "minus": "Turboloch, durstig"},
		{"name": "Kompressor", "preis": 2800, "kg": 30.0, "wirkung": {"accel": 1.255, "top": 4.8, "fuel": 1.2, "drift": 1.133, "wet": 0.917, "damage": 1.058, "rough": 1.111}, "plus": "direkte Kraft", "minus": "durstig, laut"},
	]},
	{"key": "getriebe", "name": "Getriebe", "gruppe": "antrieb", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Kurz", "preis": 1200, "kg": -2.0, "wirkung": {"accel": 1.182, "top": -12.0, "fuel": 1.08, "drift": 1.083, "wet": 0.95, "rough": 1.053}, "plus": "schnell beschleunigen", "minus": "wenig Höchsttempo"},
		{"name": "Lang", "preis": 1200, "kg": 3.0, "wirkung": {"accel": 0.855, "top": 12.0, "fuel": 0.92, "drift": 0.917, "wet": 1.05, "rough": 0.952}, "plus": "hohes Tempo, sparsam", "minus": "träge"},
		{"name": "Sportschaltung", "preis": 2500, "kg": -12.0, "wirkung": {"accel": 1.145, "top": 3.6, "grip": 1.05, "fuel": 1.03, "drift": 1.083, "damage": 1.058, "rough": 1.154}, "plus": "kurze Schaltzeit", "minus": "ruckelt"},
		{"name": "Automatik", "preis": 1500, "kg": 28.0, "wirkung": {"accel": 0.927, "top": -2.4, "fuel": 1.06, "drift": 0.917, "wet": 1.05, "rough": 0.833}, "plus": "komfortabel", "minus": "kostet etwas Leistung"},
	]},
	{"key": "antrieb", "name": "Antrieb", "gruppe": "antrieb", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Frontantrieb", "preis": 800, "wirkung": {"fuel": 0.97, "drift": 0.75, "wet": 1.133}, "plus": "gutmütig", "minus": "kaum Drift", "vorn": 1.0},
		{"name": "Heckantrieb", "preis": 1000, "kg": 20.0, "wirkung": {"accel": 1.055, "grip": 1.083, "drift": 1.333, "wet": 0.833}, "plus": "driftet gut", "minus": "bei Nässe heikel", "vorn": 0.0},
		{"name": "Allrad", "preis": 3500, "kg": 90.0, "wirkung": {"accel": 1.109, "top": -4.8, "grip": 1.1, "brake": 1.033, "fuel": 1.12, "drift": 0.833, "wet": 1.3, "damage": 0.917}, "plus": "viel Grip", "minus": "schwer, durstiger"},
	]},
	{"key": "tank", "name": "Tank", "gruppe": "antrieb", "vorn": 0.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Klein", "preis": 500, "kg": -30.0, "wirkung": {"tank": 0.6}, "plus": "leicht", "minus": "oft tanken"},
		{"name": "Groß", "preis": 1500, "kg": 45.0, "wirkung": {"drift": 1.05, "tank": 1.4}, "plus": "weit fahren", "minus": "schwer"},
	]},
	{"key": "reifen", "name": "Reifen", "gruppe": "fahren", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Sparreifen", "preis": 500, "kg": -4.0, "wirkung": {"top": 2.4, "grip": 0.9, "brake": 0.9, "fuel": 0.9, "drift": 1.133, "wet": 0.867, "rough": 0.952}, "plus": "weniger Verbrauch", "minus": "wenig Grip"},
		{"name": "Allwetter", "preis": 700, "wirkung": {"wet": 1.133}, "plus": "überall brauchbar", "minus": "nirgends top"},
		{"name": "Sport", "preis": 1800, "kg": 2.0, "wirkung": {"accel": 1.091, "grip": 1.2, "brake": 1.167, "fuel": 1.08, "drift": 0.867, "wet": 0.9, "rough": 1.111}, "plus": "viel Grip", "minus": "mehr Verbrauch, hart"},
		{"name": "Slicks", "preis": 3500, "kg": -2.0, "wirkung": {"accel": 1.145, "top": 3.6, "grip": 1.333, "brake": 1.25, "fuel": 1.12, "drift": 0.833, "wet": 0.3, "rough": 1.25}, "plus": "maximaler Grip trocken", "minus": "bei Regen kaum fahrbar"},
		{"name": "Regen", "preis": 900, "kg": 2.0, "wirkung": {"accel": 0.964, "top": -3.6, "grip": 0.917, "fuel": 1.03, "drift": 1.083, "wet": 1.5}, "plus": "nass stark", "minus": "trocken schwammig"},
		{"name": "Gelände", "preis": 1200, "kg": 15.0, "wirkung": {"accel": 0.927, "top": -9.6, "grip": 0.933, "brake": 0.933, "fuel": 1.15, "wet": 1.133, "damage": 0.846, "rough": 1.154}, "plus": "robust, abseits gut", "minus": "laut, langsam"},
		{"name": "Drift", "preis": 1400, "wirkung": {"accel": 1.055, "top": -6.0, "grip": 0.867, "brake": 0.917, "fuel": 1.05, "drift": 1.583, "wet": 0.75, "rough": 1.2}, "plus": "Heck rutscht leicht", "minus": "wenig Grip hinten"},
	]},
	{"key": "felgenart", "name": "Felgen", "gruppe": "fahren", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Stahl", "preis": 200, "kg": 6.0, "wirkung": {"accel": 0.945, "grip": 0.967, "brake": 0.967, "damage": 0.917}, "plus": "billig, robust", "minus": "schwer"},
		{"name": "Leichtmetall", "preis": 900, "kg": -6.0, "wirkung": {"accel": 1.055, "grip": 1.05, "brake": 1.033, "fuel": 0.97}, "plus": "leichter", "minus": "teurer"},
		{"name": "Carbon", "preis": 4000, "kg": -18.0, "wirkung": {"accel": 1.127, "top": 2.4, "grip": 1.117, "brake": 1.083, "fuel": 0.94, "damage": 1.222, "rough": 1.053}, "plus": "sehr leicht", "minus": "teuer, empfindlich"},
		{"name": "Groß", "preis": 1500, "kg": 10.0, "wirkung": {"accel": 0.927, "grip": 1.083, "brake": 1.033, "fuel": 1.04, "drift": 0.95, "wet": 0.933, "damage": 1.058, "rough": 1.154}, "plus": "Optik, Kurvengrip", "minus": "härter, träger"},
	]},
	{"key": "stabi", "name": "Stabilisator", "gruppe": "fahren", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Vorn", "preis": 400, "kg": 12.0, "wirkung": {"grip": 1.083, "drift": 0.867, "wet": 1.05, "rough": 1.034}, "plus": "stabil", "minus": "schiebt geradeaus", "vorn": 1.0},
		{"name": "Hinten", "preis": 400, "kg": 12.0, "wirkung": {"grip": 1.067, "drift": 1.167, "wet": 0.917, "rough": 1.034}, "plus": "dreht gern ein", "minus": "heikel", "vorn": 0.0},
	]},
	{"key": "lenkung", "name": "Lenkung", "gruppe": "fahren", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Weich", "preis": 300, "wirkung": {"grip": 0.917, "drift": 0.917, "wet": 1.05, "rough": 0.857}, "plus": "leicht zu fahren", "minus": "ungenau"},
		{"name": "Direkt", "preis": 900, "wirkung": {"grip": 1.133, "drift": 1.133, "wet": 0.95, "rough": 1.091}, "plus": "präzise", "minus": "nervös bei Tempo"},
		{"name": "Großer Einschlag", "preis": 1600, "kg": 4.0, "wirkung": {"top": -2.4, "grip": 1.1, "drift": 1.3, "wet": 0.95, "damage": 1.058, "rough": 1.071}, "plus": "enge Kurven, Drift", "minus": "unruhig"},
	]},
	{"key": "lenkrad", "name": "Lenkrad", "gruppe": "fahren", "vorn": 1.0, "klein": true, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Groß", "preis": 150, "kg": 1.0, "wirkung": {"grip": 0.95, "drift": 0.95, "wet": 1.033, "rough": 0.923}, "plus": "feinfühlig", "minus": "langsam"},
		{"name": "Sport", "preis": 600, "kg": -1.0, "wirkung": {"grip": 1.067, "drift": 1.067, "rough": 1.053}, "plus": "schnelle Lenkung", "minus": "anstrengend"},
		{"name": "Holz", "preis": 800, "wirkung": {"wet": 0.967, "rough": 0.909}, "plus": "schön anzusehen", "minus": "rutschig"},
	]},
	{"key": "kuehlung", "name": "Kühlung", "gruppe": "antrieb", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Großer Kühler", "preis": 900, "kg": 15.0, "wirkung": {"top": -3.6, "grip": 0.983, "drain": 0.806, "damage": 0.948}, "plus": "Nitro länger nutzbar", "minus": "schwerer, mehr Luftwiderstand"},
	]},
	{"key": "auspuff", "name": "Auspuff", "gruppe": "antrieb", "vorn": 0.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Leise", "preis": 300, "kg": 3.0, "wirkung": {"accel": 0.964, "top": -2.4, "rough": 0.882}, "plus": "angenehm", "minus": "etwas weniger Leistung"},
		{"name": "Sport", "preis": 900, "kg": -4.0, "wirkung": {"accel": 1.073, "top": 3.6, "fuel": 1.03, "rough": 1.111}, "plus": "kerniger Klang", "minus": "laut"},
		{"name": "Doppelrohr", "preis": 1400, "kg": 6.0, "wirkung": {"accel": 1.073, "top": 4.8, "grip": 0.983, "fuel": 1.05, "drain": 0.943, "rough": 1.091}, "plus": "Optik und etwas Leistung", "minus": "laut"},
	]},
	{"key": "material", "name": "Material", "gruppe": "karosserie", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Stahl", "preis": 1500, "kg": 50.0, "wirkung": {"top": -3.6, "fuel": 1.08, "wet": 1.05, "damage": 0.786, "rough": 0.952}, "plus": "robust, billig", "minus": "schwer"},
		{"name": "Aluminium", "preis": 4000, "kg": -100.0, "wirkung": {"top": 2.4, "fuel": 0.95}, "plus": "leichter", "minus": "teurer"},
		{"name": "Carbon", "preis": 12000, "kg": -220.0, "wirkung": {"top": 7.2, "fuel": 0.88, "drift": 1.05, "wet": 0.95, "damage": 1.375, "rough": 1.091}, "plus": "sehr leicht", "minus": "teuer, bricht leicht"},
	]},
	{"key": "stoss", "name": "Stoßfänger", "gruppe": "karosserie", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Verstärkt vorn", "preis": 900, "kg": 45.0, "wirkung": {"top": -2.4, "fuel": 1.02, "damage": 0.786}, "plus": "schützt Motor", "minus": "kopflastig"},
		{"name": "Rammschutz", "preis": 1500, "kg": 90.0, "wirkung": {"top": -7.2, "fuel": 1.05, "damage": 0.688, "rough": 1.053}, "plus": "schiebt andere weg", "minus": "schwer"},
		{"name": "Verstärkt hinten", "preis": 900, "kg": 45.0, "wirkung": {"top": -1.2, "fuel": 1.02, "drift": 1.083, "damage": 0.821}, "plus": "schützt Heck", "minus": "hecklastig", "vorn": 0.0},
	]},
	{"key": "boden", "name": "Unterboden", "gruppe": "karosserie", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Frontschürze", "preis": 700, "kg": 12.0, "wirkung": {"top": 1.2, "grip": 1.083, "wet": 1.033, "damage": 1.122}, "plus": "Halt vorn", "minus": "setzt auf", "vorn": 1.0},
		{"name": "Verkleidung", "preis": 1800, "kg": 30.0, "wirkung": {"top": 7.2, "grip": 1.033, "fuel": 0.94, "damage": 0.948, "rough": 0.952, "accel": 0.98}, "plus": "windschnittig", "minus": "schwerer"},
		{"name": "Diffusor", "preis": 1600, "kg": 10.0, "wirkung": {"grip": 1.117, "brake": 1.033, "drift": 0.933, "wet": 1.05, "damage": 1.1}, "plus": "Halt bei Tempo", "minus": "empfindlich", "vorn": 0.0},
	]},
	{"key": "scheiben", "name": "Scheiben", "gruppe": "karosserie", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Leichtbau", "preis": 1500, "kg": -35.0, "wirkung": {"accel": 1.036, "top": 1.2, "grip": 1.033, "brake": 1.017, "fuel": 0.98, "damage": 1.17, "rough": 1.2}, "plus": "leichter", "minus": "laut"},
	]},
	{"key": "sitze", "name": "Sitze", "gruppe": "innen", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Sport", "preis": 1200, "kg": -25.0, "wirkung": {"grip": 1.067, "fuel": 0.99, "rough": 1.154}, "plus": "guter Halt", "minus": "hart"},
		{"name": "Luxus", "preis": 2500, "kg": 30.0, "wirkung": {"fuel": 1.03, "rough": 0.769}, "plus": "sehr bequem", "minus": "schwer"},
		{"name": "Mehr Sitzplätze", "preis": 2000, "kg": 250.0, "wirkung": {"top": -3.6, "fuel": 1.08, "rough": 1.2, "seats": 1.25}, "plus": "mehr Fahrgäste", "minus": "schwer, enger", "bus": true, "fest": true},
	]},
	{"key": "tueren", "name": "Türen", "gruppe": "innen", "vorn": 0.5, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Drei Türen", "preis": 2500, "kg": 60.0, "wirkung": {"accel": 0.964, "fuel": 1.02, "damage": 1.058, "rough": 0.882, "dwell": 0.65, "seats": 0.92}, "plus": "schneller Fahrgastwechsel", "minus": "weniger Sitze", "bus": true, "fest": true},
	]},
	{"key": "extra1", "name": "Extra-Platz 1", "gruppe": "innen", "vorn": 0.0, "teile": EXTRAS},
	{"key": "extra2", "name": "Extra-Platz 2", "gruppe": "innen", "vorn": 0.0, "teile": EXTRAS},
	{"key": "extra3", "name": "Extra-Platz 3", "gruppe": "innen", "vorn": 0.0, "teile": EXTRAS},
	{"key": "licht", "name": "Licht", "gruppe": "karosserie", "vorn": 1.0, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Fernlicht", "preis": 600, "kg": 4.0, "wirkung": {"fuel": 1.01, "rough": 1.0, "licht": 1.7}, "plus": "weite Sicht nachts", "minus": "etwas mehr Verbrauch"},
	]},
	{"key": "hupe", "name": "Hupe", "gruppe": "innen", "vorn": 1.0, "optik": true, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Fanfare", "preis": 300, "kg": 2.0, "wirkung": {"rough": 1.034}, "plus": "lustig", "minus": "nervt"},
	]},
	{"key": "form", "name": "Karosserieform", "gruppe": "karosserie", "vorn": 0.5, "optik": true, "auto": true, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Business-Limousine", "preis": 0, "plus": "Stufenheck, gestreckte Motorhaube", "minus": ""},
		{"name": "Kombi", "preis": 1000, "plus": "langes Dach, steiles Heck", "minus": ""},
		{"name": "Coupé", "preis": 2000, "plus": "flaches Dach, zwei Türen", "minus": ""},
	]},
	{"key": "front", "name": "Front", "gruppe": "karosserie", "vorn": 0.5, "optik": true, "auto": true, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Schmal", "preis": 0, "plus": "schmale Scheinwerfer, flacher Grill", "minus": ""},
		{"name": "Breit", "preis": 800, "plus": "breiter Grill mit Chromrahmen", "minus": ""},
		{"name": "Sportlich", "preis": 1200, "plus": "große Lufteinlässe unten", "minus": ""},
	]},
	{"key": "heck", "name": "Heck", "gruppe": "karosserie", "vorn": 0.5, "optik": true, "auto": true, "teile": [
		{"name": "Serie", "preis": 0},
		{"name": "Eckig", "preis": 0, "plus": "zwei eckige Leuchten", "minus": ""},
		{"name": "Lichtband", "preis": 800, "plus": "durchgehendes Rücklicht", "minus": ""},
		{"name": "Doppelrohr", "preis": 1200, "plus": "eckige Leuchten, zwei Auspuffrohre", "minus": ""},
	]},
]

const RIM_COLORS := [Color(0.72, 0.73, 0.75), Color(0.06, 0.06, 0.07), Color(0.8, 0.08, 0.06), Color(0.85, 0.65, 0.18), Color(0.95, 0.95, 0.97)]


static func fresh() -> Dictionary:
	var t := {}
	for p in PARTS:
		t[p["key"]] = 0
	return t


## Platz mit allen Teilen (leer, wenn es ihn nicht gibt)
static func part(key: String) -> Dictionary:
	for p in PARTS:
		if p["key"] == key:
			return p
	return {}


static func level(t: Dictionary, key: String) -> int:
	var p: Dictionary = part(key)
	if p.is_empty():
		return 0
	var lv: int = int(t.get(key, 0))
	return lv if lv >= 0 and lv < (p["teile"] as Array).size() else 0


## Einzelnes Teil aus der Liste
static func item(key: String, lv: int) -> Dictionary:
	var p: Dictionary = part(key)
	if p.is_empty():
		return {}
	var list: Array = p["teile"]
	return list[clampi(lv, 0, list.size() - 1)]


## Stufe, die dem Serienteil des Modells entspricht (0 = kein eigenes Teil in der Liste)
static func serie_level(model: int, key: String) -> int:
	var n: String = str((Models.of(model)["serie"] as Dictionary).get(key, ""))
	if n == "":
		return 0
	var list: Array = part(key)["teile"]
	for i in range(list.size()):
		if list[i]["name"] == n:
			return i
	return 0


## Name für die Anzeige: Stufe 0 nennt das Serienteil
static func item_name(model: int, key: String, lv: int) -> String:
	if lv == 0:
		var n: String = str((Models.of(model)["serie"] as Dictionary).get(key, ""))
		if n != "":
			return "Serie: " + n
	return item(key, lv)["name"]


## Passt das Teil in dieses Modell? Alles passt überall, nur Sitzreihen und Türen gibt es nur im Bus
## und Karosserie-Teile nur beim PKW (Kjell: von der Karosserie muss es sinnvoll bleiben).
static func fits(model: int, key: String, lv: int) -> bool:
	if lv == 0:
		return true
	if item(key, lv).get("bus", false) and not Models.is_bus(model):
		return false
	if part(key).get("auto", false) and str(Models.of(model)["form"].get("art", "")) != "auto":
		return false
	return true


## Wirkung der Teile gegenüber dem Modell ab Werk
static func part_effects(model: int, t: Dictionary) -> Dictionary:
	var e: Dictionary = NEUTRAL.duplicate()
	var md: Dictionary = Models.of(model)
	e["strom"] = md["strom"]
	e["ohne_nitro"] = false
	for p in PARTS:
		var key: String = p["key"]
		var lv: int = level(t, key)
		if lv == 0 or not fits(model, key, lv):
			continue
		var sl: int = serie_level(model, key)
		if lv == sl:
			continue
		var it: Dictionary = item(key, lv)
		var w: Dictionary = it.get("wirkung", {})
		var ab: Dictionary = item(key, sl).get("wirkung", {}) if sl > 0 else {}
		for k in w:
			if k == "top":
				e["top"] += float(w[k]) / 3.6
			else:
				e[k] *= float(w[k])
		if key != "motor" or it.has("ps"):   # Stufe 1 bis 3 bauen auf dem Serienmotor auf
			for k in ab:
				if k == "top":
					e["top"] -= float(ab[k]) / 3.6
				else:
					e[k] /= float(ab[k])
		if it.has("ps"):
			e["accel"] *= pow(float(it["ps"]) / float(md["ps"]), PS_POW)
			e["fuel"] *= clampf(float(it["mf"]) / float(md["mf"]), 0.6, 10.0)
			e["strom"] = it.get("strom", false)
		if it.get("ohne", false):
			e["ohne_nitro"] = true
	return e


## Wirkung für das Fahrmodell: Werte des Modells mal Teile. perf = false: ab Werk
static func effects(model: int, t: Dictionary, perf := true) -> Dictionary:
	var e: Dictionary = part_effects(model, t if perf else {})
	var b: Dictionary = Models.base(model)
	for k in b:
		if k == "top":
			e["top"] += float(b[k])
		else:
			e[k] *= float(b[k])
	return e


## Mehrgewicht eines Teils gegenüber dem Serienteil in kg als Vector2(vorn, hinten)
static func part_kg(model: int, key: String, lv: int) -> Vector2:
	var sl: int = serie_level(model, key)
	if lv == 0 or lv == sl or not fits(model, key, lv):
		return Vector2.ZERO
	var it: Dictionary = item(key, lv)
	var bus: bool = Models.is_bus(model)
	var kg: float = float(it.get("kg", 0.0))
	var f: float = float(it.get("vorn", part(key)["vorn"]))
	if it.has("ps"):
		kg -= float(Models.of(model)["mkg"])
	else:
		if key != "motor":
			kg -= float(item(key, sl).get("kg", 0.0)) if sl > 0 else 0.0
		if bus and not it.get("fest", false):
			kg *= BUS_K
	if key == "motor" and engine_rear(model):
		f = 0.0
	return Vector2(kg * f, kg * (1.0 - f))


## Motor im Heck: Busse (außer dem Oldtimer mit langer Nase), Stadtflitzer, Formelwagen und Panzer
static func engine_rear(model: int) -> bool:
	var md: Dictionary = Models.of(model)
	return (md["bus"] and not md["form"].has("nase") and md["form"]["art"] == "bus") or md["id"] in ["stadtflitzer", "formelwagen", "panzer", "coupe"]


## Bauplan-Code zum Weitergeben, z. B. "1-3200-1": Modell und Stufen in Basis 36 mit Prüfzeichen
static func code(model: int, t: Dictionary) -> String:
	var body := ""
	for p in PARTS:
		body += _b36(level(t, p["key"]))
	while body.ends_with("0"):
		body = body.substr(0, body.length() - 1)
	var head: String = _b36(model / 36) + _b36(model % 36)
	var out := head
	for i in range(0, body.length(), 4):
		out += "-" + body.substr(i, 4)
	return out + "-" + _check(head + body)


## Code lesen. Ergebnis {"model": int, "tuning": Dictionary} oder {} bei Tippfehlern
static func decode(text: String) -> Dictionary:
	var s := text.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if s.length() < 3 or _check(s.substr(0, s.length() - 1)) != s.right(1):
		return {}
	for ch in s:
		if _v36(ch) < 0:
			return {}
	var model: int = _v36(s[0]) * 36 + _v36(s[1])
	if model >= Models.LIST.size():
		return {}
	var t := fresh()
	for i in range(mini(s.length() - 3, PARTS.size())):
		var lv: int = _v36(s[2 + i])
		var key: String = PARTS[i]["key"]
		if lv >= (PARTS[i]["teile"] as Array).size():
			return {}
		t[key] = lv
	return {"model": model, "tuning": t}


static func _b36(v: int) -> String:
	return "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"[clampi(v, 0, 35)]


static func _v36(ch: String) -> int:
	return "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ".find(ch)


static func _check(s: String) -> String:
	var sum := 7
	for i in range(s.length()):
		sum = (sum * 31 + _v36(s[i]) + i) % 1296
	return _b36(sum % 36)


## Für das Netz: kurze Liste der Stufen
static func pack(t: Dictionary) -> Array:
	var a: Array = []
	for p in PARTS:
		a.append(level(t, p["key"]))
	return a


static func unpack(a) -> Dictionary:
	var t := fresh()
	if a is Array:
		for i in range(mini(a.size(), PARTS.size())):
			t[PARTS[i]["key"]] = int(a[i])
	return t


## Sichtbare Teile ans Modell bauen (anbau.gd). m = Rückgabe von BusModel.make
static func decorate(m: Dictionary, t: Dictionary) -> void:
	load("res://anbau.gd").decorate(m, t)


## Ändern diese Teile die Karosserie selbst? Dann muss das Modell neu gebaut werden.
static func look(t: Dictionary) -> Dictionary:
	return {"form": level(t, "form"), "front": level(t, "front"), "heck": level(t, "heck")}
