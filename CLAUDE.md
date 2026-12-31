# Bus-Simulator Dresden: Hinweise für Claude Code

## Projekt

- Klassenprojekt von Kjell (DuBAS Dresden, Ausbildung Fachinformatiker Anwendungsentwicklung). Ziel: Spaß im Unterricht, kein Produkt.
- Bus-Simulator im echten Dresden, gebaut aus OpenStreetMap-Daten. Freie Fahrt, echte Buslinien (61, 63, 85, 62, 66), Rennen, LAN bis 12 Spieler.
- Engine: **Godot 4.6.2**, GDScript. Renderer Forward+, automatischer Rückfall auf OpenGL 3.
- Die Stadtgeometrie wird mit Python aus OSM erzeugt (`tools/osm`). Die Dateien in `godot/data` nicht von Hand bearbeiten.
- Stand und Planung: `docs/Agenda.md`. Was Kjell testen soll: `docs/Testliste.md`. Für die Schule: `docs/Anleitung_Lehrkraft.md`.

## Arbeitsweise (verbindlich)

- Antworten, Kommentare, Texte im Spiel und Doku auf **Deutsch**.
- Kleine Schritte: je Befehl eine Etappe (oder mehrere, wenn Kjell das sagt). „Fertig statt perfekt.“
- Direkt und ehrlich berichten: was getestet ist, was nicht (zum Beispiel nur ohne Grafikkarte oder nur mit Bots).
- Keine Marken, Logos, echten Modellnamen oder Farben der DVB. Lackierungen höchstens „im Stil von“.
- Nach jeder Änderung die passenden Tests laufen lassen, vor einem EXE-Export alle (siehe unten).
- Nach jeder Etappe `docs/Agenda.md` und `docs/Testliste.md` nachziehen.
- Nicht fragen, was für dieses Projekt pausiert wird. Es ist ein Klassenprojekt.
- Werte, die Kjell nicht vorgegeben hat, als Vorschlag kennzeichnen (Agenda, Abschnitt „Vorschläge“).

## Aufbau

| Pfad | Inhalt |
|---|---|
| `godot/project.godot`, `main.tscn` | Godot-Projekt, Hauptszene |
| `godot/main.gd` | Spielablauf, Menüs, HUD, Karte, Kamera, Tests und Kommandozeilen-Schalter |
| `godot/bus.gd` | Fahrmodell, Schaden, Nitro, Extra-Turbo, Lenkstufen (`HANDLING`) |
| `godot/models.gd` | Fahrzeugliste: 35 Modelle mit Klasse, Werten, Gewicht, Motor, Tank, Serienteilen, Form. Die Nummer steht im Spielstand und geht ins Netz: nur hinten anhängen |
| `godot/bus_model.gd` | Busse aus Code (Länge, Höhe, Oberdeck, Gelenke); `make(skin, model, look)` baut jedes Modell und liefert ein Dictionary mit Maßen, Kamera, Trefferflächen |
| `godot/terrain.gd` | Gelände: Höhenraster (`data/terrain.bin`) und Brückendecks (`city.json` → `bridges`). `at`, `surface(x, z, hint)`, `top`, `tilt`. Wird von Bus, KI, Verkehr, Netz und Stadt genutzt |
| `tools/osm/terrain.py` | Gelände im Stadtbau: Höhen, Brückenketten (`Decks`), Zerschneiden am 20-m-Raster und Auflegen (`drape`) |
| `tools/osm/terrain_prep.py` | DGM1-Kacheln → `tools/osm/data/hoehe_basis.npz` (20-m-Raster in Spielkoordinaten) |
| `godot/kfz_model.gd` | PKW, Kleinbusse, Quad, Panzer, Formelwagen aus Maßen (`TYPEN`), mit denselben Schlüsseln wie das Busmodell |
| `godot/anbau.gd`, `vehicle_trim.gd` | sichtbare Teile aus der Werkstatt am Modell; feste Anbauteile der Busse |
| `godot/cockpit.gd`, `instruments.gd` | Fahrerplatz mit Anzeigen für alle Modelle (Werte `cab_*`, `cam_eye`, `cam_pitch` im Modell). Quad, Panzer, Formelwagen haben einen einfachen in `kfz_model.gd` |
| `godot/tuning.gd`, `stats.gd` | Teile (31 Plätze, Wirkung, Bauplan-Code); Werte-Balken, Leistungsindex, Klassen D bis S |
| `godot/garage.gd` | Regeln für Besitz, Tausch, Kauf, Geplantes (`planned`), Baupläne, Skins, Freie Werkstatt (ohne Oberfläche) |
| `godot/werkstatt.gd`, `hauptmenue.gd`, `showroom.gd`, `ui_stil.gd` | Fahrzeugwahl und Werkstatt, Hauptmenü, 3D-Bühne, gemeinsamer Stil. Klick-Test in `test_werkstatt.gd` |
| `godot/belag.gd` | Belag unter dem Fahrzeug (Asphalt, Kopfstein-, Betonpflaster) aus `city.json`. Wirkung in `bus.gd` (`WET_COBBLE`, `_rumpeln`), `main.gd` (`COMFORT_COBBLE`), `sound.gd`. Test in `test_belag.gd` |
| `godot/karte.gd` | Ebenen der großen Karte: Straßennamen und Belag (Zoomgrenzen oben in der Datei). Test: `--script res://test_karte.gd` |
| `godot/fuel.gd` | Tank, Verbrauch, Tankstellen und Ladesäulen (`data/tankstellen.json` aus `tools/osm/fuel_build.py`) |
| `godot/streets.gd`, `street_models.gd`, `platforms.gd` | Straßenleben: Stadtmobiliar, parkende Autos, Wartende (`data/streetlife.json` aus `tools/osm/streetlife.py`) |
| `godot/city.gd` | Stadt laden: Kacheln (`data/chunks/*.glb`), Kollision, Bäume, Laternen, Haltestellen, Sichtweite |
| `godot/traffic.gd`, `vehicles.gd` | Straßengraph, KI-Autos, Fußgänger, Straßenbahnen, MultiMesh. `data/zebras.json` enthält die Übergänge aus dem Stadtbau. Tests in `test_traffic.gd` |
| `godot/ai_driver.gd` | KI-Fahrer: A* auf dem Straßengraph, Wegfolgen, Halte |
| `godot/race.gd` | Rennfelder (`FIELD_DEFS`), Rennablauf im LAN und gegen die KI, Geisterstart, Einladung |
| `godot/pickups.gd` | Nitro-Flaschen: Stellen aus dem Straßengraphen, Einsammeln, Rennflaschen, Vergabe im LAN. Test in `test_pickups.gd` |
| `godot/weight.gd` | Gewicht vorn und hinten je Fahrzeug und Teil, Wirkung im Fahrmodell (Serie = Faktor 1), Schaden im LAN nach Gewicht. Test in `test_baukasten.gd` |
| `godot/lines.gd` | Buslinien aus `data/lines.json` |
| `godot/net.gd` | LAN (ENet, Broadcast-Suche, Zustände, Nachrichten) |
| `godot/gfx.gd`, `props.gd`, `sound.gd` | Licht, Himmel, Wetter, Grafikstufen, Requisiten, erzeugte Töne |
| `godot/economy.gd`, `skins.gd`, `account.gd` | Geldwerte, Lackierungen, Speicherstand (`H:\BusSim\spielstand.dat`, geschützt mit HMAC, `Account.save_blob`/`load_blob` auch für weitere Dateien; ohne Laufwerk H: `user://`; `--speicher=ORDNER`) |
| `godot/shaders/` | Fassaden, Dächer, Boden, Wasser, Himmel, Laub, Ampeln, Buslack (16 Muster, davon Gold und Diamant), Nitro |
| `godot/data/city.json`, `lines.json` | Straßen, Haltestellen, Bäume usw. und Linien (erzeugt) |
| `godot/data/chunks/` | 273 Kacheln mit 600 m Kantenlänge (erzeugt, nicht im Git, siehe README) |
| `tools/osm/` | Python-Pipeline: Ausschnitt schneiden, Stadt bauen, Linien bauen |
| `docs/` | Agenda, Testliste, Anleitung für die Lehrkraft |

## Befehle

`GODOT` steht für die Godot-4.6.2-Programmdatei (unter Windows die Konsolenversion `Godot_v4.6.2-stable_win64_console.exe`). Alle Pfade relativ zum Repository.

- Spiel starten: `GODOT --path godot`
- Nach neuen oder geänderten GLB-Dateien importieren: `GODOT --headless --path godot --import`
- Skript prüfen: `GODOT --headless --path godot --check-only --script race.gd`
- Tests (ohne Grafik, Simulationszeit), jeweils `GODOT --headless --path godot -- <Schalter>`:
  - `--test-fahrmodell`, `--test-schaden`, `--test-geld`, `--test-konto`, `--test-verkehr` (ohne GLB-Kacheln, auch mit `--auto` oder `--lite`), `--test-nitro`, `--test-flammen-netz`
  - `--test-lenkung`, `--test-sweetspot`, `--test-weg`, `--test-rennfelder`, `--test-linien`, `--test-steigung`, `--test-kamera`, `--test-drift`, `--test-bestenliste`, `--test-komfort`, `--test-tuning`, `--test-auftrag`, `--test-nitro-flaschen`, `--test-baukasten`, `--test-werkstatt` (Mausklicks im 1280 × 720 großen Fenster), `--test-belag`, `--test-freilauf` (aussteigen, Autos klauen, Werkstätten; `freilauf.gd`, `werkhoefe.gd`)
  - Schneller mit `--fixed-fps 60` vor `--path`, Ergebnis gleich. Mehrere Tests nebeneinander brauchen je ein eigenes `--speicher=ORDNER`.
  - Fahrerplätze aller Modelle: `GODOT --headless --fixed-fps 60 --path godot --script "$PWD/tools/cockpit_check.gd" -- --start --bench=5000 --lite` (mit `--modelle=0,22` nur diese; mit Grafik auch Bilder nach `$BUSSIM_BILDER`). Straßenleben: `GODOT --headless --path godot --script res://test_streets.gd`. Kartenebenen: `GODOT --headless --path godot --script res://test_karte.gd`
  - `--flach`: Spiel ohne Höhen (Physik). Die Testfeld-Tests setzen das selbst, damit ihre Werte gleich bleiben.
- EXE bauen (Export-Vorlagen 4.6.2 nötig): `GODOT --headless --path godot --export-release "Windows Desktop" ../out/BusSim_Dresden.exe`
- EXE prüfen: `GODOT --headless --main-pack out/BusSim_Dresden.exe -- --test-geld`
- LAN mit Bots auf einem Rechner: `GODOT --headless --path godot -- --bot --lan --name=A --field=4 --at-field --quit-after=60`. Weitere Schalter: `--stats=10`, `--leave-if-host=20`, `--leave-in-race=20`, `--park=x,z`, `--no-jitter`, `--linie=85`, `--einladen-nach=10`, `--einladung-annehmen`, `--motor-kaputt`, `--abschleppen-nach=25` (mit `--linie=85` fährt ein Bot die Linie mit Halten ab)
- Screenshots: `GODOT --path godot -- --start --shot=bild.png --shot-after=8`, dazu `--cam=x,y,z,zx,zy,zz`, `--cam-bus=...`, `--time=0..3`, `--wet=1`, `--cammode=2`, `--bigmap`, `--map-size=11000`, `--map-center=x,z`, `--linie=63/2`, `--linienmenue`, `--nitro-fx`, `--turbo-fx`, `--skin-galerie`, `--garage`, `--quality=0..4`, `--look=drehung,neigung` (freie Kamera in Grad), `--fahrzeug=0..34`, `--fahrzeug-galerie=0..2`, `--werkstatt=menue|fahrzeuge|lack|lack:gold|plan|geplant|seite0..4|motor:7`, `--tuning=M,B,N,S,F,R`
- Stadt neu bauen (etwa 8 Minuten, etwa 7 GB Arbeitsspeicher): `python tools/osm/build_city.py`, danach `python tools/osm/lines_build.py`, danach importieren
- Linien neu aus OSM lesen (braucht den Sachsen-Auszug): `python tools/osm/lines_extract.py`
- Größeren Kartenausschnitt schneiden (braucht den Sachsen-Auszug): Grenzen in `tools/osm/cut.py` anpassen, `python tools/osm/cut.py`

## Wo welche Werte stehen

- Geld: `economy.gd`. Fahrmodell, Nitro, Extra-Turbo, Lenkstufen: Konstanten oben in `bus.gd`.
- Freie Kamera (Empfindlichkeit, Grenzen, Mausrad): `LOOK_*` und `ZOOM_*` oben in `main.gd`. Mausbewegung über `screen_relative`, sonst hängt die Empfindlichkeit an der Fenstergröße.
- Fahrzeuge: `LIST` in `models.gd` (0 Stadtbus, 1 Limousine, 2 Kleinwagen, 3 Gelenkbus, dann die übrigen), im Zustand Bits 16 bis 21. Teile: `PARTS` in `tuning.gd` (Preis, kg, `wirkung`, Plus, Minus), Klassengrenzen in `stats.gd`, Kraftstoff in `fuel.gd`. Neue Plätze und Teile nur hinten anhängen. Nach Änderungen an Fahrzeug oder Teilen `bus.refresh_fx()`. Die Stufen stehen als Liste im HELLO.
- Aufträge BSZ ET: `jobs.gd` (`PLACES`, Bezahlung, Zeitvorgabe).
- Bestenlisten: `records.gd` (`bestenliste.dat`), eigene Strecken: `custom_defs` in `race.gd` (`strecken.dat`, Feldnummern ab 100, Art 3).
- Rennfelder: `FIELD_DEFS` in `race.gd`. Die Feldnummer ist die Position in der Liste plus 1 und geht so ins Netz. Neue Felder nur hinten anhängen.
- Lackierungen: `LIST` in `skins.gd` (nach Preis sortiert), Muster in `shaders/bus_paint.gdshader`. Gold und Diamant stehen in `SPECIAL`.
- Linien: `LINES` in `tools/osm/lines_build.py` (Relation, erster und letzter Halt).
- Straßenbreite: OSM `width`, sonst `HALF_W` und Spurzahl in `build_city.py` (`breiten_uebertragen`: gemessene Breite gilt bis `BREITE_WEIT` weiter). Belag: `BELAG` in `build_city.py`, steht in UV2.y der Fahrbahn und in `city.json` (Straßen-Flags, Bits 1 und 2; Bit 0 ist die Brücke).
- Kartenfläche: `AREAS` (Rechtecke) in `tools/osm/build_city.py`, passend dazu die Grenzen in `cut.py` und `AREAS` in `lines_build.py`.

## Koordinaten

- x = Osten, z = Süden (Norden ist −z), y = oben. Ursprung am Altmarkt (Länge 13,7403, Breite 51,0508).
- x = (Länge − 13,7403) · 111320 · cos(51,045°), z = −(Breite − 51,0508) · 110540.
- Kacheln: 600 m, Datei `c_<i>_<j>.glb` für die Kachel ab x = i·600, z = j·600.
- Höhe: y = Höhe über NN − 113 m (`HREF` in `tools/osm/terrain.py`). Raster 20 m, bilinear, gleiche Werte in Python und Godot.

## Netz

- Broadcast-Suche auf UDP 7789, Spiel über ENet auf UDP 7788. Für mehrere Instanzen auf einem PC Ausweichports 7790 bis 7812.
- Vollvernetzt: Von zwei Rechnern verbindet sich der mit der kleineren Kennung. Godot verweigert `connect_to_host` auf einem ENetConnection, der schon Peers hat, deshalb gibt es je ausgehender Verbindung einen eigenen Host.
- Zustand 15-mal pro Sekunde: `[STATE, nr, x, y, z, yaw, tempo, lenkung, front, seite, heck, motor, flags, ms, geld, linie]`. flags: Bit 0 Nitro, Bit 1 Bremse, Bit 4 Extra-Turbo, Bits 8 bis 15 Rennfeld, Bits 16 bis 21 Fahrzeugmodell.
- Nachrichtentypen (enum in `net.gd`): HELLO, STATE, CHAT, BUSHIT, NUM, PING, PONG, RACE_PROPOSE, RACE_GO, RACE_FINISH, RACE_RESULT, RACE_ABORT, BYE, RACE_LEAVE, RACE_INVITE, RECORD, TOW, NITRO_TAKE, NITRO_GOT, NITRO_SYNC. Neue Typen nur hinten anhängen.
- Bus gegen Bus rechnet der Spieler mit der kleineren Nummer. Unter 1,5 m/s gibt es keinen Schaden, durchlässige Busse (Geisterstart) zählen nicht.
- Alle Spieler brauchen dieselbe Version.

## Stolperfallen

- GDScript: Eine Schleifenvariable darf nicht so heißen wie ein Funktionsparameter (Parse-Fehler, das ganze Spiel startet dann nicht).
- Textersetzungen per Skript immer mit Prüfung, dass die Stelle genau einmal vorkommt. Falsche Einrückung führt sonst zu stillen Fehlern.
- Shader: `smoothstep` mit gleichen Kanten ergibt NaN.
- Tests speichern nicht ins echte Konto (`--test-konto` nutzt `user://konto_test.json`).
- Straßen aus OSM: `highway=busway` und `highway=construction` (mit Straßentyp) werden als normale Straßen gebaut, sonst fehlen Stücke der Linien 63 und 61.
- Nach jedem Neubau der Stadt `lines_build.py` erneut laufen lassen, es ergänzt fehlende Haltestellenschilder in `city.json`.
- Ohne Grafikkarte (Linux) gehen Screenshots mit `xvfb-run` und lavapipe (`VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`), nur 1 bis 3 FPS. Bildraten von dort sind wertlos.
- Kartendaten: © OpenStreetMap-Mitwirkende, ODbL. Höhen: Geodaten Sachsen (dl-de/by-2-0). Beide Hinweise müssen im Spiel sichtbar bleiben.
- Gelände: Fahrzeuge haben keine Schwerkraft mehr. Ihre Höhe setzt `Terrain.surface(x, z, alte_höhe)`. Wer ein Fahrzeug versetzt, ruft danach `bus.snap_to_ground()` (oder `place_bus`), sonst landet es nach einem Sprung unter einer Brücke.
- Flache Schichten im Stadtbau müssen über `add_area` (zerschneidet am Raster) oder `drape` laufen. Eine Fläche, die nicht am Raster geteilt ist, gibt am Hang Risse und Flackern.
- Brückendecks: über Straßen und Gleisen mindestens 4,8 m (`Decks.CLEAR`). Eisenbahnbrücken gehen nicht an Godot (`to_json`), sonst klettern Fahrzeuge auf niedrige Gleisdecks.
