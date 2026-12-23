extends RefCounted
## Fahrzeugliste (Baukasten): alle Modelle mit Klasse, Werten, Gewicht, Motor, Tank, Serienteilen und Form.
## Werte 1 bis 100 aus docs/Baukasten/Fahrzeuge.csv (Vorschläge). Der Stadtbus ist der Bezug: Er fährt genau
## wie vor dem Baukasten, alle anderen im Verhältnis dazu (siehe base).
## Die Nummer (Position in LIST) steht im Spielstand und geht ins Netz: neue Modelle nur hinten anhängen.
##
## w: [Beschleunigung, Höchsttempo, Robustheit, Handling, Bremsen, Reichweite, Verbrauch, Nitro, Drift, Nässe, Komfort]
## kg: vorn, hinten · ps, mkg, mf: Leistung, Gewicht und Verbrauchsfaktor des Serienmotors
## tank, v100: Liter und Liter je 100 km (bei strom: kWh) · serie: Teile ab Werk (tuning.gd), Namen wie dort
## form: siehe kfz_model.gd und bus_model.gd

const KLASSEN_BUS := ["Stadtbus", "Gelenkbus", "Kleinbus", "Überlandbus", "Doppeldecker", "Sonderbus"]
const KLASSEN_PKW := ["Kleinwagen", "Kompakt", "Limousine", "Sportwagen", "Muscle / Drift", "SUV / Gelände", "Elektro", "Nutzfahrzeug", "Sonstige"]
const START := 0               # Modell, das jeder von Anfang an besitzt

const LIST := [
	{"id": "stadtbus", "name": "Stadtbus", "bus": true, "klasse": "Stadtbus", "preis": 0, "plaetze": 60,
		"w": [35, 45, 70, 45, 45, 65, 60, 40, 20, 55, 60], "kg": [3900.0, 7100.0],
		"ps": 300, "mkg": 900, "mf": 5.7, "tank": 300.0, "v100": 40.0, "strom": false,
		"serie": {"motor": "Busdiesel"}, "form": {"art": "bus"},
		"plus": "Allrounder, gut auf allen Linien", "minus": "nichts besonders gut"},
	{"id": "limousine", "name": "Limousine", "bus": false, "klasse": "Limousine", "preis": 3000, "plaetze": 5,
		"w": [55, 70, 55, 65, 70, 70, 45, 55, 45, 75, 80], "kg": [650.0, 550.0],
		"ps": 150, "mkg": 140, "mf": 1.0, "tank": 60.0, "v100": 7.0, "strom": false,
		"serie": {"motor": "Vierzylinder", "antrieb": "Frontantrieb"}, "form": {"art": "auto", "typ": "limousine"},
		"plus": "stabil, ruhig, gut bei Regen", "minus": "schwerer"},
	{"id": "kleinwagen", "name": "Kleinwagen", "bus": false, "klasse": "Kleinwagen", "preis": 1500, "plaetze": 4,
		"w": [60, 50, 30, 80, 65, 40, 20, 45, 55, 50, 40], "kg": [550.0, 350.0],
		"ps": 75, "mkg": 110, "mf": 0.75, "tank": 40.0, "v100": 5.0, "strom": false,
		"serie": {"motor": "Spar-Vierzylinder", "antrieb": "Frontantrieb", "reifen": "Sparreifen"}, "form": {"art": "auto", "typ": "kleinwagen"},
		"plus": "leicht, sparsam, wendig", "minus": "wenig Höchsttempo"},
	{"id": "gelenkbus", "name": "Gelenkbus", "bus": true, "klasse": "Gelenkbus", "preis": 10000, "plaetze": 90,
		"w": [25, 40, 75, 30, 35, 60, 75, 35, 15, 50, 55], "kg": [7000.0, 10000.0],
		"ps": 360, "mkg": 900, "mf": 5.7, "tank": 350.0, "v100": 52.0, "strom": false,
		"serie": {"motor": "Busdiesel", "tueren": "Drei Türen"}, "form": {"art": "bus", "gelenke": 1},
		"plus": "viele Plätze, viel Geld je Halt", "minus": "träge, braucht Platz in engen Straßen"},
	{"id": "hybridbus", "name": "Hybrid-Stadtbus", "bus": true, "klasse": "Stadtbus", "preis": 8000, "plaetze": 60,
		"w": [40, 45, 70, 45, 48, 72, 45, 40, 20, 55, 65], "kg": [4200.0, 8000.0],
		"ps": 320, "mkg": 980, "mf": 4.5, "tank": 280.0, "v100": 30.0, "strom": false,
		"serie": {"motor": "Hybridmotor"}, "form": {"art": "bus", "dach": 1},
		"plus": "Allrounder, gut auf allen Linien", "minus": "nichts besonders gut"},
	{"id": "elektrobus", "name": "Elektro-Stadtbus", "bus": true, "klasse": "Stadtbus", "preis": 12000, "plaetze": 55,
		"w": [50, 40, 65, 48, 50, 40, 35, 45, 18, 55, 75], "kg": [5600.0, 8200.0],
		"ps": 340, "mkg": 700, "mf": 5.7, "tank": 350.0, "v100": 110.0, "strom": true,
		"serie": {"motor": "Großer Elektromotor", "extra1": "Klimaanlage"}, "form": {"art": "bus", "dach": 2},
		"plus": "Allrounder, gut auf allen Linien", "minus": "nichts besonders gut"},
	{"id": "doppelgelenkbus", "name": "Doppelgelenkbus", "bus": true, "klasse": "Gelenkbus", "preis": 25000, "plaetze": 130,
		"w": [15, 35, 75, 18, 28, 55, 90, 30, 10, 45, 50], "kg": [9000.0, 16000.0],
		"ps": 400, "mkg": 1000, "mf": 5.7, "tank": 420.0, "v100": 70.0, "strom": false,
		"serie": {"motor": "Busdiesel", "tueren": "Drei Türen"}, "form": {"art": "bus", "gelenke": 2},
		"plus": "viele Plätze, viel Geld je Halt", "minus": "träge, braucht Platz in engen Straßen"},
	{"id": "elektrogelenkbus", "name": "Elektro-Gelenkbus", "bus": true, "klasse": "Gelenkbus", "preis": 22000, "plaetze": 85,
		"w": [35, 35, 70, 28, 35, 35, 45, 40, 12, 48, 70], "kg": [8500.0, 12000.0],
		"ps": 420, "mkg": 900, "mf": 5.7, "tank": 500.0, "v100": 170.0, "strom": true,
		"serie": {"motor": "Großer Elektromotor", "tueren": "Drei Türen"}, "form": {"art": "bus", "gelenke": 1, "dach": 2},
		"plus": "viele Plätze, viel Geld je Halt", "minus": "träge, braucht Platz in engen Straßen"},
	{"id": "quartiersbus", "name": "Quartiersbus", "bus": true, "klasse": "Kleinbus", "preis": 5000, "plaetze": 25,
		"w": [55, 45, 45, 65, 60, 55, 40, 45, 35, 55, 55], "kg": [2300.0, 3600.0],
		"ps": 180, "mkg": 450, "mf": 3.4, "tank": 150.0, "v100": 24.0, "strom": false,
		"serie": {"motor": "Busdiesel"}, "form": {"art": "bus", "l": 8.6, "h": 2.9},
		"plus": "wendig, schnell, spart Sprit", "minus": "wenig Plätze"},
	{"id": "rufbus", "name": "Rufbus", "bus": true, "klasse": "Kleinbus", "preis": 4000, "plaetze": 12,
		"w": [60, 55, 40, 70, 65, 55, 30, 50, 40, 55, 50], "kg": [1400.0, 1500.0],
		"ps": 160, "mkg": 220, "mf": 1.5, "tank": 80.0, "v100": 11.0, "strom": false,
		"serie": {"motor": "Vierzylinder"}, "form": {"art": "auto", "typ": "kleinbus"},
		"plus": "wendig, schnell, spart Sprit", "minus": "wenig Plätze"},
	{"id": "shuttle", "name": "Shuttle", "bus": true, "klasse": "Kleinbus", "preis": 6000, "plaetze": 15,
		"w": [50, 40, 45, 65, 60, 40, 25, 35, 30, 55, 60], "kg": [1300.0, 1400.0],
		"ps": 140, "mkg": 220, "mf": 1.4, "tank": 60.0, "v100": 11.0, "strom": false,
		"serie": {"motor": "Vierzylinder", "sitze": "Luxus"}, "form": {"art": "auto", "typ": "shuttle"},
		"plus": "wendig, schnell, spart Sprit", "minus": "wenig Plätze"},
	{"id": "ueberlandbus", "name": "Überlandbus", "bus": true, "klasse": "Überlandbus", "preis": 15000, "plaetze": 50,
		"w": [35, 70, 70, 45, 50, 90, 55, 50, 18, 65, 70], "kg": [4300.0, 8200.0],
		"ps": 360, "mkg": 950, "mf": 5.7, "tank": 400.0, "v100": 32.0, "strom": false,
		"serie": {"motor": "Busdiesel", "tank": "Groß", "getriebe": "Lang"}, "form": {"art": "bus", "l": 12.4, "h": 3.25},
		"plus": "hohes Tempo, großer Tank", "minus": "langsam beim Ein- und Aussteigen"},
	{"id": "reisebus", "name": "Reisebus", "bus": true, "klasse": "Überlandbus", "preis": 20000, "plaetze": 45,
		"w": [30, 75, 70, 40, 48, 95, 60, 50, 15, 65, 90], "kg": [5000.0, 9500.0],
		"ps": 450, "mkg": 1100, "mf": 5.7, "tank": 500.0, "v100": 28.0, "strom": false,
		"serie": {"motor": "Busdiesel", "sitze": "Luxus", "tank": "Groß", "extra1": "Klimaanlage"}, "form": {"art": "bus", "l": 13.0, "h": 3.7, "hoch": 1},
		"plus": "hohes Tempo, großer Tank", "minus": "langsam beim Ein- und Aussteigen"},
	{"id": "rundfahrtbus", "name": "Rundfahrtbus (oben offen)", "bus": true, "klasse": "Doppeldecker", "preis": 18000, "plaetze": 80,
		"w": [20, 35, 55, 25, 35, 60, 75, 30, 10, 40, 45], "kg": [4700.0, 8300.0],
		"ps": 300, "mkg": 950, "mf": 5.7, "tank": 300.0, "v100": 48.0, "strom": false,
		"serie": {"motor": "Busdiesel"}, "form": {"art": "bus", "l": 11.0, "deck": 1},
		"plus": "sehr viele Plätze, eigene Aufträge", "minus": "hoch, kippt in schnellen Kurven, langsam"},
	{"id": "doppeldecker", "name": "Doppeldecker", "bus": true, "klasse": "Doppeldecker", "preis": 18000, "plaetze": 100,
		"w": [22, 40, 65, 22, 35, 60, 78, 30, 10, 45, 65], "kg": [5000.0, 9000.0],
		"ps": 330, "mkg": 950, "mf": 5.7, "tank": 320.0, "v100": 48.0, "strom": false,
		"serie": {"motor": "Busdiesel"}, "form": {"art": "bus", "l": 11.4, "deck": 2},
		"plus": "sehr viele Plätze", "minus": "hoch, kippt in schnellen Kurven, langsam"},
	{"id": "schulbus", "name": "Schulbus", "bus": true, "klasse": "Sonderbus", "preis": 7000, "plaetze": 50,
		"w": [30, 40, 75, 38, 45, 60, 60, 30, 18, 55, 45], "kg": [3300.0, 6200.0],
		"ps": 240, "mkg": 800, "mf": 5.0, "tank": 220.0, "v100": 34.0, "strom": false,
		"serie": {"motor": "Busdiesel"}, "form": {"art": "bus", "l": 10.4},
		"plus": "passt zu den BSZ-ET-Aufträgen", "minus": ""},
	{"id": "oldtimerbus", "name": "Oldtimer-Bus", "bus": true, "klasse": "Sonderbus", "preis": 14000, "plaetze": 40,
		"w": [20, 30, 40, 30, 25, 45, 80, 20, 30, 35, 35], "kg": [4200.0, 4300.0],
		"ps": 130, "mkg": 700, "mf": 5.0, "tank": 160.0, "v100": 42.0, "strom": false,
		"serie": {"motor": "Busdiesel", "lenkrad": "Holz", "bremse": "Trommel"}, "form": {"art": "bus", "l": 9.4, "h": 2.85, "nase": 1},
		"plus": "Spaß, eigene Aufträge", "minus": ""},
	{"id": "partybus", "name": "Partybus", "bus": true, "klasse": "Sonderbus", "preis": 16000, "plaetze": 45,
		"w": [28, 40, 55, 32, 40, 55, 70, 70, 25, 45, 70], "kg": [3800.0, 7400.0],
		"ps": 280, "mkg": 900, "mf": 5.7, "tank": 240.0, "v100": 44.0, "strom": false,
		"serie": {"motor": "Busdiesel", "extra1": "Musikanlage"}, "form": {"art": "bus", "l": 11.0, "party": 1},
		"plus": "Spaß, eigene Aufträge", "minus": ""},
	{"id": "stadtflitzer", "name": "Stadtflitzer", "bus": false, "klasse": "Kleinwagen", "preis": 1000, "plaetze": 2,
		"w": [65, 45, 25, 88, 65, 35, 15, 40, 60, 45, 35], "kg": [400.0, 350.0],
		"ps": 60, "mkg": 95, "mf": 0.7, "tank": 30.0, "v100": 4.2, "strom": false,
		"serie": {"motor": "Spar-Vierzylinder", "antrieb": "Heckantrieb"}, "form": {"art": "auto", "typ": "flitzer"},
		"plus": "leicht, sparsam, wendig", "minus": "wenig Höchsttempo"},
	{"id": "kompakt", "name": "Kompakt", "bus": false, "klasse": "Kompakt", "preis": 4000, "plaetze": 5,
		"w": [65, 65, 45, 75, 70, 55, 35, 60, 65, 60, 55], "kg": [700.0, 450.0],
		"ps": 120, "mkg": 130, "mf": 0.9, "tank": 50.0, "v100": 6.0, "strom": false,
		"serie": {"motor": "Vierzylinder", "antrieb": "Frontantrieb", "reifen": "Allwetter"}, "form": {"art": "auto", "typ": "kompakt"},
		"plus": "Allrounder, gut zum Driften", "minus": ""},
	{"id": "kompaktsport", "name": "Kompakt-Sport", "bus": false, "klasse": "Kompakt", "preis": 7000, "plaetze": 5,
		"w": [75, 75, 45, 80, 78, 50, 45, 70, 75, 60, 45], "kg": [750.0, 500.0],
		"ps": 200, "mkg": 160, "mf": 1.3, "tank": 50.0, "v100": 8.0, "strom": false,
		"serie": {"motor": "Sportmotor", "antrieb": "Frontantrieb", "fahrwerk": "Sport (tiefer)", "reifen": "Sport", "auspuff": "Sport"}, "form": {"art": "auto", "typ": "kompaktsport"},
		"plus": "Allrounder, gut zum Driften", "minus": ""},
	{"id": "oberklasse", "name": "Oberklasse", "bus": false, "klasse": "Limousine", "preis": 12000, "plaetze": 5,
		"w": [60, 80, 60, 65, 75, 75, 55, 60, 40, 80, 95], "kg": [1000.0, 900.0],
		"ps": 190, "mkg": 190, "mf": 1.2, "tank": 75.0, "v100": 9.5, "strom": false,
		"serie": {"motor": "Sechszylinder", "antrieb": "Heckantrieb", "sitze": "Luxus", "fahrwerk": "Luftfederung", "getriebe": "Automatik"}, "form": {"art": "auto", "typ": "oberklasse"},
		"plus": "stabil, ruhig, gut bei Regen", "minus": "schwerer"},
	{"id": "coupe", "name": "Coupé", "bus": false, "klasse": "Sportwagen", "preis": 18000, "plaetze": 2,
		"w": [80, 90, 40, 85, 85, 55, 70, 80, 70, 40, 45], "kg": [640.0, 800.0],
		"ps": 260, "mkg": 260, "mf": 1.45, "tank": 65.0, "v100": 13.0, "strom": false,
		"serie": {"motor": "Achtzylinder", "antrieb": "Heckantrieb", "reifen": "Sport", "bremse": "Sport"}, "form": {"art": "auto", "typ": "coupe"},
		"plus": "schnell, starker Motor", "minus": "teuer, bei Nässe heikel"},
	{"id": "roadster", "name": "Roadster", "bus": false, "klasse": "Sportwagen", "preis": 17000, "plaetze": 2,
		"w": [82, 88, 35, 88, 82, 50, 70, 75, 72, 35, 35], "kg": [620.0, 680.0],
		"ps": 220, "mkg": 160, "mf": 1.3, "tank": 60.0, "v100": 13.0, "strom": false,
		"serie": {"motor": "Sportmotor", "antrieb": "Heckantrieb", "reifen": "Sport"}, "form": {"art": "auto", "typ": "roadster"},
		"plus": "schnell, starker Motor", "minus": "teuer, bei Nässe heikel"},
	{"id": "musclecar", "name": "Muscle-Car", "bus": false, "klasse": "Muscle / Drift", "preis": 14000, "plaetze": 4,
		"w": [85, 80, 55, 45, 60, 50, 85, 90, 90, 30, 40], "kg": [880.0, 720.0],
		"ps": 235, "mkg": 260, "mf": 1.45, "tank": 70.0, "v100": 16.0, "strom": false,
		"serie": {"motor": "Achtzylinder", "antrieb": "Heckantrieb", "auspuff": "Doppelrohr"}, "form": {"art": "auto", "typ": "muscle"},
		"plus": "Hinterradantrieb, Drift", "minus": "schlechtes Handling"},
	{"id": "driftcoupe", "name": "Drift-Coupé", "bus": false, "klasse": "Muscle / Drift", "preis": 11000, "plaetze": 2,
		"w": [75, 75, 40, 75, 65, 45, 60, 75, 100, 35, 35], "kg": [650.0, 600.0],
		"ps": 190, "mkg": 190, "mf": 1.2, "tank": 55.0, "v100": 11.0, "strom": false,
		"serie": {"motor": "Sechszylinder", "antrieb": "Heckantrieb", "reifen": "Drift", "lenkung": "Großer Einschlag"}, "form": {"art": "auto", "typ": "drift"},
		"plus": "Hinterradantrieb, Drift", "minus": "schlechtes Handling"},
	{"id": "suv", "name": "SUV", "bus": false, "klasse": "SUV / Gelände", "preis": 9000, "plaetze": 5,
		"w": [45, 55, 85, 45, 55, 65, 70, 45, 30, 75, 70], "kg": [1050.0, 950.0],
		"ps": 190, "mkg": 190, "mf": 1.2, "tank": 75.0, "v100": 12.0, "strom": false,
		"serie": {"motor": "Sechszylinder", "antrieb": "Allrad"}, "form": {"art": "auto", "typ": "suv"},
		"plus": "schwer, robust, gut am Hang", "minus": "durstig, langsam in Kurven"},
	{"id": "gelaendewagen", "name": "Geländewagen", "bus": false, "klasse": "SUV / Gelände", "preis": 11000, "plaetze": 5,
		"w": [40, 50, 95, 40, 55, 70, 75, 35, 25, 85, 55], "kg": [1200.0, 1150.0],
		"ps": 180, "mkg": 200, "mf": 1.2, "tank": 90.0, "v100": 15.0, "strom": false,
		"serie": {"motor": "Sechszylinder", "antrieb": "Allrad", "reifen": "Gelände", "fahrwerk": "Höhergelegt"}, "form": {"art": "auto", "typ": "gelaende"},
		"plus": "schwer, robust, gut am Hang", "minus": "durstig, langsam in Kurven"},
	{"id": "ekompakt", "name": "E-Kompakt", "bus": false, "klasse": "Elektro", "preis": 10000, "plaetze": 5,
		"w": [75, 55, 50, 70, 70, 30, 30, 55, 35, 60, 70], "kg": [800.0, 850.0],
		"ps": 150, "mkg": 250, "mf": 1.0, "tank": 55.0, "v100": 16.0, "strom": true,
		"serie": {"motor": "Elektromotor", "antrieb": "Frontantrieb"}, "form": {"art": "auto", "typ": "ekompakt"},
		"plus": "kräftig beim Anfahren, leise", "minus": "kleine Reichweite, schwerer Akku"},
	{"id": "esport", "name": "E-Sport", "bus": false, "klasse": "Elektro", "preis": 22000, "plaetze": 2,
		"w": [95, 80, 45, 82, 80, 30, 45, 85, 60, 55, 50], "kg": [850.0, 1000.0],
		"ps": 300, "mkg": 300, "mf": 1.3, "tank": 75.0, "v100": 24.0, "strom": true,
		"serie": {"motor": "Elektromotor", "antrieb": "Allrad"}, "form": {"art": "auto", "typ": "esport"},
		"plus": "kräftig beim Anfahren, leise", "minus": "kleine Reichweite, schwerer Akku"},
	{"id": "taxi", "name": "Taxi", "bus": false, "klasse": "Nutzfahrzeug", "preis": 3500, "plaetze": 5,
		"w": [50, 60, 60, 55, 65, 80, 40, 40, 35, 65, 70], "kg": [700.0, 600.0],
		"ps": 130, "mkg": 140, "mf": 0.9, "tank": 60.0, "v100": 6.5, "strom": false,
		"serie": {"motor": "Vierzylinder", "antrieb": "Frontantrieb"}, "form": {"art": "auto", "typ": "taxi"},
		"plus": "eigene Aufträge", "minus": "kein Rennwagen"},
	{"id": "lieferwagen", "name": "Lieferwagen", "bus": false, "klasse": "Nutzfahrzeug", "preis": 4500, "plaetze": 3,
		"w": [30, 45, 65, 40, 50, 75, 55, 30, 20, 60, 35], "kg": [1150.0, 950.0],
		"ps": 130, "mkg": 180, "mf": 1.0, "tank": 80.0, "v100": 10.0, "strom": false,
		"serie": {"motor": "Vierzylinder", "antrieb": "Heckantrieb"}, "form": {"art": "auto", "typ": "lieferwagen"},
		"plus": "eigene Aufträge", "minus": "kein Rennwagen"},
	{"id": "quad", "name": "Quad", "bus": false, "klasse": "Sonstige", "preis": 1200, "plaetze": 2,
		"w": [80, 40, 20, 75, 55, 20, 15, 40, 80, 25, 10], "kg": [130.0, 170.0],
		"ps": 40, "mkg": 60, "mf": 0.6, "tank": 14.0, "v100": 6.0, "strom": false,
		"serie": {"antrieb": "Allrad", "reifen": "Gelände"}, "form": {"art": "quad"},
		"plus": "sehr leicht, zieht schnell an, driftet gut", "minus": "kippt leicht, nimmt viel Schaden, bei Nässe heikel"},
	{"id": "panzer", "name": "Panzer", "bus": false, "klasse": "Sonstige", "preis": 30000, "plaetze": 3,
		"w": [20, 30, 100, 30, 40, 30, 100, 10, 10, 60, 15], "kg": [24000.0, 24000.0],
		"ps": 1500, "mkg": 2200, "mf": 40.0, "tank": 1200.0, "v100": 400.0, "strom": false,
		"serie": {"motor": "Panzerdiesel"}, "form": {"art": "panzer"},
		"plus": "sehr robust, schiebt alles weg", "minus": "sehr langsam, sehr durstig, träge"},
	{"id": "formelwagen", "name": "Formelwagen", "bus": false, "klasse": "Sonstige", "preis": 40000, "plaetze": 1,
		"w": [100, 100, 15, 95, 100, 20, 90, 90, 30, 15, 5], "kg": [350.0, 450.0],
		"ps": 900, "mkg": 150, "mf": 8.0, "tank": 100.0, "v100": 60.0, "strom": false,
		"serie": {"motor": "Formelmotor", "antrieb": "Heckantrieb", "reifen": "Slicks", "spoiler": "Rennflügel", "bremse": "Keramik", "material": "Carbon"}, "form": {"art": "formel"},
		"plus": "schnellstes Fahrzeug, bremst und lenkt am besten", "minus": "sehr teuer, zerbrechlich, bei Nässe kaum fahrbar, kurze Reichweite"},
]

const W_KEYS := ["accel", "top", "robust", "grip", "brake", "range", "fuel", "nitro", "drift", "wet", "comfort"]


static func of(m: int) -> Dictionary:
	return LIST[clampi(m, 0, LIST.size() - 1)]


static func name_of(m: int) -> String:
	return of(m)["name"]


static func is_bus(m: int) -> bool:
	return of(m)["bus"]


static func by_id(id: String) -> int:
	for i in range(LIST.size()):
		if LIST[i]["id"] == id:
			return i
	return 0


## Wert 1 bis 100 aus der Tabelle, z. B. wert(1, "accel")
static func wert(m: int, key: String) -> float:
	return float(of(m)["w"][W_KEYS.find(key)])


## Modelle einer Klasse, das günstigste zuerst
static func in_klasse(klasse: String) -> Array:
	var out: Array = []
	for i in range(LIST.size()):
		if LIST[i]["klasse"] == klasse:
			out.append(i)
	out.sort_custom(func(a, b): return LIST[a]["preis"] < LIST[b]["preis"])
	return out


## Fahrwerte ab Werk als Faktoren für bus.gd. Beim Stadtbus ist alles 1 (top: Zuschlag in m/s).
static func base(m: int) -> Dictionary:
	var a: float = wert(m, "accel") / 35.0
	return {
		"accel": a if a >= 1.0 else 0.4 + 0.6 * a,
		"top": (wert(m, "top") - 45.0) * 1.2 / 3.6,
		"brake": pow(wert(m, "brake") / 45.0, 0.8),
		"grip": pow(wert(m, "grip") / 45.0, 0.8),
		"drain": clampf(40.0 / wert(m, "nitro"), 0.4, 2.0),
		"drift": clampf(pow(wert(m, "drift") / 20.0, 0.3), 0.7, 1.6),
		"wet": clampf(pow(wert(m, "wet") / 55.0, 0.5), 0.5, 1.4),
		"rough": clampf(60.0 / wert(m, "comfort"), 0.5, 3.0),
		"damage": clampf(pow(70.0 / wert(m, "robust"), 0.8), 0.6, 2.5),
	}
