# Bus-Simulator Dresden: Agenda

Stand 30.12.2026. Alle Daten sind aus 2026. Ausführliche Beschreibungen, Messwerte und Entscheidungen stehen im [Agenda-Archiv](Agenda_Archiv.md), die Haken-Liste in der [Testliste](Testliste.md).

## Karte

Gezeichnet aus den Spieldaten (Stand v41) mit `python tools/osm/karte_bild.py`. Anklicken öffnet das Bild groß. Kartendaten © OpenStreetMap-Mitwirkende, ODbL.

**Ganze Spielwelt:** Straßen nach Belag, Buslinien, Werkstätten W1 bis W8, Tankstellen, Ladesäulen, Rennfelder 1 bis 9.

[![Übersicht der Spielwelt](karte/uebersicht.png)](karte/uebersicht.png)

**Innenstadt:** zusätzlich Straßennamen und Haltestellen.

[![Karte der Innenstadt](karte/innenstadt.png)](karte/innenstadt.png)

## 1. Was wann entwickelt wurde

| Datum | Version | Inhalt | Als EXE |
|---|---|---|---|
| bis 14.12. | 22 | Grundspiel (Etappen 0 bis 18, 21, 22): Fahren, Schaden, Nitro, Geld, Karte, LAN, Rennen, Buslinien | |
| 16.12. | 23 bis 25 | Auto als Fahrzeug, freie Kamera, Gelände mit echten Höhen, Grafikstufe „Maximal“ | |
| 21.12. | 26 bis 27 | Stände zusammengeführt, Spielstand auf `H:\BusSim` | |
| 21.12. | v28 | Verkehr und Fußgänger mit Reglern, Zebrastreifen | ja |
| 21.12. | v29 | Abendlicht, Nacht, Regen | ja |
| 21.12. | v30 | Dresdner Häuser mit Läden, Markisen, Satteldächern | ja |
| 21.12. | v31 | Geschützter Spielstand, Driften, Bestenlisten, Fahrgäste, Komfort, 4 Fahrzeuge, Aufträge BSZ ET, Linie 66 (Etappen 25 bis 33) | ja (Windows, Mac) |
| 21.12. | v32 | Straßenleben: Marktstände, parkende Autos, Wartende | ja |
| 21.12. | v33 | Fahrerplätze mit Instrumenten und Scheibenwischern | ja |
| 22.12. | 36 | Nitro-Flaschen auf der Straße, Start mit 1/3 Tank | in v38 |
| 23.12. | 37 | Gewicht vorn und hinten (Etappe 34) | in v38 |
| 23.12. | v38 | Baukasten (Etappen 35 bis 42): 35 Fahrzeuge, 113 Teile, 3D-Werkstatt, neues Menü, Klassen D bis S, Tanken und Laden, Skins | ja |
| 23.12. | v39 | Teile vormerken, Menü „Geplant“ mit Gesamtpreis | ja |
| 24.12. | v40 | Zu Fuß, Autos klauen, 8 Werkstätten, Garage, Teilelager | ja |
| 30.12. | v41 | Kopfsteinpflaster und echte Straßenbreite, mit v40 zusammengeführt | ja |
| 31.12. | nach v41 | Nr. 11, detailreiche Karte im Spiel: Straßennamen, Belag, beide Arten Tankstellen | noch nicht |

## 2. Was geplant ist

| Nr. | Thema | Inhalt | Wunsch oder Vorschlag | Aufwand |
|---|---|---|---|---|
| 1 | Farbstimmung | Warmer Abend, kühle Nacht, grauer Regen | Vorschlag, noch nicht bestätigt | S |
| 2 | Echte Texturen | Putz, Sandstein, Ziegel, Asphalt (nur freie Texturen) | Vorschlag, noch nicht bestätigt | L |
| 3 | Nitro im Rennen | Drei Flaschen nebeneinander, kommen nach 2 s wieder | Wunsch Kjell | S |
| 4 | Tagezirkus | Host gibt Zeit und Wetter vor, Nachtrennen, Linienwahl mit Wartenden | Wunsch Kjell | L |
| 5 | Geld auf der Linie | 20 € je Halt und 8 € je Fahrgast, mehr Wartende auf vollen Linien | Wunsch aus dem Baukasten-Plan | M |
| 6 | Straßen Teil 2 | Gehwege nach OpenStreetMap, Abbiegepfeile, Schotterwege | Vorschlag | M |
| 7 | Skin-Stufe „Meister“ | Vierte Stufe nach Gold und Diamant | Idee | S |
| 8 | Bus-Details | Türen, Kollision am Gelenkbus-Anhänger | Offen aus Etappe 31 | M |
| 9 | Linie 66 bis Nickern | Karte dafür vergrößern | Offen | M |
| 10 | Fahrplan, Schaltung | Pünktlichkeit auf Linien, Gänge | Nicht entschieden | M |

S = eine Unterrichtsstunde, M = ein bis zwei Stunden, L = mehrere Abende.

Auftrag zum Beispiel: „Entwickle alles von 3 bis 5“. Die Nummern bleiben fest, neue Punkte kommen hinten dran, erledigte wandern mit ihrer Nummer nach Abschnitt 1.

## 3. Was getestet werden muss

Alles wurde bisher automatisch, ohne Grafikkarte und im LAN nur mit Bots auf einem Rechner geprüft (v40 laut Release auch unter macOS mit Grafik). In der [Testliste](Testliste.md) ist **noch kein Haken gesetzt**.

| Rang | Was | Worauf achten | Welche Version | Ergebnis |
|---|---|---|---|---|
| 1 | Start am Schul-PC | EXE startet, Ladezeit, Meldung von Windows | v41 | |
| 1 | Bildrate (F3) | Grafik Hoch, Ultra, Maximal; Tag und Nacht; voller Verkehr | v41 | |
| 1 | LAN im Klassenraum | Alle finden sich, Firewall, flüssig bei vielen Spielern | v41 | |
| 1 | Alter Spielstand | Geld, Fahrzeuge, Teile sind nach dem Update da | v41 | |
| 2 | Aussteigen und Klauen | G, Route zur Werkstatt, Zerlegen, Teil einbauen, speichern | v41 | |
| 2 | Werkstatt und „Geplant“ | Vormerken, Probefahrt, Gesamtpreis, kaufen | v41 | |
| 2 | Fahrzeuge und Klassen | Fühlen sie sich verschieden an, ist eines zu stark | v41 | |
| 2 | Rennen im LAN | Einladung, Klassen, Geisterstart, Nitro-Flaschen | v41 | |
| 2 | Tanken und Laden | Zu oft oder zu selten, Säulen an sinnvollen Stellen | v41 | |
| 3 | Buslinien | 61, 63, 85, 62, 66: Weg, Halte, Geld, Komfort | v41 | |
| 3 | Fahrerplätze und Stadt | Anzeigen, Scheibenwischer, Gebäude, Marktstände | v41 | |
| 2 | Kopfsteinpflaster | Rumpeln, Nässe, Flimmern, Straßenbreiten | v41 | |
| 2 | Große Karte (M) | Namen lesbar, Farben verständlich, kein Ruckeln beim Ziehen und Zoomen | nach v41 | |

## 4. Offene Entscheidungen

| Nr. | Frage | Mein Vorschlag |
|---|---|---|
| E1 | Formelmotor im Bus abschwächen? Voll ausgebaut ist der Stadtbus schneller als der Formelwagen | Ja |
| E2 | Dürfen PKW Buslinien fahren? | Nein, nur Busse (steht so im Balance-Plan) |
| E3 | Wiegen Fahrgäste mit (ein voller Bus rund 4,5 t mehr)? | Ja |
| E4 | Tagezirkus: eine Linie am Tag als Pflicht oder als Ziel mit Bonus? | Ziel mit Bonus |

## 5. Vorschläge (umgesetzt, noch nicht bestätigt)

Die vollständigen Werte stehen im [Archiv, Abschnitt „Vorschläge“](Agenda_Archiv.md) und bei den Etappen.

| Bereich | Werte | Datei |
|---|---|---|
| Geld | Start 500 €, Halt 100 € + 50 € ohne Unfall, Linie 500 € Bonus, Rennen 1.000 € Preis, 200 € Einsatz | `economy.gd` |
| Baukasten | Preise, Gewichte und Wirkung aller Teile, Klassengrenzen | `tuning.gd`, `models.gd`, `stats.gd` |
| Kraftstoff | 10-facher Verbrauch, 1,70 € je Liter, 0,55 € je kWh | `fuel.gd`, `economy.gd` |
| Nitro | Flasche füllt 1/4, neu nach 60 s | `pickups.gd` |
| Kopfsteinpflaster | Komfort sinkt über 30 km/h, 20 % weniger Haftung bei Nässe | `main.gd`, `bus.gd` |
