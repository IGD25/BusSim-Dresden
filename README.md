# Bus-Simulator Dresden

Klassenprojekt: ein Bus-Simulator im echten Dresden, gebaut mit Godot 4.6.2 aus OpenStreetMap-Daten. Freie Fahrt mit Haltestellen, echte Buslinien (61, 63, 85, 62, 66), Rennen in der ganzen Stadt, 35 Fahrzeuge zum Umbauen in der 3D-Werkstatt, Tankstellen und Ladesäulen an echten Orten, LAN für bis zu 12 Spieler.

Hinweise für Claude Code stehen in `CLAUDE.md`, Planung und Stand in `docs/Agenda.md`.

## Ordner

```
godot/        Godot-Projekt (Skripte, Shader, Stadtdaten)
tools/osm/    Python-Skripte, die die Stadt und die Linien aus OSM bauen
docs/         Agenda, Testliste, Anleitung für die Lehrkraft
out/          hier landet die EXE (nicht im Git)
```

## Einrichten

1. **Godot 4.6.2** (Standard-Version, nicht .NET) herunterladen. Für die EXE zusätzlich die Export-Vorlagen 4.6.2 installieren (im Editor: Editor → Export-Vorlagen verwalten).
2. **Kartenkacheln:** Die 273 Kacheln (`godot/data/chunks/*.glb`, rund 570 MB) sind im ZIP `BusSim_Dresden_Komplett.zip` schon enthalten, aber nicht im Git (zu groß). Wer nur den Git-Stand hat (zum Beispiel von GitHub), baut sie neu (siehe „Stadt neu bauen“) oder kopiert den Ordner `godot/data/chunks/` aus dem ZIP.
3. Projekt im Godot-Editor öffnen (`godot/project.godot`). Beim ersten Öffnen importiert Godot die Kacheln, das dauert etwas.

## Starten und testen

In der **freien Fahrt** mit G aussteigen, mit WASD zu einem weißen Punkt auf der Minikarte gehen und direkt am geparkten Auto erneut G drücken. Die „Freie Werkstatt“ muss dafür ausgeschaltet sein. Folge der Route zum türkisen W oder wähle mit M eine andere Werkstatt. Halte vor der Halle an und drücke T. In der Garage kannst du das Auto einlagern, ein neues Modell in Serie übernehmen oder den Wagen zerlegen und passende Teile kostenlos einbauen.

Unter **Einstellungen → Verkehr in deiner Nähe** lassen sich KI-Autos und Fußgänger getrennt einstellen (je 0 bis 300). „Ruhig“, „Standard“ und „Voll“ setzen beide Regler auf 40, 120 oder 300. Die Änderung wirkt beim Übernehmen auch in der Pause. F3 zeigt die aktuellen Anzahlen und die Bildrate. Im LAN gelten die Einstellungen pro Rechner.

```
godot --path godot                                   # Spiel starten
godot --headless --path godot -- --test-verkehr      # Verkehr ohne Grafikkarte oder GLB-Kacheln prüfen
godot --headless --path godot -- --test-geld         # ein Test ohne Grafik
godot --headless --path godot -- --test-linien       # KI fährt alle Linien ab
godot --headless --fixed-fps 60 --path godot -- --test-freilauf  # Aussteigen, Garage und Umbau
```

Alle Tests und Schalter stehen in `CLAUDE.md`. Unter Windows heißt `godot` zum Beispiel `Godot_v4.6.2-stable_win64_console.exe`.

## EXE bauen

```
godot --headless --path godot --export-release "Windows Desktop" ../out/BusSim_Dresden.exe
```

Die Datei `out/BusSim_Dresden.exe` enthält das Spiel und die Stadt. Zum Verschicken zusammen mit der Startanleitung und den Godot-Lizenzhinweisen als ZIP packen.

## Stadt neu bauen

Voraussetzung: Python 3.10 oder neuer, dann `pip install -r tools/osm/requirements.txt`.

```
python tools/osm/build_city.py     # etwa 8 Minuten, schreibt godot/data/city.json, zebras.json, terrain.bin und chunks/
python tools/osm/lines_build.py    # Linien und fehlende Haltestellenschilder
godot --headless --path godot --import
```

Der dafür nötige OSM-Ausschnitt liegt schon bei (`tools/osm/data/dresden_cut3.osm.pbf`, Stand 8.12.2026), ebenso die Rohdaten der Linien (`lines_raw.json`) und das Höhenraster (`hoehe_basis.npz`). `build_city.py` braucht etwa 7 GB Arbeitsspeicher.

**Höhen neu rechnen** (nur nötig, wenn sich die Kartenfläche ändert): die 29 DGM1-Kacheln von Geodaten Sachsen (`dgm1_33<Rechtswert>_<Hochwert>_2_sn_tiff.zip`, Liste in `docs/Agenda.md`) nach `tools/osm/data/dgm/` legen, nicht entpacken, dann `python tools/osm/terrain_prep.py` und danach die Stadt neu bauen. Mit `FLACH=1 python tools/osm/build_city.py` entsteht die alte, flache Stadt.

Für einen **größeren Ausschnitt** oder **neue Linien** braucht man den Sachsen-Auszug von Geofabrik: https://download.geofabrik.de/europe/germany/sachsen-latest.osm.pbf. Die Datei nach `tools/osm/data/sachsen-latest.osm.pbf` legen (oder den Pfad in der Umgebungsvariable `SACHSEN_PBF` angeben). Dann:

```
python tools/osm/cut.py            # Ausschnitt schneiden (Grenzen oben im Skript)
python tools/osm/lines_extract.py  # alle DVB-Buslinien lesen
```

Wird die Karte größer, müssen die Rechtecke `AREAS` in `build_city.py` und `lines_build.py` dazu passen.

## Lizenzen und Quellen

- Kartendaten, Haltestellen und Linienwege: © OpenStreetMap-Mitwirkende, Open Database License (ODbL). Der Hinweis steht im Spiel.
- Keine Logos, Marken oder Farben der Dresdner Verkehrsbetriebe. Lackierungen sind eigene Designs.
- Höhendaten: Geodaten Sachsen (DGM1), Datenlizenz Deutschland – Namensnennung – Version 2.0. Der Hinweis steht im Spiel (Hauptmenü und Anleitung).
