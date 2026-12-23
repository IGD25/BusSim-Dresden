# Bus Simulator Dresden: Anleitung für die Lehrkraft

Stand 23.12.2026, Version 38. Diese Anleitung gehört zu Etappe 15 (Schul-Test). Sie beschreibt, wie das Spiel im Klassenraum gestartet wird, was das Netz braucht und was bei Problemen hilft.

## Worum geht es

Ein Bus-Simulator im echten Dresden (Innenstadt, Löbtau, Plauen, Südhöhe, Strehlen, Striesen, Blasewitz, Loschwitz, Bühlau bis zum Fernsehturm), gebaut aus freien OpenStreetMap-Daten. Man fährt frei durch die Stadt oder auf einer echten Buslinie (61, 63, 85, 62, 66), steuert Haltestellen an und verdient damit Spielgeld. Bis zu 12 Rechner im selben Netz fahren gemeinsam in derselben Stadt. An 9 Stellen in der Stadt gibt es kurze Rennen um Spielgeld. Echtes Geld, Käufe, Werbung oder Internet gibt es nicht.

## Was gebraucht wird

- Windows 10 oder 11 (64 Bit).
- Grafikkarte mit Vulkan oder DirectX 12. Ältere Grafik schaltet automatisch auf einen einfacheren Modus (OpenGL 3.3) um.
- Arbeitsspeicher: Seit dem Gelände (echte Höhen) ist die Stadt größer. Ohne Grafik gemessen 1,1 GB, mit Grafik geschätzt 2 GB, dazu etwa 1 GB Grafikspeicher. Auf echter Hardware ist das noch nicht gemessen. Geprüft wurde ein Schul-PC mit RTX 4060 (PC-51-12), allerdings mit einer älteren, kleineren Version.
- Eine einzige Datei: `BusSim_Dresden.exe` (etwa 390 MB, als ZIP etwa 310 MB). Keine Installation, keine Internetverbindung.

## Start

1. `BusSim_Dresden.exe` auf jeden PC kopieren (USB-Stick oder Netzlaufwerk). Kommt sie als ZIP, zuerst entpacken.
2. Doppelklick. Falls Windows „Der Computer wurde durch Windows geschützt“ meldet: „Weitere Informationen“ und dann „Trotzdem ausführen“. Die Datei ist nicht signiert. Ist das an Schul-PCs gesperrt, muss die IT-Abteilung die Datei freigeben.
3. Im Hauptmenü den eigenen Namen eintragen (wird im Netz angezeigt, bitte keine vollständigen Namen).
4. „Allein fahren“ oder „Mit anderen“ (LAN) wählen.

## Netzwerk (LAN)

- Alle PCs müssen im selben Netz sein, am besten per Kabel im Klassenraum.
- Alle PCs brauchen dieselbe Version der EXE.
- Die PCs finden sich automatisch per Broadcast. Eine IP-Adresse muss niemand eintippen.
- Verwendete Ports, nur im lokalen Netz: UDP 7788 (Spiel) und UDP 7789 (Suche). Für mehrere Spiele auf einem PC (nur Tests) zusätzlich UDP 7790 bis 7812.
- Beim ersten LAN-Start fragt die Windows-Firewall nach dem Zugriff. Bitte „Zulassen“ für private Netzwerke wählen. Ohne Administratorrechte geht das eventuell nicht. Dann muss die IT eine Regel anlegen, zum Beispiel:

```
netsh advfirewall firewall add rule name="Bus Simulator Dresden" dir=in action=allow protocol=UDP localport=7788-7812 profile=domain,private
```

- Gäste-WLAN mit „Client-Isolation“ verhindert, dass sich die Geräte sehen. Dann funktioniert nur „Allein fahren“.
- Es gibt keinen festen Server. Verlässt ein Spieler das Spiel, fahren die anderen weiter.
- Netzlast: etwa 23 kB/s pro PC bei 12 Spielern (Test mit 12 Instanzen). Das ist für jedes Schulnetz unkritisch.

## Daten und Datenschutz

- Fahrzeuge: 35 erfundene Modelle ohne Marken (Busse und PKW). Man kauft sie mit Spielgeld und baut sie in der Werkstatt um. Gewicht, Verbrauch und Fahrverhalten ändern sich dabei, das lässt sich gut für Physik oder Technik nutzen. In der „Freien Werkstatt“ ist alles kostenlos.
- Ein „Panzer“ ist als Spaßfahrzeug dabei. Er hat keine Waffen und kann nicht schießen.
- Gespeichert wird nur auf dem eigenen PC: Name, Spielgeld, Fahrzeuge, Teile, Umbauten, Lackierungen, Einstellungen.
- Ort der Datei: `H:\BusSim\spielstand.dat` (nicht lesbar, gegen Schummeln geschützt; wer sie verändert, bekommt ein neues Konto). Der Ordner `BusSim` wird beim ersten Start angelegt. Gibt es auf dem PC kein Laufwerk H: oder darf man dort nicht schreiben, liegt die Datei unter `%APPDATA%\Godot\app_userdata\Bus Simulator Dresden\konto.json`. Welcher Ort gilt, steht im Spiel unter Einstellungen.
- Ein älterer Spielstand vom `%APPDATA%`-Ort wird beim ersten Start automatisch nach `H:\BusSim` kopiert.
- Es werden keine Daten ins Internet geschickt. Im LAN sehen die anderen nur den Namen, die Lackierung, die Busposition, die gefahrene Linie und den Kontostand.
- Den Spielstand zurücksetzen: die Datei `spielstand.dat` löschen. Ein älteres `konto.json` wird beim ersten Start übernommen und dann gelöscht.

## Bedienung (Kurzfassung)

| Taste | Funktion |
|---|---|
| W / S oder Pfeiltasten | Gas, Bremse, im Stand rückwärts |
| A / D oder Pfeiltasten | Lenken |
| Shift | Nitro (bei etwa 20 km/h gezündet: Extra-Turbo). Start mit 1/3 Tank, blaue Flaschen auf der Straße füllen ihn auf |
| Leertaste | Handbremse; bei Tempo mit Lenkeinschlag: Driften |
| L | Buslinie wählen (61, 63, 85, 62, 66 oder freie Fahrt) |
| I / J | Im LAN alle zum Rennen einladen / Einladung annehmen |
| K | Im Rennfeld gegen die KI fahren (sonst wartet man auf Mitspieler) |
| B | Bestenlisten (Rennen und Linien) |
| N (auf der großen Karte) | Eigenes Rennen: Start und Ziel anklicken |
| O | Auftrag vom BSZ Elektrotechnik (Schüler abholen und wegbringen) |
| Z | Im LAN einen Mitspieler mit kaputtem Motor abschleppen |
| F | Tanken oder laden (an der Säule, im Stand) |
| T | Werkstatt (nur im Stand) |
| M | Große Karte |
| C | Kamera wechseln (hinter dem Bus, weit, Fahrerplatz mit Anzeigen) |
| Rechte Maustaste (halten) | Umschauen: im Fahrerplatz den Kopf drehen, sonst um den Bus kreisen |
| Mausrad | Abstand der Kamera hinter dem Bus |
| Q / E | Blick nach links / rechts, solange gedrückt |
| R | Bus zurücksetzen (auf einer Linie an den letzten Halt) |
| Enter | Chat (nur LAN) |
| Tab | Spielerliste (nur LAN) |
| Esc | Pause und Menü |

Beenden: Esc, dann „Hauptmenü“, dann „Beenden“. Alternativ Alt+F4, der Spielstand wird dabei gespeichert.

## Schul-Test (Etappe 15), Ablauf für etwa 20 Minuten

1. Zwei PCs starten, beide „Mit anderen“. Ziel: Innerhalb von etwa 5 Sekunden zeigt jeder Bildschirm „LAN: 2 Spieler“ und den anderen Bus mit Namen.
2. Chat testen (Enter): Die Nachricht erscheint auf beiden Bildschirmen.
3. F3 drücken: Bildrate und Netzlast werden oben rechts angezeigt. Werte notieren, einmal mit der Grafikstufe „Hoch“, einmal mit „Mittel“ (Einstellungen).
4. Ein PC wählt mit L eine Linie. Der andere sieht an dessen Bus die Liniennummer und das Ziel.
5. Ein PC drückt I (Einladung), die anderen drücken J. Alle stehen im selben Rennfeld, nach wenigen Sekunden startet der Countdown. Das Ergebnis notieren.
6. Weitere PCs dazunehmen, bis zu 12. Prüfen: Alle sehen sich, jeder bekommt eine eigene Nummer (Tab).
7. Einen PC mitten in der Fahrt schließen. Die anderen müssen ohne Absturz weiterfahren.

## Probleme und Lösungen

| Problem | Ursache und Lösung |
|---|---|
| Andere Spieler erscheinen nicht | Firewall blockiert UDP 7788/7789 (siehe oben), die PCs sind in verschiedenen Netzen oder im WLAN mit Client-Isolation, oder sie haben verschiedene Versionen der EXE. |
| Spiel ruckelt | Unter Einstellungen im Bereich „Verkehr in deiner Nähe“ die Vorgabe „Ruhig“ wählen und übernehmen. F3 zeigt Bildrate und Verkehrszahlen. Bei Bedarf die Grafikstufe auf „Mittel“ oder „Niedrig“ stellen. |
| Startet nicht / schwarzer Bildschirm | Grafiktreiber aktualisieren. Das Spiel versucht automatisch den einfacheren Grafikmodus. |
| Windows blockiert die Datei | „Weitere Informationen“ und dann „Trotzdem ausführen“, sonst Freigabe durch die IT. |
| Kein Ton | Lautstärke in den Einstellungen prüfen. |

## Hinweis

Kartendaten, Haltestellen und Linienwege © OpenStreetMap-Mitwirkende, Lizenz ODbL. Höhendaten: Geodaten Sachsen, Datenlizenz Deutschland – Namensnennung – Version 2.0. Beide Hinweise stehen auch im Spiel (Hauptmenü und Anleitung). Die Linien sind nachgebaut, ohne Logos und Farben der Dresdner Verkehrsbetriebe.
