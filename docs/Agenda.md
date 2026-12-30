# Bus-Simulator Dresden: Agenda

Stand 30.12.2026. Alle Daten sind aus 2026. Ausführliche Beschreibungen, Messwerte und Entscheidungen stehen im [Agenda-Archiv](Agenda_Archiv.md), die Haken-Liste in der [Testliste](Testliste.md).

## 1. Sonderereignisse

| Wann | Was passiert ist | Folge | Stand |
|---|---|---|---|
| 24.12. | **Zweites v40 entstanden:** „Zu Fuß durch Dresden, Autos klauen, Werkstätten, Teilelager“, auf dem Zweig `release/v40-windows` veröffentlicht, aber nicht in `main` | Zwei getrennte Stände. Das Release v40 kennt kein Kopfsteinpflaster, `main` kennt kein Aussteigen | **Offen: zusammenführen** |
| 27.12. | Straßenarbeit als „Version 40“ begonnen, ohne das zweite v40 zu bemerken | Versionsnummer doppelt. Ein neues Release muss **v41** heißen | Offen |
| 27. bis 30.12. | GitHub lehnte jeden Upload ab (Claude war mit dem Konto Annoy2006 verbunden, ohne Schreibrecht) | Straßen lagen nur in der Sitzung | Behoben durch Einladung |
| 23.12. | v32 und v33 (Straßenleben, Fahrerplätze) waren in einem zweiten Zweig entstanden und fehlten | Vor v38 zusammengeführt | Behoben |
| 16. bis 21.12. | Zwei getrennte Stände (Gelände und Kamera) | Version 26: zusammengeführt | Behoben |
| 30.12. bemerkt | Das Projekt ist auf GitHub **öffentlich**, das Archiv nennt es „privat“ | Jeder kann Code und EXE sehen. Ändern unter Settings, falls nicht gewollt | Deine Entscheidung |

Ein Probe-Zusammenführen der beiden v40 (ohne etwas zu ändern) ergibt Konflikte in `main.gd`, `build-v40.yml`, `Agenda.md` und `Testliste.md`. Das ist lösbar, muss danach aber neu getestet werden.

## 2. Was wann entwickelt wurde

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
| 24.12. | v40 | Zu Fuß, Autos klauen, 8 Werkstätten, Garage, Teilelager (zweiter Stand) | ja, **ohne** die Straßen |
| 27.12. | nur `main` | Kopfsteinpflaster und echte Straßenbreite | **nein** |

## 3. Was geplant ist

| Thema | Inhalt | Wunsch oder Vorschlag | Aufwand |
|---|---|---|---|
| **Stände zusammenführen** | Beide v40 vereinen, testen, als v41 veröffentlichen | Vorschlag, zuerst erledigen | M |
| Farbstimmung | Warmer Abend, kühle Nacht, grauer Regen | Vorschlag, noch nicht bestätigt | S |
| Echte Texturen | Putz, Sandstein, Ziegel, Asphalt (nur freie Texturen) | Vorschlag, noch nicht bestätigt | L |
| Nitro im Rennen | Drei Flaschen nebeneinander, kommen nach 2 s wieder | Wunsch Kjell | S |
| Tagezirkus | Host gibt Zeit und Wetter vor, Nachtrennen, Linienwahl mit Wartenden | Wunsch Kjell | L |
| Geld auf der Linie | 20 € je Halt und 8 € je Fahrgast, mehr Wartende auf vollen Linien | Wunsch aus dem Baukasten-Plan | M |
| Straßen Teil 2 | Gehwege nach OpenStreetMap, Abbiegepfeile, Schotterwege | Vorschlag | M |
| Skin-Stufe „Meister“ | Vierte Stufe nach Gold und Diamant | Idee | S |
| Bus-Details | Türen, Kollision am Gelenkbus-Anhänger | Offen aus Etappe 31 | M |
| Linie 66 bis Nickern | Karte dafür vergrößern | Offen | M |
| Fahrplan, Schaltung | Pünktlichkeit auf Linien, Gänge | Nicht entschieden | M |

S = eine Unterrichtsstunde, M = ein bis zwei Stunden, L = mehrere Abende.

## 4. Was getestet werden muss

Alles wurde bisher automatisch, ohne Grafikkarte und im LAN nur mit Bots auf einem Rechner geprüft (v40 laut Release auch unter macOS mit Grafik). In der [Testliste](Testliste.md) ist **noch kein Haken gesetzt**.

| Rang | Was | Worauf achten | Welche Version | Ergebnis |
|---|---|---|---|---|
| 1 | Start am Schul-PC | EXE startet, Ladezeit, Meldung von Windows | v40 | |
| 1 | Bildrate (F3) | Grafik Hoch, Ultra, Maximal; Tag und Nacht; voller Verkehr | v40 | |
| 1 | LAN im Klassenraum | Alle finden sich, Firewall, flüssig bei vielen Spielern | v40 | |
| 1 | Alter Spielstand | Geld, Fahrzeuge, Teile sind nach dem Update da | v40 | |
| 2 | Aussteigen und Klauen | G, Route zur Werkstatt, Zerlegen, Teil einbauen, speichern | v40 | |
| 2 | Werkstatt und „Geplant“ | Vormerken, Probefahrt, Gesamtpreis, kaufen | v40 | |
| 2 | Fahrzeuge und Klassen | Fühlen sie sich verschieden an, ist eines zu stark | v40 | |
| 2 | Rennen im LAN | Einladung, Klassen, Geisterstart, Nitro-Flaschen | v40 | |
| 2 | Tanken und Laden | Zu oft oder zu selten, Säulen an sinnvollen Stellen | v40 | |
| 3 | Buslinien | 61, 63, 85, 62, 66: Weg, Halte, Geld, Komfort | v40 | |
| 3 | Fahrerplätze und Stadt | Anzeigen, Scheibenwischer, Gebäude, Marktstände | v40 | |
| nach v41 | Kopfsteinpflaster | Rumpeln, Nässe, Flimmern, Straßenbreiten | noch keine EXE | |

## 5. Offene Entscheidungen

| Nr. | Frage | Mein Vorschlag |
|---|---|---|
| 1 | Beide v40 zusammenführen und als v41 veröffentlichen? | Ja |
| 2 | Formelmotor im Bus abschwächen? Voll ausgebaut ist der Stadtbus schneller als der Formelwagen | Ja |
| 3 | Dürfen PKW Buslinien fahren? | Nein, nur Busse (steht so im Balance-Plan) |
| 4 | Wiegen Fahrgäste mit (ein voller Bus rund 4,5 t mehr)? | Ja |
| 5 | Tagezirkus: eine Linie am Tag als Pflicht oder als Ziel mit Bonus? | Ziel mit Bonus |
| 6 | GitHub-Projekt öffentlich lassen? | Du entscheidest |

## 6. Vorschläge (umgesetzt, noch nicht bestätigt)

Die vollständigen Werte stehen im [Archiv, Abschnitt „Vorschläge“](Agenda_Archiv.md) und bei den Etappen.

| Bereich | Werte | Datei |
|---|---|---|
| Geld | Start 500 €, Halt 100 € + 50 € ohne Unfall, Linie 500 € Bonus, Rennen 1.000 € Preis, 200 € Einsatz | `economy.gd` |
| Baukasten | Preise, Gewichte und Wirkung aller Teile, Klassengrenzen | `tuning.gd`, `models.gd`, `stats.gd` |
| Kraftstoff | 10-facher Verbrauch, 1,70 € je Liter, 0,55 € je kWh | `fuel.gd`, `economy.gd` |
| Nitro | Flasche füllt 1/4, neu nach 60 s | `pickups.gd` |
| Kopfsteinpflaster | Komfort sinkt über 30 km/h, 20 % weniger Haftung bei Nässe | `main.gd`, `bus.gd` |
