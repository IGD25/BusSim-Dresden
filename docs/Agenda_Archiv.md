# Bus-Simulator Dresden: Agenda-Archiv

> Stand 30.12.2026. Ausführliche Texte der früheren Agenda, unverändert. Der aktuelle Überblick steht in [Agenda.md](Agenda.md). Einzelne Angaben hier sind überholt.

Stand 27.12.2026 · Version 40 (noch kein Release) · Straßen: Kopfsteinpflaster und echte Breite

Version 40: Straßen mit Kopfstein- und Betonpflaster und mit gemessener Breite aus OpenStreetMap (Abschnitt „Straßen: Belag und Breite“). Ohne Grafikkarte getestet.

Version 39: In der Werkstatt kann man Teile vormerken, mit allen zusammen Probe fahren und unter „Geplant“ den Gesamtpreis sehen (Wunsch von Kjell). Ohne Grafikkarte getestet.

Version 38: 35 Fahrzeuge mit eigenen Fahrwerten, 113 Teile, 3D-Werkstatt, neues Hauptmenü, Klassen D bis S, Kraftstoff, Skins je Modell. Dazu das Straßenleben aus v32 und die Fahrerplätze aus v33, die in einem zweiten Zweig entstanden waren. Ohne Grafikkarte und im LAN nur mit Bots getestet, nicht auf echter Hardware.

Version 37: Fahrzeuge und Teile haben ein Gewicht vorn und hinten, das Fahrmodell richtet sich danach. Serienfahrzeuge fahren wie bisher. Auf der Liste: Dreierreihen beim Nitro im Rennen. Ohne Grafikkarte getestet, nicht auf echter Hardware.

Version 36: Nitro liegt auf der Straße und wird eingesammelt, Start mit 1/3 Tank. Ohne Grafik getestet, nicht auf echter Hardware.

Version 35: Nitro soll auf der Straße liegen statt sich selbst aufzufüllen. Nicht gebaut.

Version 34: Idee „Tagezirkus“ (Tageszyklus vom Host, Nachtrennen, Linienwahl mit Wartenden) eingetragen. Nichts davon gebaut.

Version 33: Baukasten-Entscheidungen eingetragen, Tabellen und Menü-Skizzen nach `docs/Baukasten/` übernommen (unabhängig von Google). Neu: alles in 3D, besseres Hauptmenü. Etappen 34 bis 42, Abschnitt „Plan Baukasten“. Noch nichts davon gebaut.

## Fahrerplätze (aus Release v33, 21.12.2026)

- Stadtbus, Limousine, Kleinwagen und Gelenkbus erhalten dreidimensionale Fahrerplätze. Mit C zwischen den Kameras wechseln, mit Q/E oder der rechten Maustaste umsehen. Der Bordcomputer zeigt die direkte Richtung zum nächsten Ziel. Die Minikarte bleibt in der Fahreransicht links neben dem Lenkrad.
- Die farbige Marke steht auf zwölf Uhr. Lenkrad und beide Vorderräder folgen dem wirksamen Lenkwinkel nach Geschwindigkeits- und Schadensbegrenzung. Beim Rückwärtsfahren wechselt die Drehrichtung des Fahrzeugs, die Bewegung des Lenkrads bleibt zur Eingabe passend.
- Nur das eigene Fahrzeug baut beim ersten Wechsel in die Innenansicht eine Kabine auf. Feste Innenraumteile teilen ein Mesh. Die Anzeigen nutzen eine gemeinsame 2D-Textur, die bei Wertänderungen bis zu 15 Mal je Sekunde neu gezeichnet wird. Spiegel und Schalter sind modelliert und haben keine eigene Kamerasicht oder Mausbedienung.
- Die vorhandene Stadt aus Version 32, Spielstände und Fahrwerte bleiben erhalten. Die Windows-Ausgabe enthält alle 273 Kacheln und fünf Linien.

## Straßenleben (aus Release v32, 21.12.2026)

- Die Standortwahl für parkende Fahrzeuge, Straßenmöbel und Marktstände läuft am Ende von `tools/osm/build_city.py`. Sie nutzt die tatsächlichen Flächen der generierten Karte. Die Ausstattung selbst ist eine gestalterische Ergänzung, keine Bestandsaufnahme. Die fertige Datei heißt `godot/data/streetlife.json`.
- Die neue Ausstattung ist rein optisch. Die Zahl der Wagen und Fußgänger im Verkehr, Fahrpläne, Kollisionen, LAN und Spielstand bleiben unabhängig davon. Die Wartenden zeigen die Belebung eines Halts und reagieren beim Einsteigen. Sie bilden keine verbindliche Fahrgastzählung ab.
- Die Gestaltung enthält Akzentfarben, bewegte Banner, Schirme bei Regen und warmes Licht am Abend. Die Leuchten sind Teil des Materials und benötigen keine zusätzlichen Lichtquellen.
- Vorschlag für die Leistung auf Schulrechnern ist die Stufe Mittel. Die fünf Grafikstufen begrenzen die Umgebung pro Modell. Der Sichtbereich wird nach 12 m Kamerabewegung oder einem Grafikwechsel aktualisiert. Der Test `godot --headless --path godot --script res://test_streets.gd` prüft die Grenzen und das Verhalten bei Ortswechseln.
- `build/v32-map` erzeugt die Kartendaten in GitHub Actions. `release/v32-windows` verwendet das geprüfte Archiv und baut ausschließlich die Windows-EXE. Der Quellstand für die Karte lässt sich mit dem mitgelieferten OSM-Ausschnitt, `build_city.py` und danach `lines_build.py` reproduzieren.

Version 31 · Spielmechanik (Etappen 25 bis 33) und Dresdner Gebäude aus v30

Release v31 für Windows und Mac (Universal) entsteht über den GitHub-Job `.github/workflows/build-v31.yml` (Zweig `release/v31-windows`): Er baut die Stadt aus den mitgelieferten Daten, lässt alle Tests laufen, exportiert beide Fassungen, prüft das Spielpaket und veröffentlicht das Release. Auf dem Mac liegt der Spielstand im Benutzerordner (kein Laufwerk H:).

Umgesetzt: geschützter Spielstand (25), KI nur auf Wunsch mit K (26), Driften mit der Leertaste und Nässe (27), Bestenlisten und eigene Rennen (28), Fahrgäste und Komfort (29), Linien-Bestenliste (30), Kleinwagen, Gelenkbus und Tuning (31), Aufträge BSZ ET (32), Takt und Abschleppen im LAN (33). Alle Tests laufen, LAN-Teile mit Bots auf einem Rechner geprüft. Nicht auf echter Hardware getestet. Linie 66 auf dem Kartenteil Mockritz – Marie-Wittich-Straße. Offen: 66 bis Nickern (Karte zu klein), Kollision des Gelenkbus-Nachläufers, Türen.

Version 30 · Dresdner Gebäude (aus der zweiten Kopie, Zweig release/v30-desktop, in Version 31 zusammengeführt)

- Das Stadtmodell bestimmt die Eingangsseite aus dem Grundriss und der Straße. Auf geeigneten Fronten befinden sich Vordächer, Läden und Markisen. Die Türen sind Teil der Fassade und lassen sich nicht öffnen.
- Rechteckige Häuser mit Satteldach erhalten zwei Giebelflächen und einen echten First. Bei verwinkelten Grundrissen bleibt die bisherige Dachberechnung erhalten. Die Kollisionsflächen bleiben unverändert.
- Neu gebaute Kacheln übertragen Wandlänge und Traufhöhe an den Shader. Für die neuen Details die Stadt aus den mitgelieferten Daten neu bauen. Windows und Mac verwenden dieselben Kacheln.

Version 30 · Plan Spielmechanik

Plan für die Spielmechanik mit Kjell abgestimmt: Etappen 25 bis 33 (Abschnitt „Plan Spielmechanik“). Bestenlisten für Rennen und Linien kommen dazu, Verkehrsregeln mit Bonus sind gestrichen.

- Beim Schließen werden laufende Töne und der Generator für das Motorgeräusch vor dem Szenenwechsel freigegeben.

Version 29 · Grafik und Wetter

- Der Abendhimmel hat eine warme Sonnenseite und eine kühlere Gegenseite. Bei Regen schwächt die Wolkendecke das direkte Licht ab. Wolken und Dunst folgen der Tageszeit. Bei Nacht hellt indirektes Stadtlicht den Bus und die Straßenränder auf.
- Fenster haben Sprossen, abgedunkelte Laibungen und unterschiedlich hohe Rollos. Das Licht in den Räumen variiert. Gehwegplatten sind versetzt verlegt. Pfützen und Lichtreflexe laufen über Fahrbahnmarkierungen hinweg.
- Feine Strukturen auf Blättern, Fenstern und Straßen blenden in der Entfernung aus. Ab „Hoch“ überblendet Godot die Schattenbereiche. Die bisherigen Grafikstufen bleiben erhalten.

Version 28

Etappe 20 ist im Quellcode umgesetzt. Die Einstellungen regeln KI-Autos und Fußgänger getrennt. Die Messung der Bildrate auf dem Schul-PC und der Klassenraumtest stehen aus.

Version 27. Der Spielstand liegt fest in `H:\BusSim\konto.json`, der Ordner wird bei Bedarf angelegt (ohne Laufwerk H: am alten Ort). Davor, Version 26: Zwei getrennt entstandene Stände sind zusammengeführt: Gelände mit echten Höhen (Etappe 23, aus der zweiten Kopie) und freie Kamera (Etappe 19) mit Grafikstufe „Maximal“ (aus dem Repository). Davor, Version 25: Grafikstufe „Maximal“ über Ultra, für starke Grafikkarten (echte Lichtverteilung, schärfere und weitere Schatten, volle Detailstufe, doppelt so viele beleuchtete Laternen). Davor, Version 24: freie Kamera (Etappe 19): rechte Maustaste zum Umschauen, Mausrad für den Abstand, Q und E für den Blick zur Seite. Das Repository liegt jetzt privat auf GitHub (`IGD25/BusSim-Dresden`). Davor, Version 23: Auto (Limousine) als zweites Fahrzeug neben dem Bus, wählbar in der Garage, gleiche Lenkung und Beschleunigung (Etappe 24). Davor, Version 22: Das ganze Projekt liegt als Repository vor (Ordner `BusSim-Dresden` mit `godot/`, `tools/osm/`, `docs/`, `CLAUDE.md`), zum Weiterarbeiten in Claude Code oder VS Code. Davor: 9 Rennfelder mit eigenen Zielen (Etappe 21), Einladung zum Rennen (I/J), 20 Lackierungen. Umgesetzt sind die Etappen 0 bis 14 und 16 bis 24 (mit 22b und 22c), die Lenkung, der gemeinsame Rennstart und die Einladung.

## Entschieden

- **Rahmen:** Klassenprojekt für mehr Spaß im Unterricht, kein privates Nebenprojekt. Die Frage nach einer Pausierung entfällt.
- **Eine offene Karte für alle:** Keine Modus-Auswahl, keine Runden, keine Live-Rangliste während der Fahrt. Jeder fährt mit seinem eigenen Geld. LAN bis 12 Spieler.
- **Bestenlisten (neu, 21.12.):** Es soll einen Rennscore geben und eine Bestenliste je Linie (wer sie am schnellsten und sichersten fährt). Angezeigt nach der Fahrt, nicht live.
- **Verkehrsregeln mit Bonus:** gestrichen (21.12.).
- **Spielprinzip:** Freies Fahren durch Dresden mit zufälligen Haltestellen. Mit L kann man stattdessen eine echte Buslinie fahren.
- **Buslinien (umgesetzt):** 61 Tharandter Straße – Fernsehturm (36/35 Halte, 19,2 km), 63 Tharandter Straße – Körnerplatz (39 Halte, 16,3 km), 85 Löbtau Süd – Striesen (27/28 Halte, 11 km), 62 Löbtau Süd – Johannstadt (21/22 Halte, 8 km). Jeweils beide Richtungen, Halte und Weg aus OpenStreetMap.
- **Karte (umgesetzt):** vom Altmarkt aus 3,0 km nach Westen, 5,6 km nach Osten, 2,8 km nach Norden und 4,4 km nach Süden. Dazu ein Streifen im Osten für die 61 (bis 9,3 km östlich, 1,5 km nach Norden und Süden).
- **Lenkung (umgesetzt):** Einstellung „Lenkung“ mit drei Stufen, Standard Normal (Querbeschleunigung 3, 5 oder 7 m/s²). Der KI-Gegner lenkt so gut wie der Spieler.
- **Extra-Turbo (umgesetzt):** Nitro bei 18 bis 22 km/h zünden: 3 Sekunden doppelte Nitro-Kraft ohne Tankverbrauch, Meldung „PERFEKT! EXTRA-TURBO“.
- **Rennfelder (umgesetzt, Etappe 21):** 9 Felder, jedes mit eigenem Ziel (Liste in Etappe 21). Blau = organisiert (Preis 1.000 €), Rot = illegal (200 € Einsatz). Am Ring und auf der Karte steht das Ziel.
- **Rennstart (umgesetzt):** Zum Countdown stehen alle Teilnehmer und der KI-Gegner am selben Punkt mit derselben Richtung und demselben Weg. Bis sie sich um 14 m getrennt haben, fahren sie durcheinander durch (Geisterstart). Das gilt auch im Ring vor dem Start und im Ziel nach dem Rennen.
- **Einladung (umgesetzt):** Im LAN lädt Taste I alle Mitspieler zum Rennen ein: in das Feld, in dem man steht, sonst in das nächste (man wird selbst dorthin gesetzt). Die anderen sehen 20 Sekunden lang „… lädt zum Rennen ein. J = annehmen“. Mit J steht man sofort mit im Ring. Danach startet das Rennen wie gewohnt.
- **Freie Kamera (umgesetzt, Etappe 19):** Rechte Maustaste halten und Maus bewegen: Im Fahrerplatz dreht man den Kopf, hinter dem Bus kreist die Kamera um den Bus. Mausrad: Abstand hinter dem Bus. Q und E: Blick nach links und rechts, solange die Taste gedrückt ist. Loslassen: Die Kamera dreht sanft zurück nach vorn.
- **Lackierungen (umgesetzt):** 20 eigene Designs ohne Marken, von 0 € bis 8.000 €. Neu ist eine Modellreihe im Stil der Autoklassen: Kompakt Rot, Mittelklasse Silber (im Stil der C-Klasse, so gewünscht), Business Blau, Oberklasse Schwarz, Gelände Oliv, Sport Mattgrau und Elektro Weiß. Dazu kommen Tarnmuster, Flammen und Neon. Keine Sterne, Logos oder echten Modellnamen.
- **Fußgänger:** Angefahrene Fußgänger fallen um und bleiben liegen. Sonst passiert nichts: kein Geldabzug, der Haltestellen-Bonus bleibt. Ein roter Kreis markiert die Stelle bis zu einer Entfernung von rund 150 m.
- **Höchstgeschwindigkeit:** 120 km/h ohne Nitro. Mit Nitro bis 150 km/h, solange der Tank reicht.
- **Wenden im Schritttempo:** Der Bus dreht sich im Stand auf der Stelle, etwa 180° in 3 Sekunden.
- **Haltestellen als Hauptquelle für Geld:** Anhalten unter 4 m/s, im Radius von 12 m, für 2 Sekunden. Echte Dresdner Haltestellen aus OpenStreetMap.
- **Karte:** M öffnet die große Karte mit Zoom, Verschieben und Rechtsklick zum Bus. Mitspieler, alle Rennfelder mit Ziel, bei Linienfahrt der ganze Linienweg, im Rennen das Ziel.
- **Keine Wetten.**
- **Rennbeginn:** Sobald mindestens 2 Spieler im selben Rennfeld stehen, startet ein Countdown. Wer zuerst am Ziel des Feldes ankommt, gewinnt. Allein startet nach 6 s ein KI-Gegner.
- **Nitro:** Shift hält Nitro, der Tank leert sich in 10 s. Start mit 1/3, mehr nur durch Einsammeln auf der Straße (Version 36), siehe „Nitro zum Einsammeln“.
- **Bremsen:** Betriebsbremse 3,5 m/s² bei 50 km/h, steigt bis 7 m/s² bei 120 km/h. Handbremse (Leertaste) 9 m/s². Beide brechen Nitro ab.
- **Einnahmen:** Haltestellen-Ziele, Linienhalte, Linien-Bonus, gefahrene Strecke, Rennpreise. Aufträge sind noch nicht gebaut.
- **Ausgaben:** Reparaturen, Lackierungen, Einsätze bei illegalen Rennen.
- **Schaden:** Front, Seite, Heck, Motor einzeln, als Seitengrafik und am Modell.
- **Werkstatt:** T im Stand. Reparatur kostet Geld nach Schadenshöhe. Von dort geht es auch in die Lackiererei.
- **Speicherstand:** Alles, was gespeichert wird (Name, Geld, Lackierungen, Fahrzeug, Einstellungen, Lenkung, Kamera-Abstand), steht in `H:\BusSim\spielstand.dat` (geschützte Binärdatei, Etappe 25). Der Ordner wird beim Start angelegt. Ohne beschreibbares Laufwerk H: liegt die Datei am alten Ort (`%APPDATA%\Godot\app_userdata\Bus Simulator Dresden\`). Der Ort steht in den Einstellungen, `--speicher=ORDNER` gibt einen anderen vor.
- **Verkehr:** Die beiden Regler wirken beim Übernehmen im Hauptmenü oder in der Pause. Jeder Rechner behält im LAN seine eigenen Werte.
- **Gelände (umgesetzt, Etappe 23):** echte Höhen aus dem DGM1 von Geodaten Sachsen, im Spiel als 20-m-Raster. Vom Elbufer (etwa 9 m unter dem Altmarkt) bis Bühlau (etwa 175 m darüber).
- **Basis:** das Repository `BusSim-Dresden`, privat auf GitHub (`IGD25/BusSim-Dresden`): Godot-Projekt in `godot/`, Python-Werkzeuge in `tools/osm/`, Doku in `docs/`, Hinweise für Claude Code in `CLAUDE.md`. Die Kartenkacheln liegen nicht im Git (eigenes ZIP oder neu bauen, siehe README).
- **Arbeitsweise:** Je Befehl eine oder mehrere Etappen, Schritte so klein, dass sie in eine Unterrichtsstunde passen.

## Netzwerk-Architektur (Hybrid, umgesetzt)

- **Jeder rechnet seine Welt selbst:** eigener Bus, eigener KI-Verkehr, eigene Fußgänger und Straßenbahnen.
- **Zustände werden verteilt:** Position, Richtung, Tempo, Lenkung, Schaden, Nitro an/aus, Extra-Turbo, Nummer des Rennfeldes, Kontostand und Linie gehen 15-mal pro Sekunde an alle. Fremde Busse werden 120 ms verzögert und dadurch glatt gezeigt.
- **Vollvernetzung:** Broadcast auf UDP 7789, ENet auf UDP 7788. Von zwei Rechnern verbindet sich der mit der kleineren Kennung. Jede ausgehende Verbindung hat ihren eigenen kleinen ENet-Host.
- **Spieler-Nummer:** kleinste freie Nummer 1 bis 12.
- **Rennen im Netz:** Ein Rennen gilt für ein Feld (Nummer 1 bis 9). Rennhost zufällig unter den Teilnehmern, Zeitabgleich über 5 Pings, Countdown 7 s. Startpunkt, Richtung und Weg berechnet jeder Rechner selbst aus denselben Kartendaten, deshalb sind sie überall gleich.
- **Einladung:** eine Nachricht an alle mit Feldnummer und Name. Wer annimmt, setzt seinen eigenen Bus ins Feld. Mehr braucht das Netz nicht.
- **Bus gegen Bus:** rechnet der Spieler mit der kleineren Nummer (unter 1,5 m/s kein Schaden). Durchlässige Busse (Geisterstart) zählen nicht.
- **Ausfall:** Wer das Spiel beendet, meldet sich ab. Bei einem Absturz merkt ENet das nach 10 bis 30 s.
- **Linien im Netz:** Mitspieler sehen an deinem Bus „63  Körnerplatz“, in freier Fahrt „Sonderfahrt“.
- **Gemischte Versionen:** Alle müssen dieselbe EXE haben. Ältere EXEs verstehen die Feldnummern nicht.

## Offen

1. **Lenkung:** Passt Normal als Standard, oder soll es Sportlich sein?
2. **Extra-Turbo:** Passen Fenster (18 bis 22 km/h), Dauer (3 s) und Stärke (doppelt)?
3. **Rennstart:** Gefällt der Geisterstart, oder lieber eine Startaufstellung nebeneinander?
4. **Rennfelder:** Passen Orte und Ziele? Sollen mehr Felder organisiert (blau) statt illegal sein? Jetzt sind 2 blau und 7 rot.
5. **Entwicklungsrechner:** Welcher Rechner ist dein privater? Dort Godot 4.6.2 (mit Export-Vorlagen) und Python einrichten (README).
6. **Bestätigung der Standardwerte** (siehe Vorschläge): Renderer, Rennpreise, Einsatz, Abbruchregeln, Reparatur ohne Zeit, Linien-Bonus, Preise der Lackierungen.
7. **Buslinien:** Fahrplan und Pünktlichkeit oder ohne (jetzt: ohne)?
8. **Gelände:** Passt die Stärke am Hang (60 % der echten Hangabtriebskraft)? Passen die Brücken (lichte Höhe 4,8 m über Straßen und Gleisen)?
9. **Verkehr:** Passen die Obergrenze von jeweils 300 und die Standardwerte auf den Schul-PCs?
10. **Nitro-Effekt:** Stärke im Test prüfen, eventuell Schalter „Kamerawackeln aus“.
11. **Leistung der größeren Karte:** Bildrate auf den Schul-PCs messen (Testliste).
12. **Freie Kamera:** Passt die Mausempfindlichkeit? Soll die Maus nach oben die Kamera heben statt senken (umkehrbar machen)?

## Vorschläge (umgesetzt, noch nicht bestätigt)

Diese Werte hat Kjell nicht vorgegeben. Sie sind eingesetzt, damit alles testbar ist. Geldwerte stehen in `godot/economy.gd`, Lenkstufen und Extra-Turbo in `godot/bus.gd`, Rennfelder in `godot/race.gd` (FIELD_DEFS), Lackierungen in `godot/skins.gd`.

- **Renderer:** Forward+, bei Problemen automatisch der einfachere Modus (OpenGL).
- **Vorschlag für die Straßenansicht** – Positionen von Türen sowie ergänzende Läden und Farben sind Näherungen. Die Auswahl der zur Straße gerichteten Hausseite verwendet den nächsten oberirdischen Straßenverlauf.
- **Grafik** – Die neuen Werte für Licht, Dunst und Reflexe sind Vorschläge. Die Bildrate im Regen und die Übergänge der Schatten auf dem Schul-PC prüfen.
- **Verkehr** – Jeweils 0 bis 300. Die Vorgaben „Ruhig“, „Standard“ und „Voll“ setzen beide Regler auf 40, 120 oder 300. Neue Konten und alte Konten ohne diese Felder starten mit 120 pro Gruppe. Die Sichtweiten betragen 400 m für Autos und 200 m für Fußgänger.
- **Geld:** Startgeld 500 €, Haltestelle 100 €, Bonus 50 € ohne Unfall, Fahrgeld 1 € je 100 m, Reparatur 1,5 € je Prozent. Seit Etappe 20 entfällt die bisherige Strafe von 100 € für Fußgängerkontakt.
- **Linien:** Jeder Linienhalt bringt 100 € plus 50 € ohne Unfall, die ganze Linie 500 € Bonus. Die 63 bringt damit 6.200 € in etwa einer halben Stunde.
- **Rennen:** Organisiert 1.000 € Preis, illegal 200 € Einsatz je Fahrer. Gegen die KI: 300 € Preis bzw. 200 € gegen 200 €.
- **Abbruch:** Wer aufgibt oder die Verbindung trennt, bekommt seinen Einsatz nicht zurück. Fällt der Rennhost aus, bekommen alle ihren Einsatz zurück. Nach 10 Minuten ohne Ziel wird abgebrochen.
- **Rennfeld-Sperre:** 15 Sekunden nach einem Rennen reagieren Rennfelder nicht, weil manche Ziele neben einem anderen Feld liegen (zum Beispiel Hauptbahnhof und Postplatz).
- **Einladung:** gilt 20 Sekunden.
- **Geisterstart:** endet bei 14 m Abstand, frühestens 1,5 s nach „LOS“.
- **Lackierungen:** Preise 0 € bis 8.000 €. Modellreihe: Kompakt 1.500 €, Mittelklasse 2.500 €, Elektro 3.000 €, Business 3.500 €, Gelände 4.000 €, Sport 5.000 €, Oberklasse 6.000 €. Tarnmuster 2.000 €, Flammen 3.200 €, Neon 4.000 €.
- **Reparatur:** kostet Geld, aber keine Zeit.
- **Sichtweite der Gebäude:** Niedrig 1.700 m, Mittel 2.500 m, Hoch 3.500 m, Ultra und Maximal unbegrenzt.
- **Grafikstufen:** Niedrig, Mittel, Hoch (Standard), Ultra, Maximal. Maximal (Vorschlag, Werte in `gfx.gd` und `city.gd`): SDFGI (Licht prallt von Wänden und Straße ab), Sonnenschatten 8192 Bildpunkte bis 900 m, Umgebungsverdeckung und Spiegelungen auf höchster Stufe, MSAA 8x, Texturfilter 16x, volle Modelldetails, Bäume bis 3.500 m, Markierungen, Büsche und Laternen deutlich weiter sichtbar, 48 statt 24 beleuchtete Laternen, weniger Dunst als Ultra. Laternen mit eigenen Schatten wurden probiert und wieder entfernt (dunkler und sehr teuer). Mit Software-Grafik gemessen: etwa doppelt so viel Grafikspeicher wie Hoch (1,4 statt 0,6 GB).
- **Freie Kamera:** 0,23° Drehung je Bildpunkt Mausbewegung, Q/E drehen 85° zur Seite, im Fahrerplatz höchstens 120° zur Seite, nach unten 50°, nach oben 35°. Hinter dem Bus bleibt die Kamera zwischen 4° und 70° über dem Bus. Mausrad: 10 % je Raste, 0,6- bis 2,2-facher Abstand, wird im Konto gespeichert. Zurückdrehen nach dem Loslassen in etwa 1 s. Werte oben in `godot/main.gd` (`LOOK_*`, `ZOOM_*`).
- **Baustellen und Busspuren:** werden als normale Straßen gebaut (zum Beispiel die Nossener Brücke für die 61).
- Schaltung (Gänge) und Aufträge: noch nicht umgesetzt.

## Etappen

| # | Etappe | Ergebnis, das man prüfen kann | Umfang |
|---|---|---|---|
| 0 bis 14 | Grundspiel (erledigt) | Fahrmodell, Schaden, Nitro, Wirtschaft, Grafik, Lackierungen, Speicherstand, Karte, LAN, Rennen, Lasttest, Menüs | |
| 15 | Schul-Test und EXE (teilweise) | EXE und Anleitung für die Lehrkraft fertig; Klassenraumtest fehlt (macht Kjell mit der Testliste) | M |
| 16 | Grafik-Durchgang (erster Teil erledigt) | Tageszeiten, Regen, Straßenbahnen, Fahrerplatz, Geräusche | M |
| 17 | Nitro-Effekt (erledigt) | Bildwinkel, Kameraruck, Tempostreifen, blaue Flammen, Zischen | S |
| 18 | Extra-Turbo (erledigt) | Zündung bei 18 bis 22 km/h. Test `--test-sweetspot` | S |
| – | Rennstart (erledigt) | Alle am selben Punkt, Geisterstart | S |
| – | Lenkung (erledigt) | Drei Stufen, Test `--test-lenkung` | S |
| 19 | Freie Kamera (erledigt) | Rechte Maustaste: umschauen. Im Fahrerplatz Kopf drehen, hinter dem Bus um den Bus kreisen, Mausrad für den Abstand, Q/E zur Seite. Loslassen: Blick zurück nach vorn. Test `--test-kamera` | S |
| 20 | Verkehr und Fußgänger (umgesetzt) | Zwei Regler, MultiMesh, Zebrastreifen, Sturz und Markierung. Die Bildrate auf dem Schul-PC ist noch offen. | M |
| 21 | Mehr Rennfelder (erledigt) | 9 Felder mit eigenem Ziel. Test `--test-rennfelder`: Weg zu jedem Ziel, KI fährt ihn ab. LAN-Rennen mit Bots am Postplatz, KI-Rennen am Körnerplatz | M |
| – | Einladung (erledigt) | I lädt alle ein, J nimmt an. Test mit 3 Bots: Einladung, beide nehmen an, Rennen mit 3 Teilnehmern startet | S |
| – | Lackierungen (erledigt) | 20 Lackierungen, 6 neue Muster im Lack-Shader. Screenshot aller Lackierungen (`--skin-galerie`) | S |
| 22b | Karte erweitern (erledigt) | Karte bis zur Südhöhe und zum Körnerplatz | L |
| 22 | Buslinien (erledigt) | 63, 85, 62 in beiden Richtungen. Test `--test-linien` | L |
| 22c | Karte nach Osten, Linie 61 (erledigt) | Bis Bühlau, Gönnsdorf, Pappritz, Fernsehturm. Linie 61 | M |
| – | Repository (erledigt) | Alles als Ordner mit Git, README und CLAUDE.md. Auf einem frischen Stand geprüft: Import, Tests, Stadt-Neubau | S |
| 23 | Gelände mit Höhen (erledigt) | Boden, Straßen, Gebäude, Bäume und Verkehr folgen dem Gelände. Brücken als eigene Decks. Bus bergauf langsamer, bergab schneller. Test `--test-steigung` | L |

Umfang: S = eine Unterrichtsstunde, M = ein bis zwei Stunden, L = mehrere Abende.

**Reihenfolge** – Als Nächstes die Bildrate mit den drei Verkehrsvorgaben und das LAN im Klassenraum testen. Rennfelder, Einladung und Geisterstart sind für viele Spieler gebaut und bisher nur mit Bots auf einem Rechner getestet. Mit Gelände und „Maximal“ ist die Bildrate auf echten PCs wichtiger als vorher.

## Plan Spielmechanik (Stand 21.12.2026, Version 30)

Mit Kjell abgestimmt. Grafik ist hier ausdrücklich nicht gemeint, nur die Spielmechanik. Werte in den Etappen sind Vorschläge.

| # | Etappe | Was sich ändert | Umfang |
|---|---|---|---|
| 25 | Spielstand geschützt (umgesetzt) | Konto und Bestenlisten nicht mehr als lesbares JSON, sondern als Binärdatei mit Prüfsumme in `H:\BusSim`. Wer die Datei von Hand ändert, macht sie ungültig. Ehrlich: Wer den Schlüssel aus der EXE holt, kann trotzdem schummeln, einfaches Bearbeiten geht aber nicht mehr. Altes `konto.json` wird einmal übernommen. Umgesetzt: `spielstand.dat` = "BSDR", Formatnummer, Größe, HMAC-SHA256, Daten (Godot-Binär, gzip). Veränderte Datei: neues Konto, Hinweis im Spiel, alte Datei als `konto_ungueltig.dat`. Altes `konto.json` wird übernommen und danach gelöscht. Test `--test-konto`. | S |
| 26 | Rennen: KI nur auf Wunsch (umgesetzt) | Im Ring startet die KI nicht mehr nach 6 s von selbst. Man wartet auf Mitspieler; mit einer Taste bestätigt man „Gegen KI fahren“. Umgesetzt: Taste K. Test-Bots behalten den Start nach 6 s. | S |
| 27 | Driften (umgesetzt) | Leertaste bei über 25 km/h mit Lenkeinschlag: Heck bricht aus, die Fahrtrichtung läuft der Ausrichtung hinterher, Tempoverlust nur 1,8 m/s². Loslassen: fängt sich. Geradeaus oder langsam bleibt die Leertaste Handbremse (9 m/s²). Nässe: 70 % Haftung, größere Kurven, kleinerer Driftwinkel. Gemessen (`--test-drift`, 60 km/h, 1,5 s): trocken 52° Driftwinkel, 82° gedreht, danach 50 km/h; nass 37°/58°; Kurve ohne Leertaste trocken 26°, nass 18°. Werte in `bus.gd` (`DRIFT_*`, `WET_GRIP`), Vorschlag. Mitspieler sehen den Drift über Lage und Richtung. | M |
| 28 | Rennscore und eigene Rennen (umgesetzt) | Bestenliste je Rennfeld (beste 10, je Fahrer nur der beste Eintrag) in `H:\BusSim\bestenliste.dat`, geschützt wie der Spielstand. Im LAN schickt jeder neue Einträge an alle (Nachricht RECORD), jeder PC hat eine Kopie. Taste B zeigt die Listen, im Ring steht die Bestzeit, nach dem Rennen der Platz. Eigene Rennen: große Karte, N, Start und Ziel anklicken. Grüner Ring, Art 3, ohne Geld (sonst ließe sich Geld mit kurzen Strecken erschummeln), nur Bestzeit. Mindestens 400 m, die letzten 5 Strecken bleiben in `strecken.dat`. Einladung mit I schickt die Strecke mit, die anderen bekommen den Ring dazu. KI auf eigener Strecke mit K. Test `--test-bestenliste`. Noch nicht mit echten PCs im LAN geprüft. | M |
| 29 | Fahrgäste und Komfort (umgesetzt, ohne Türen) | An jedem Halt steigen Fahrgäste aus (15 bis 45 %) und ein (0 bis 8, so viele Plätze frei sind: Bus 60, Auto 4). Je Einsteiger 2 € Fahrgeld. Komfort 0 bis 100 %: Verzögerung über 4 m/s² (Handbremse), Querbeschleunigung über 3 m/s², Drift (25 %/s) und Unfälle (20 %) senken ihn, ruhige Fahrt bringt 1,5 %/s zurück. Der Bonus am Halt ist 50 € mal Komfort (nur ohne Unfall). Oben im HUD stehen Fahrgäste und Komfort. Gemessen (`--test-komfort`): Betriebsbremse aus 50 km/h 100 %, Handbremse 57 %, 3 s volle Kurve bei 50 km/h 53 %. Nicht gemacht: Türen und sichtbare Fahrgäste. Werte sind Vorschläge (`COMFORT_*`, `SEATS` in `main.gd`, `FARE` in `economy.gd`). | M |
| 30 | Linien-Bestenliste (umgesetzt) | Am Ende jeder Linienrichtung: Zeit, Sicherheit (mittlerer Komfort minus 10 je Unfall) und Punkte = Tempo-Anteil (Sollzeit 1 min je km, höchstens 1.000) + 5 je Prozent Sicherheit. Liste je Linie und Richtung in `bestenliste.dat`, im LAN geteilt, Taste B. Die KI fährt die 63 in 28:36 mit 785 Punkten. | S |
| 31 | Fahrzeuge und Tuning (umgesetzt) | Vier Fahrzeuge in der Garage: Stadtbus, Auto (Limousine), Kleinwagen (3,7 m), Gelenkbus (etwa 19 m, Nachläufer knickt am Gelenk, höchstens 50°). Grund-Fahrwerte für alle gleich (so gewünscht), Unterschiede kommen aus dem Tuning. Teile: Motor (3 Stufen: +12 % Beschleunigung und +6 km/h je Stufe), Bremsen (2: +12 %), Nitro-Tank (2: hält 25 % bzw. 67 % länger), Spoiler (3: +5 % Kurvenhaftung, sichtbar), Fahrwerk (2: tiefer, weniger Wanken), Felgen (5 Farben). Preise 400 bis 7.000 €. Gemessen (`--test-tuning`): Serie 0–100 km/h 31,6 s, Motor 3 21,8 s; Bremsweg 100 → 0 km/h 88 m, mit Bremse 2 71 m. Organisierte Rennen: Serienwerte für alle (Vorschlag), illegale und eigene Rennen: Tuning wirkt. Bauplan-Code (z. B. „M3 B2 N0 S3 F1 R4“); die Garage zeigt im LAN, ob jemand genau dasselbe fährt. Mitspieler sehen Fahrzeug und Optik. Nicht gemacht: Kollision des Gelenkbus-Nachläufers (nur der Vorderwagen stößt an), eigenes Fahrverhalten je Fahrzeug, Auspuff. Werte in `tuning.gd`. | L |
| 32 | Aufträge BSZ ET und Linie 66 (umgesetzt) | Taste O: Auftrag vom Beruflichen Schulzentrum für Elektrotechnik (Halt Strehlener Platz). Abwechselnd 10 bis 28 Schüler an einem Halt abholen und zum BSZ ET bringen oder am BSZ ET abholen und nach Hause bringen. Ziele sind 14 Halte der Linie 66 (Mockritz bis Marie-Wittich-Straße). Zeitvorgabe aus dem Straßenweg (25 km/h mit Halten plus 90 s). Bezahlung 200 € + 8 € je Schüler, pünktlich + bis 150 € nach Komfort, zu spät die Hälfte. Lila Ziel auf der Karte, O noch einmal bricht ab. Test `--test-auftrag`. Linie 66 ist jetzt mit L wählbar: Mockritz – Südhöhe – TU – Hauptbahnhof – Strehlener Platz (BSZ ET) – Marie-Wittich-Straße (22/20 Halte, 10,4/11,3 km), aus den vorhandenen Linien-Rohdaten. Weiter nach Prohlis und Nickern liegt außerhalb der Karte (dafür müsste die Karte nach Südosten wachsen). Die KI fährt beide Richtungen komplett ab (`--test-linien`). Werte in `jobs.gd`, Vorschlag. | M |
| 33 | Gemeinsam im LAN (umgesetzt) | Takt: Fahren zwei auf derselben Linie und Richtung mit 300 m bis 2,5 km Abstand, gibt es an jedem Halt +30 € Takt-Bonus. Abschleppen: Taste Z neben einem Mitspieler mit kaputtem Motor (ab 85 %, höchstens 18 m entfernt): Sein Motor läuft wieder (30 % Schaden), der Helfer bekommt 100 € (je Mitspieler einmal pro Minute). Neue Nachricht TOW. Getestet mit Bots: zwei Bots auf Linie 85 im Abstand von etwa 45 s bekommen an den Halten 3 bis 6 den Takt-Bonus (300 bis 400 m); Bot „Helfer“ schleppt Bot „Kaputt“ ab (95 % → 30 %, +100 €). Bot-Schalter `--motor-kaputt`, `--abschleppen-nach=S`; Bots mit `--linie` fahren die Linie jetzt mit Halten ab. Werte in `main.gd` (`TAKT_*`, `TOW_*`) und `economy.gd`, Vorschlag. | L |

**Reihenfolge (Vorschlag):** 25 zuerst, weil alles Weitere dort gespeichert wird. Dann 26 (klein, behebt das Warten im Ring), 27, 28, 29, 30, 31, 32, 33. Etappe 20 ist inzwischen umgesetzt (Version 28).

**Offene Fragen zum Plan**

1. Tuning im Rennen: Vorschlag organisiert = alle gleich (Serienwerte), illegal = Tuning erlaubt.
2. Bestenlisten: nur auf dem eigenen PC oder im LAN zusammengeführt (Vorschlag: im LAN zusammengeführt, jeder PC speichert eine Kopie)?
3. Manipulierte Spielstand-Datei: Vorschlag neues Konto, die alte Datei bleibt als `konto_ungueltig.dat` liegen.
4. Linie 66: Der Linienweg steht nicht im Kartenausschnitt. Er muss aus dem Sachsen-Auszug (Geofabrik) gelesen werden; eventuell muss die Karte dafür wachsen.
5. Noch nicht entschieden aus dem ersten Plan: Fahrplan auf Linien, allgemeine Aufträge, Reparatur mit Zeit.

## Plan Baukasten: Fahrzeug zusammenbauen mit Kompromissen (Stand 21.12.2026, Version 33)

Idee von Kjell: wie der Waffenbaukasten in Shootern. Jedes Teil verbessert etwas und verschlechtert etwas anderes. Alle Tabellen und die Menü-Skizzen liegen in [`docs/Baukasten/`](Baukasten/README.md). Zahlen sind Vorschläge.

**Stand heute:** Alle Etappen 34 bis 42 sind umgesetzt (Version 38), siehe „Umsetzung“ unten.

### Mit Kjell entschieden

- **Standardteile:** Jedes Modell bringt sie mit. Jedes Teil passt in jedes Fahrzeug, der Nachteil kommt über Gewicht, Verbrauch und Tank. Karosserien nur innerhalb der Gruppe (Bus zu Bus, PKW zu PKW).
- **Gewicht vorn und hinten:** kopflastig schiebt geradeaus, hecklastig bricht aus.
- **Rennen:** Auch wilde Umbauten fahren mit, sortiert nach Klasse D bis S. Ersetzt „organisierte Rennen mit Serienwerten“.
- **Teile:** Zwischen eigenen Modellen ohne Kosten und Wartezeit tauschen und als neues Modell speichern. Einzelteile kann man aus jedem anderen Modell kaufen; einzeln zusammengekauft ist teurer als das ganze Modell.
- **Freiheit:** keine Sperren, keine Freischaltstufen für Teile, Teile mehrfach einbaubar, kostenlose Probefahrt, beliebig viele Baupläne, Verkauf zum vollen Preis, Weitergabe per Code. Modus „Freie Werkstatt“ mit eigenen Bestenlisten.
- **Skins:** Grundskins kauft man je Modell. Gold: alle Grundskins des Modells. Diamant: Gold und 5 perfekte Linien (Bus) oder Rennen (PKW). Meister (Idee).
- **Traumauto:** Karosserie aus Teilen und eigener Name, keine Marken oder echten Modellnamen.
- **Alles in 3D:** Werkstatt und Fahrzeugwahl zeigen das echte 3D-Modell aus dem Spiel, drehbar und zoombar. Angebaute Teile sieht man dort und beim Fahren. Die Modelle entstehen aus Code und sind einfacher als in großen Spielen. Innere Teile (z. B. Getriebe) sieht man nicht.
- **Zwei Menüs:** erst Klasse und Modell, dann die Werkstatt mit Teile-Feldern rund ums Fahrzeug.
- **Allgemeines Menü:** soll besser werden.

### Hauptmenü (gebaut nach diesem Vorschlag)

- Im Hintergrund das eigene Fahrzeug als 3D-Modell.
- Große Felder: Fahren, Mit anderen (LAN), Fahrzeuge, Werkstatt, Bestenlisten, Einstellungen.
- Name und Guthaben oben, gleicher Aufbau und gleiche Bedienung in allen Menüs (Esc immer zurück).

### Etappen

| # | Etappe | Ergebnis, das man prüfen kann | Umfang |
|---|---|---|---|
| 34 | Gewicht im Fahrmodell (umgesetzt, Version 37) | Masse vorn und hinten; Beschleunigung, Bremsen, Handling, Hang, Zusammenstöße hängen davon ab. Serienfahrzeuge fahren wie bisher. Test `--test-baukasten` | M |
| 35 | Teile-Liste und Kompromisse (umgesetzt) | Teile als Liste im Code, die vorhandenen bekommen Nachteile, Werte mit grün/roter Vorschau | M |
| 36 | Kraftstoff und Tanken (umgesetzt) | Tank, Verbrauch, Tankstellen und Ladesäulen aus OSM, Anzeige im Tacho | M |
| 37 | Neue Teile-Plätze (umgesetzt) | Motor-Varianten, Getriebe, Tank, Reifen, Karosserie; nach und nach bis zum Teilekatalog | L |
| 38 | 3D-Werkstatt (umgesetzt) | Menü 1 (Klasse, Modell) und Menü 2 (Teile-Felder am drehbaren 3D-Modell), Baupläne, Probefahrt | L |
| 39 | Klassen für Rennen und Bestenlisten (umgesetzt) | Klasse D bis S aus den Werten, Klassengrenzen an Rennfeldern, Bestenliste je Klasse | M |
| 40 | Neues Hauptmenü (umgesetzt) | Aufbau wie oben, passend zur Werkstatt | M |
| 41 | Skin-Stufen (umgesetzt, ohne „Meister“) | Grundskins je Modell, Gold, Diamant | M |
| 42 | Karosserie-Teile und neue Modelle in 3D (umgesetzt) | Erster Satz: 3 Formen, 3 Fronten, 3 Hecks; neue Modelle einzeln dazu | L |

**Offene Fragen**

1. Der Bus behält seinen Motor, wenn man ihn auch in die Limousine einbaut. So gebaut, passt das?
2. Kraftstoff gibt es für alle Fahrzeuge, Elektro-Motoren laden an Ladesäulen. Passen Preise und Reichweiten?
3. Dürfen PKW weiter Buslinien fahren? Im Balance-Tab steht „nur Busse“, im Spiel geht es noch. Für Diamant zählen Linien nur mit dem Bus.
4. Soll Gewicht auch Zusammenstöße im LAN beeinflussen? Eingebaut als Vorschlag: Der Leichtere nimmt bis zu 1,6-fachen Schaden, der Schwerere mindestens 0,4-fachen. Weggeschoben wird noch niemand.
5. Reichen 6 Werte auf den ersten Blick (alle 13 unter „Details“)?
6. Was soll am neuen Hauptmenü anders sein?
7. Sollen Fahrgäste mitwiegen? 60 Leute sind rund 4,5 t, ein voller Stadtbus wäre dann deutlich träger als ein leerer. Zurzeit wiegen sie nichts.
8. Große Busse bringen auf der Linie noch kaum mehr Geld: Am Halt warten höchstens 8 Leute, jeder zahlt 2 €. Der Plan (20 € je Halt und 8 € je Fahrgast, mehr Wartende auf vollen Linien) gehört zur Idee „Tagezirkus“ und ist noch nicht gebaut.

### Umsetzung der Etappen 35 bis 42 (Version 38)

- **Fahrzeuge (`models.gd`):** 35 Modelle aus `docs/Baukasten/Fahrzeuge.csv`, jedes mit eigenen Fahrwerten, Gewicht, Motor, Tank und Preis. Der Stadtbus ist der Bezug und fährt genau wie bisher, alle anderen im Verhältnis dazu. Die Limousine braucht jetzt 8,9 s auf 50 km/h, vorher wie der Bus 14,0 s. Neue Spieler besitzen den Stadtbus und kaufen den Rest. Wer schon einen Spielstand hat, behält seine vier Fahrzeuge, Teile und Lackierungen.
- **Teile (`tuning.gd`):** 113 Teile auf 31 Plätzen, jedes mit Vor- und Nachteil. Einzige Ausnahmen sind Allwetterreifen und Leichtmetallfelgen, die kosten nur Geld. Jedes Teil passt in jedes Modell, nur Sitzreihen und Türen gibt es nur im Bus und Karosserie-Teile nur beim PKW. Doppelt einbauen geht über drei Extra-Plätze (Zusatztank, zweite Nitro-Flasche).
- **Besitz (`garage.gd`):** Serienteile eigener Modelle sind in allen anderen kostenlos. Einzelne Teile kauft man und gibt sie zum vollen Preis zurück. Ein ganzes Fahrzeug aus Einzelteilen gibt es nicht, weil man immer von einem Modell ausgeht.
- **Kraftstoff (`fuel.gd`):** 19 Tankstellen und 103 Ladesäulen an ihren echten Orten (OpenStreetMap, ohne Marken), Taste F. 1 km im Spiel verbraucht so viel wie 10 echte. 1,70 € je Liter, 0,55 € je kWh. Leer: 15 km/h. Kein Verbrauch in Rennen und bei der Probefahrt, vor einer Linie tankt der Betriebshof voll. Ohne Geld gibt es 10 % geschenkt. Kürzeste Reichweite 30 km, im Spiel also 3 km.
- **Werkstatt (`werkstatt.gd`, `showroom.gd`):** Menü 1 mit Klasse und Modell, Menü 2 mit bis zu acht Feldern rund ums drehbare 3D-Modell. Vorschau am Fahrzeug und an den Werten, Hinweise statt Verbote, Probefahrt, Baupläne mit Namen und Code, eigener Fahrzeugname, Freie Werkstatt mit Spielgeld und eigenen Bestenlisten.
- **Geplant (Version 39):** „Vormerken“ sammelt Teile je Modell, das Fahrzeug und die Werte zeigen sie gleich mit. Das Menü „Geplant“ listet sie mit Einzelpreis und Gesamtpreis. Teile, die man schon hat, kosten dort nichts. Von dort Probefahrt mit allen, alles auf einmal kaufen (ganz oder gar nicht) oder als Bauplan speichern. Die Liste steht im Spielstand (`planned`). Fehlende Teile eines Bauplans oder Codes kommen automatisch auf die Liste. In der Freien Werkstatt gibt es sie nicht.
- **Klassen (`stats.gd`, `race.gd`):** Der Leistungsindex bestimmt D bis S. Organisierte Rennen nur in derselben Klasse, auch die KI fährt ein Modell dieser Klasse. Illegale und eigene Rennen sind offen. Bestenlisten je Klasse, alte Zeiten stehen unter C.
- **Skins:** Grundskins je Modell. Gold: alle 20 des Modells. Diamant: Gold und 5 perfekte Linien (jeder Halt, kein Unfall, Komfort mindestens 90 %) oder 5 perfekte Rennen (Sieg ohne Unfall).
- **Karosserie:** 3 Formen, 3 Fronten, 3 Hecks für alle PKW, dazu Front und Heck ab Werk.
- **Fahrerplätze:** Die Kabinen aus v33 passen in 32 Modelle, mit Tank im Bordcomputer. Quad, Panzer und Formelwagen haben einen einfachen Platz und behalten den Tacho am Bildrand.
- **Netz:** Die Modellnummer steht in den Bits 16 bis 21 des Zustands. Alle brauchen Version 38.

Tests: `--test-baukasten` (Regeln und Messwerte), `--test-werkstatt` (Bedienung mit Mausklicks bei 1280 × 720), `tools/cockpit_check.gd` (Fahrerplätze aller Modelle).

### Etappe 34: Gewicht im Fahrmodell (umgesetzt)

Alles in `godot/weight.gd`, Bezug ist immer das Serienfahrzeug.

| Fahrzeug | Leergewicht | davon vorn |
|---|---|---|
| Stadtbus | 11.000 kg | 35 % (Motor hinten) |
| Limousine | 1.200 kg | 54 % |
| Kleinwagen | 900 kg | 61 % |
| Gelenkbus | 17.000 kg | 41 % |

- **Schwerer:** träger, längerer Bremsweg, weitere Kurven, am Hang langsamer. **Leichter:** umgekehrt.
- **Kopflastiger als Serie:** schiebt in Kurven geradeaus.
- **Hecklastiger als Serie (ab 3 Prozentpunkten):** Das Heck bricht in schnellen Kurven aus und kostet Tempo. Lenkung loslassen fängt es.
- **Heutige Teile:** Motor 3 bringt 80 kg, der Nitro-Tank bis 25 kg, der Rennflügel 16 kg, beim Bus jeweils das Achtfache. Das tiefste Fahrwerk spart 8 kg. Getunte Fahrzeuge sind dadurch etwas langsamer als vorher.
- **Garage:** zeigt Gewicht, Anteil vorn und einen Hinweis, die Teile zeigen ihre kg.

Gemessen mit `--test-baukasten` (Limousine, 50 km/h, Lenkung Normal):

| Aufbau | Gewicht, vorn | 0–50 km/h | Bremsweg | Kurvenradius |
|---|---|---|---|---|
| Serie | 1.200 kg, 54 % | 14,0 s | 27,4 m | 38,5 m |
| 20 % leichter | 960 kg, 54 % | 11,2 s | 21,9 m | 34,5 m |
| 40 % schwerer | 1.680 kg, 54 % | 19,6 s | 38,4 m | 45,6 m |
| Gewicht eines Busmotors vorn | 1.950 kg, 72 % | 22,7 s | 44,6 m | 66,8 m |
| 350 kg im Heck | 1.550 kg, 42 % | 18,1 s | 35,4 m | 43,5 m, Heck 28° quer |

Diese Werte stammen aus Version 37, damals fuhr die Limousine noch wie der Bus. Heute mit echtem Busdiesel: 1.960 kg, 72 % vorn, 7,8 s auf 50 km/h, Bremsweg 31,5 m, Kurvenradius 50 m statt 28,7 m.

## Idee „Tagezirkus“ (Kjell, 22.12.2026)

Noch nicht gebaut und noch nicht in Etappen eingeplant.

**Idee von Kjell**

- **Host gibt vor:** Wetter und Tageszyklus gelten für alle im LAN.
- **Nachts:** ein Auto- und Bus-Rennen an einem zufälligen Ort auf der Karte. Jeder kann nach Bestätigung mitfahren.
- **Am Tag:** Man sollte mindestens eine Buslinie schaffen.
- **Linienwahl:** Man sieht, wie viele Personen wo warten, und entscheidet danach, ob man einen kleinen oder großen Bus nimmt.

**Heute im Spiel:** Jeder stellt Tageszeit und Wetter für sich ein, die Zeit läuft nicht weiter. Fahrgäste entstehen zufällig erst am Halt (0 bis 8).

**Vorschläge dazu (nicht bestätigt)**

- Ein Tag dauert 20 Minuten: 15 Minuten Tag, 5 Minuten Nacht. Allein im Spiel gibt man selbst vor.
- Das Nachtrennen wird wie die Einladung angekündigt (J = mitmachen), Start und Ziel schickt der Host an alle.
- Die Wartenden werden vor der Linienwahl je Halt ausgewürfelt (im LAN vom Host) und auf der Linienkarte angezeigt. Passt zur Geld-nach-Fahrgästen-Regel im Plan Baukasten.

**Offene Fragen**

1. „Eine Linie schaffen“: Pflicht (sonst kein Nachtrennen oder Abzug) oder nur ein Tagesziel mit Bonus? Vorschlag: Tagesziel mit Bonus.
2. Zählt eine Fahrtrichtung oder Hin- und Rückweg?
3. Wie lang soll ein Tag sein?
4. Ist das Nachtrennen illegal (Einsatz) oder ein Preisrennen?

## Straßen: Belag und Breite (Kjell, 27.12.2026, umgesetzt in Version 40)

Frage von Kjell war, ob Google Earth als Quelle taugt. Antwort: nein, die Regeln von Google verbieten das Herausziehen und die Nutzung offline, und es sind nur Bilder. Dafür nutzt der Stadtbau jetzt zwei Angaben aus OpenStreetMap, die bisher liegen blieben.

- **Belag (`surface`):** Kopfsteinpflaster und glattes Betonpflaster haben ein eigenes Aussehen, alles andere bleibt Asphalt. Auf Kopfsteinpflaster gibt es keine aufgemalten Linien. An Kreuzungen gewinnt die größere Straße.
- **Breite (`width`):** gemessene Breite, wo sie eingetragen ist. Sie gilt bis 400 m weiter für Abschnitte derselben Straße mit gleicher Spurzahl. Alle übrigen Straßen bleiben nach Typ und Spurzahl geschätzt, das sind immer noch die meisten. Untergrenze 5 m (Einbahnstraße 3,5 m), damit Bus und Gegenverkehr durchpassen.
- **Wirkung von Kopfsteinpflaster (Vorschläge):** Es rumpelt (Bild, Ton, Aufbau). Über 30 km/h sinkt der Komfort, bei 50 km/h um 2,4 % je Sekunde, bei hartem Fahrwerk mehr. Bei Nässe 20 % weniger Haftung als auf nassem Asphalt, trocken wie Asphalt.
- **Buslinien:** kaum betroffen, höchstens 230 m auf der 61.
- **KI:** Die KI-Gegner merken vom Belag nichts.

Test `--test-belag`. Noch offen: Gehwege nach OSM, Abbiegepfeile, Schotterwege, Luftbilder vom Land Sachsen für einzelne Kreuzungen (Lizenz vorher klären).

## Map, Aussteigen und Fahrzeugumbau

Umgesetzt in Version 40 auf der bestehenden Dresden-Karte.

- **Stadt und Orientierung.** Altstadtpflaster, Parkflächen und parkende Wagen sind überarbeitet. Acht fiktive Werkstatthallen stehen an echten Dresdner Straßen. Die erste liegt an der Wilsdruffer Straße beim Altmarkt. Auf der Karte mit M ein türkises W auswählen oder mit V die nächste Werkstatt suchen. Die Liste zeigt die Luftlinie, die Route folgt dem Straßennetz.
- **Zu Fuß.** Im Stand mit G aussteigen, mit WASD gehen, mit Shift rennen. Die Minikarte zeigt dein Fahrzeug gelb und parkende Wagen weiß. Direkt am Fahrzeug mit G einsteigen. Autos klauen geht in freier Fahrt bei ausgeschalteter „Freier Werkstatt“. Im LAN sehen andere Spieler die Person und den geleerten Parkplatz.
- **Überführung.** Nach dem Klauen führt die Route automatisch zur nächsten Werkstatt. Vor der Halle anhalten und T drücken. Erst dann speichert die Garage den Wagen. Mit R kannst du vorher abbrechen und zu deinem bisherigen Fahrzeug zurückkehren.
- **Garage.** Autos können eingelagert bleiben. Ein Modell, das dir noch fehlt, kannst du in Serienausstattung übernehmen und umbauen. Beim Zerlegen verschwindet das Auto nach Bestätigung. Die Vorschau zeigt vorher die tatsächlich verbauten, kostenpflichtigen Teile.
- **Teilelager.** Jedes ausgebaute Teil lässt sich dauerhaft kostenlos in passende Fahrzeuge einbauen. Doppelte Teile bringen kein Geld. So kannst du einen Umbau mit Teilen aus mehreren Fahrzeugen finanzieren.

Mit Godot 4.6.2 unter macOS geprüft, einschließlich grafischer Ansicht, Überführung, Teileeinbau, Speichern und Laden. Zwei lokale LAN-Clients haben den Fahrzeugwechsel geprüft. Ein Test direkt unter Windows und eine Fahrt auf mehreren Rechnern stehen aus.

## Nitro zum Einsammeln (Kjell, 22.12.2026, umgesetzt in Version 36)

Nitro füllt sich nicht mehr von selbst auf. Blaue Flaschen liegen auf der Straße und werden eingesammelt. **Jeder startet mit einem Drittel** Tank, beim Spielstart und bei jedem Rennstart. Der Tank wird nicht gespeichert.

- Je 300-m-Feld eine Flasche (873 Felder). Eine Flasche füllt ein Viertel. Nach dem Einsammeln liegt sie 60 s später an anderer Stelle im Feld. Bei vollem Tank bleibt sie liegen.
- Sichtbar als Modell bis 700 m, auf der kleinen und großen Karte als Punkt.
- Rennen: Flaschen alle 400 m entlang der Strecke (erste nach 300 m) statt der freien, jede nur einmal. Die KI sammelt mit und bekommt 2,5 s Schub.
- LAN: Der Spieler mit der kleinsten Nummer entscheidet, wer eine Flasche bekommt.
- Extra-Turbo wie bisher (verbraucht keinen Tank).

Abstände und KI-Schub sind Vorschläge (`pickups.gd`, `AI_BOOST_S` in `race.gd`). Test `--test-nitro-flaschen`.

**Auf der Liste (Kjell, 23.12.2026, noch nicht gebaut):** Im Rennen liegen je drei Flaschen nebeneinander, links, Mitte und rechts. Eine eingesammelte kommt nach 2 s wieder. Damit kann der Führende nicht mehr alle wegholen, was heute noch geht.

## Etappen im Detail

**21 Rennfelder (umgesetzt).** Gemessen mit `--test-rennfelder` (Weg laut Straßennetz, Zeit der KI mit 61 km/h Höchsttempo, ohne Verkehr):

| # | Art | Start → Ziel | Weg | KI |
|---|---|---|---|---|
| 1 | organisiert | Hauptbahnhof → Albertplatz | 3,6 km | 4:16 |
| 2 | illegal | Hauptbahnhof → Albertplatz | 4,0 km | 4:48 |
| 3 | illegal | Albertplatz → Hauptbahnhof | 4,3 km | 5:04 |
| 4 | illegal | Postplatz → Straßburger Platz | 1,8 km | 2:11 |
| 5 | illegal | Großer Garten → Postplatz | 2,3 km | 2:36 |
| 6 | illegal | Löbtau (Ebertplatz) → Altmarkt | 3,8 km | 4:14 |
| 7 | illegal | Körnerplatz → Bühlau | 3,3 km | 3:43 |
| 8 | illegal | Südhöhe → Hauptbahnhof | 2,4 km | 2:37 |
| 9 | organisiert | Schillerplatz → Pirnaischer Platz | 4,9 km | 5:29 |

Körnerplatz → Fernsehturm wäre wegen der Straßenführung 7,5 km lang geworden, deshalb endet dieses Rennen in Bühlau. Am Ring steht zum Beispiel „Illegales Rennen: Postplatz → Straßburger Platz“ und der Einsatz. Die große Karte zeigt alle Felder mit ihrem Ziel. Nach der Zieleinfahrt bleiben die Busse durchlässig, bis sie getrennt sind.

**Einladung (umgesetzt).** Taste I im LAN: Einladung an alle Mitspieler. Steht man nicht in einem Rennfeld, wird man ins nächste gesetzt. Die anderen hören einen Gong und sehen oben die Einladung mit Feld und Restzeit. Taste J setzt den eigenen Bus in die Mitte des Rings. Busse im Ring sind durchlässig. Dann gilt das Übliche: 2 Sekunden stehen, Countdown, gemeinsamer Start. Bei illegalen Feldern braucht man 200 € Einsatz.

**Lackierungen (umgesetzt).** Neue Muster im Lack-Shader: Limousine (Chromlinie unter den Fenstern, dunkler Schweller mit Chromkante), Gelände, Flammen, Tarnmuster, Neon (leuchtende Linien) und Elektro (blaues Lichtband). Am Bus ist ein großer Teil der Seite Fensterband, Muster wirken deshalb vor allem unten, am Heck und auf dem Dach.

**Repository (umgesetzt).** `BusSim_Dresden_Komplett.zip` (118 MB) enthält den Ordner `BusSim-Dresden` mit Git-Verlauf (ein Start-Commit), `README.md`, `CLAUDE.md`, Godot-Projekt mit allen 273 Kartenkacheln, Python-Werkzeugen mit relativen Pfaden, OSM-Ausschnitt (11 MB) und Linien-Rohdaten. Die Kacheln sind im Ordner, aber nicht im Git (zu groß für GitHub, per `.gitignore` ausgeschlossen). Der große Sachsen-Auszug ist nicht dabei (Geofabrik, siehe README).

**19 Freie Kamera (umgesetzt, Version 24).** Rechte Maustaste zum Umschauen, Mausrad für den Abstand hinter dem Bus. Zusätzlich Q und E für einen kurzen Blick nach links und rechts. Lässt man los, dreht die Kamera sanft zurück. Während des Umschauens ist der Mauszeiger gefangen und unsichtbar; er kommt beim Loslassen, im Menü oder wenn das Fenster den Fokus verliert, wieder. Im Fahrerplatz-Modus ändert das Mausrad nichts. Gemessen mit `--test-kamera` (echte Maus- und Tastenereignisse, stehender Bus): 400 Bildpunkte nach rechts drehen die Kamera um 92° auf die linke Seite des Busses, 2 s nach dem Loslassen steht sie wieder dahinter (0,0°). 3 Rasten zurück: 1,37-facher Abstand (18,8 statt 13,7 m), im Konto gespeichert. Q: 85°. Fahrerplatz: 200 Bildpunkte nach links und 100 nach oben ergeben 46° und 23°, der Kopf bleibt am Platz, die Grenze von 120° hält, nach 2,5 s wieder 0°. Im Pausenmenü startet die rechte Maustaste kein Umschauen.

**20 Verkehr und Fußgänger (umgesetzt, Version 28)**

- Die Regler passen die Anzahl während der Fahrt an. Beim Verringern bleiben die übrigen Fahrzeuge und Personen auf ihren Wegen. Straßenbahnen laufen unabhängig davon. F3 zeigt die simulierten Anzahlen und die Bildrate.
- Ein räumlicher Index liefert Straßen in der Umgebung des Spielers. Entfernte Teilnehmer werden bevorzugt in Fahrtrichtung neu eingesetzt. Vier MultiMeshes für Autos und fünf für Personen und Markierungen ersetzen die vielen Einzelmodelle.
- Der Stadtbau schreibt die OSM-Knoten der markierten Übergänge nach `godot/data/zebras.json`. Aktuell sind es 196. Fußgänger können dort die Seite wechseln. Autos prüfen den Abstand auf ihrer Spur und bremsen vor belegten Übergängen.
- Bei Kontakt mit einem fahrenden Spielerfahrzeug kippt die Person um und bleibt markiert. Geld und Haltestellenbonus bleiben erhalten. Bei einem Höhenunterschied ab 2,5 m zählen Berührungen mit dem lokalen Verkehr nicht als Unfall.
- Der Spielstand lädt auch die bisher beim Einlesen übersprungenen Werte für Fahrzeug, Kamerazoom und abgeschlossene Linien.
- `--test-verkehr` prüft die Einstellungen, das Konto, Bewegungen und Kollisionen mit dem echten Straßengraphen. Ohne Grafik unter Godot 4.8 dauerten die 120 Verkehrsschritte mit 300 Autos und 300 Fußgängern im Mittel rund 3 bis 5 ms pro Schritt. Das misst nur die Simulation und die Vorbereitung der Instanzen. Für die Bildrate mit allen Stadtmodellen gilt die Testliste.

**23 Gelände mit Höhen (umgesetzt, Version 24).**

- **Daten:** 29 Kacheln DGM1 (1 m, GeoTIFF) von Geodaten Sachsen. `tools/osm/terrain_prep.py` rechnet sie auf ein 20-m-Raster in Spielkoordinaten um (`tools/osm/data/hoehe_basis.npz`, 1,8 MB, im Git). Die Kacheln selbst (rund 400 MB) liegen nicht im Git. Außerhalb der Kacheln wird das Gelände glatt fortgesetzt.
- **Bezug:** y = Höhe über NN − 113 m. Der Altmarkt liegt damit bei etwa 0, die Elbe bei etwa −9, Bühlau bei etwa +175.
- **Stadtbau:** Boden, Straßen, Gehwege, Wasser, Markierungen und Gleise werden an den Linien des 20-m-Rasters zerschnitten und aufs Gelände gelegt (`tools/osm/terrain.py`). Gebäude stehen auf dem tiefsten Punkt ihres Grundrisses, die Wände reichen 1,5 m in den Boden.
- **Brücken:** 298 Brückenketten. Das Deck liegt zwischen den Höhen an beiden Enden, nie unter dem Gelände und über Straßen und Gleisen mindestens 4,8 m hoch (Rampe höchstens 8 %). Pfeiler im Wasser und an Land, wo genug Platz ist. Unter Brücken liegen Wiese, Wasser oder die untere Straße. Auch Eisenbahnbrücken haben ein Deck.
- **Spiel:** `godot/terrain.gd` liest das Raster (`data/terrain.bin`) und die Brückendecks (`city.json`). Fahrzeuge fahren auf der höchsten Fläche, die höchstens 1,6 m über ihnen liegt: wer von der Brücke kommt, bleibt oben, wer unten fährt, fährt drunter durch.
- **Fahrphysik:** Hangabtrieb mit 60 % der echten Kraft (Vorschlag). Bus, Auto und KI-Gegner gleich. Unter 0,35 m/s ohne Gas hält der Bus am Hang (Berganfahrhilfe). Bus, Verkehr, Straßenbahnen und Mitspieler neigen sich mit dem Gelände. Die Kamera bleibt über dem Hang.
- **Gemessen (`--test-steigung`, Radeberger Landstraße, 5,8 %):** bergauf mit Vollgas nach 10 s 26 km/h, nach 20 s 51 km/h. Bergab nach 10 s 54 km/h, nach 20 s 95 km/h (eben: 50 km/h nach 14 s). Ohne Gas bergab von 30 auf 23 km/h in 20 s (die Motorbremse ist stärker als der Hang). Im Stand am Hang: bleibt stehen.
- **Tests ohne Gelände:** Die Fahrtests auf dem Testfeld (Fahrmodell, Schaden, Nitro, Lenkung, Extra-Turbo) laufen eben wie vorher. Mit `--flach` lässt sich das ganze Spiel eben starten (die Grafik bleibt mit Höhen).
- **Größe:** 8,1 Mio. Dreiecke (vorher 5,0), Kacheln 707 MB (vorher 570), EXE 389 MB.
- **Nicht gemacht:** Straßen sind nicht quer eingeebnet (an Hängen leichte Querneigung wie im Gelände). Tunnel gibt es weiterhin nicht. Die Brückenhöhen sind geschätzt, nicht gemessen.

## Höhendaten (erledigt)

DGM1 als GeoTIFF von Geodaten Sachsen (Portal „Offene Geodaten“, Liste der Links: `dgm1_33<Rechtswert>_<Hochwert>_2_sn_tiff.zip`). Gebiet: Rechtswert 408 bis 418 km, Hochwert 5650 bis 5660 km (25 Kacheln), dazu 418/5654, 418/5656, 420/5654, 420/5656. Ablage: `tools/osm/data/dgm/` (nicht im Git). Neu rechnen: `python tools/osm/terrain_prep.py`, danach `build_city.py` und `lines_build.py`.

Quellenangabe: „Geodaten Sachsen“ (Datenlizenz Deutschland – Namensnennung – Version 2.0). Sie steht im Hauptmenü und in der Anleitung im Spiel.

## Tests

Alle laufen in Simulationszeit ohne Grafik (`godot --headless --path godot -- <Schalter>`):

- `--test-fahrmodell`, `--test-schaden`, `--test-nitro`, `--test-flammen-netz`, `--test-geld`, `--test-konto`, `--test-weg`, `--test-linien` (alle 8 Linienrichtungen), `--test-lenkung`, `--test-sweetspot`, `--test-rennfelder` (alle 9 Felder), `--test-steigung` (Hang und Brücke), `--test-kamera` (freie Kamera), `--test-verkehr` (Etappe 20). `--flach` startet ohne Höhen.
- Netz mit Bots: `--bot --name=X --field=1..9 --at-field`, dazu `--stats`, `--quit-after`, `--leave-if-host`, `--leave-in-race`, `--park`, `--no-jitter`, `--linie=85`, `--einladen-nach=10` (Bot lädt alle ein), `--einladung-annehmen` (Bot nimmt jede Einladung an).
- Screenshots: `--shot=PFAD --cam=... --cam-bus=... --time=0..3 --wet=1 --cammode=2 --garage --bigmap --look-tram --nitro-fx --turbo-fx --linie=63 --linie=63/2 --linienmenue --map-size=11000 --map-center=x,z --skin-galerie --bus-at=x,z,Grad --start --look=drehung,neigung` (freie Kamera fest verdreht, in Grad, + = links bzw. oben). Jeder Screenshot meldet Draw Calls, Dreiecke und Grafikspeicher.

## Werkzeuge

- Die Stadt baut `tools/osm/build_city.py` aus dem OSM-Ausschnitt `tools/osm/data/dresden_cut3.osm.pbf` (ca. 3 Minuten). Die Kartenfläche steht als Liste von Rechtecken (AREAS) oben im Skript. Den Ausschnitt schneidet `tools/osm/cut.py` aus dem Sachsen-Auszug.
- Linien: `tools/osm/lines_extract.py` (braucht den Sachsen-Auszug) und `tools/osm/lines_build.py`. Nach jedem Neubau der Stadt muss `lines_build.py` noch einmal laufen.
- Shader: Fassaden, Dächer, Boden, Wasser, Himmel, Laub, Ampeln, Buslack (14 Muster), Nitro-Flamme, Nitro-Bildeffekt.

## Risiken

- **Noch kein Test auf echter Hardware und mit vielen echten Spielern:** Rennfelder, Einladung und Geisterstart sind nur mit Bots auf einem Rechner getestet.
- **Größe und Leistung:** 8,1 Mio. Dreiecke (mit Gelände), EXE 389 MB, ZIP 312 MB. Die Bildrate auf den Schul-PCs ist unbekannt und nach Etappe 23 wichtiger als vorher.
- **EXE-Download:** Die Claude-App lässt .exe-Dateien nicht herunterladen. EXE als ZIP verschicken oder direkt in den Downloads-Ordner legen, wenn der PC mit der Claude-Desktop-App verbunden ist.
- **Gemischte Versionen im LAN:** Alle brauchen dieselbe EXE.
- **Zwei Arbeitsorte:** Wird in Claude Code weitergearbeitet, ist das Repository auf GitHub der aktuelle Stand. Änderungen nicht parallel in einer anderen Kopie machen, sonst laufen die Stände auseinander.
- **Firewall und SmartScreen:** siehe Anleitung für die Lehrkraft.
- **Marken:** Die Modellreihe ist nur im Stil der Autoklassen gestaltet, ohne Logos und Namen.
- **Grafik und Perfektionismus:** Ein AAA-Look ist mit diesem Aufbau nicht erreichbar. Weitere Grafik nur mit festem Zeitbudget.

## Etappe 24: Auto als Fahrzeug (umgesetzt, Version 23)
- **Wahl:** Garage (Hauptmenü oder Werkstatt), oben „Stadtbus“ oder „Auto (Limousine)“. Die Wahl wird im Konto gespeichert und gilt sofort.
- **Gleich wie der Bus:** Lenkung (alle drei Stufen), Beschleunigung, Bremse, Nitro, Extra-Turbo, Schadensmodell und Haltestellenlogik. Die Fahrwerte stehen weiter nur in `bus.gd`. Test: `--test-lenkung` und `--test-fahrmodell` mit und ohne `--auto` liefern dieselben Zahlen (z. B. 50 km/h nach 14,0 s, Bremsweg 27,4 m, Kurvenradius Normal bei 30 km/h 14 m).
- **Anders:** Optik (4,8 m lange Limousine ohne Marke oder Logo), kleinere Kollisionsbox (1,95 × 4,9 m) und kleinere Trefferflächen gegen Verkehr, Fußgänger und Mitspieler, Kamera näher, eigene Fahrerkamera, Schadensanzeige als Auto-Symbol. Das Auto passt dadurch in engere Lücken, die Wendigkeit selbst ist aber wie beim Bus (der Radstand in der Fahrphysik bleibt 6,2 m).
- **Lackierungen:** Alle 20 gelten auch fürs Auto (Lackmuster werden dafür hochskaliert).
- **LAN:** Mitspieler sehen dein Auto als Auto (Bit 5 im Zustandspaket, 15 Hz). Getestet mit zwei Bots (Bus und Auto sehen sich gegenseitig richtig).
- **Dateien:** `car_model.gd` (neu), `bus_model.gd` (`make(skin, kind)`), `bus.gd` (`set_vehicle`), `net.gd`, `main.gd`, `shaders/bus_paint.gdshader` (`lp_scale`). Test-Schalter: `--auto` startet mit dem Auto (wird nicht gespeichert).
- **Offen:** Linien-Anzeige hinten am Auto gibt es nicht (nur im Bus). Rennen-KI-Gegner und Skin-Galerie zeigen weiter Busse.
