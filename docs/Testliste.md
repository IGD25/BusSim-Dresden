# Bus-Simulator Dresden: Testliste (Stand 14.12.2026, EXE vom 14.12. 11:34, ca. 277 MB, als ZIP 200 MB)

Bisher lief das Spiel nur ohne echte Grafikkarte (Software-Rendering, 1 bis 3 FPS) und das Netz nur mit Test-Bots auf einem Rechner. Was am echten PC und mit echten Mitspielern passiert, zeigt erst dieser Test.

Haken setzen, was klappt. Bei Abweichung kurz notieren: was du gemacht hast, was passiert ist, was du erwartet hast. Fehlermeldungen bitte abfotografieren oder kopieren.

## 1. Start und Menü

- [ ] Das ZIP entpacken, dann die EXE starten (nicht direkt aus dem ZIP-Fenster).
- [ ] Windows-Warnung „geschützt“: „Weitere Informationen“, dann „Trotzdem ausführen“.
- [ ] Hauptmenü erscheint: Name, Allein fahren, Im LAN fahren, Garage, Einstellungen, Anleitung, Beenden.
- [ ] Den Namen ändern, Spiel beenden, neu starten: Der Name ist noch da.
- [ ] Anleitung lässt sich scrollen. Sie erklärt Buslinien, Extra-Turbo, Rennfelder und Einladung (I/J).
- [ ] Ladezeit bis zum Menü notieren: ____ Sekunden.

## 2. Einstellungen und Leistung

- [ ] F3 zeigt die Bildrate. Werte notieren:
  - Hoch, Tag, Innenstadt: ____ FPS
  - Hoch, Tag, neue Stadtteile (Südhöhe, Striesen, Bühlau, Fernsehturm): ____ FPS
  - Ultra, Tag: ____ FPS
  - Mittel, Nacht: ____ FPS
- [ ] Grafikstufe wechseln: Schatten und Effekte ändern sich sofort. Bei Niedrig und Mittel verschwinden sehr weit entfernte Häuser im Dunst, das ist Absicht.
- [ ] Tageszeit, Wetter und Lautstärke wirken.
- [ ] Lenkung: Realistisch, Normal (Standard) und Sportlich. Die Wahl wirkt sofort und ist nach einem Neustart noch da.

## 3. Grafik und Stadt

- [ ] Häuser, Dächer, Straßen mit Markierungen, Gehwege, Bäume, Laternen, Ampeln, Haltestellenschilder.
- [ ] Elbe mit Brücken, das Blaue Wunder, im Osten Bühlau, Gönnsdorf, Pappritz und der Fernsehturm.
- [ ] Straßenbahnen fahren und halten vor dem Bus an.
- [ ] Auffällige Grafikfehler notieren (flackernde Flächen, Löcher, schwebende Teile): ____

### 3b. Gelände (neu, Etappe 23)

- [ ] Die Stadt hat Berge und Täler: Elbufer tief, Loschwitz und Bühlau hoch, Südhöhe im Süden. Am Kartenrand geht das Gelände ohne Kante weiter.
- [ ] Häuser stehen auf dem Boden (keine schwebenden Häuser, keine im Boden versunkenen Erdgeschosse). Wo nicht: Ort notieren ____
- [ ] Straßen, Gehwege und Markierungen liegen sauber aufeinander, ohne Flackern und ohne Löcher, auch am Hang.
- [ ] Bergauf (zum Beispiel Körnerplatz → Bühlau, Linie 61 oder Rennen 7) wird der Bus spürbar langsamer, bergab schneller. Fühlt sich die Stärke richtig an? ____
- [ ] Am Hang anhalten (Gas los): Der Bus bleibt stehen und rollt nicht weg. Mit W fährt er wieder an.
- [ ] Über die Elbbrücken fahren (Augustusbrücke, Albertbrücke, Waldschlößchenbrücke, Blaues Wunder, Marienbrücke): Der Bus bleibt auf dem Deck, unter der Brücke ist Wasser oder Wiese.
- [ ] Unter einer Brücke durchfahren (zum Beispiel Terrassenufer unter der Albertbrücke oder Straßen unter Eisenbahnbrücken): Der Bus bleibt unten und springt nicht aufs Deck.
- [ ] Kamera hinter dem Bus bergab: Sie verschwindet nicht im Hang.
- [ ] Autos, Straßenbahnen, Fußgänger und Mitspieler im LAN folgen dem Gelände und schweben nicht.
- [ ] Bildrate mit Gelände (F3), auf Hoch und Mittel: ____ / ____ (das Gelände bringt etwa 60 % mehr Dreiecke).

## 4. Fahren, Nitro, Kamera

- [ ] W, S, A, D funktionieren. Im Stand dreht der Bus auf der Stelle.
- [ ] Lenkung „Normal“: Eine Kreuzung geht bei etwa 30 km/h ohne Ausholen. Welche Stufe fühlt sich am besten an? ____
- [ ] Shift: Nitro bis 150 km/h. Beim Zünden: „Wusch“, Kameraruck, weiterer Blick, blaue Flammen am Heck. Solange Nitro läuft: Tempostreifen, Unschärfe am Rand, Zischen.
- [ ] Extra-Turbo: bei etwa 20 km/h (gelbe Marke im Tacho) Shift drücken. „PERFEKT! EXTRA-TURBO“, Ton, längere Flammen, der Bus zieht deutlich stärker, der Tank sinkt 3 Sekunden lang nicht.
- [ ] Bei etwa 15 oder 25 km/h zünden: kein Extra-Turbo, Meldung „Zündung bei … km/h“.
- [ ] Effekte zu stark (Übelkeit, Kopfschmerzen) oder zu schwach? ____
- [ ] Bildrate mit und ohne Nitro (F3): ____ / ____ FPS.
- [ ] C wechselt die Kamera: hinter dem Bus, weit, Fahrerplatz. Die Kamera geht nicht durch Hauswände.
- [ ] Leertaste: Handbremse. H: Hupe. Nachts leuchten die Scheinwerfer die Straße an.

## 5. Geld, Haltestellen, Schaden, Werkstatt

- [ ] Freie Fahrt: Haltestelle anfahren (gelbe Säule), 2 s halten: Gong und „+150 €“ bzw. „+100 €“.
- [ ] Fahrgeld: etwa 1 € je 100 m.
- [ ] Unfall mit Auto oder Straßenbahn: Schaden in der Seitengrafik, Krachgeräusch.
- [ ] Fußgänger anfahren: -100 € (fällt mit Etappe 20 weg).
- [ ] T im Stand: Werkstatt. Alle Teile kaputt: Der Bus wird abgeschleppt.

## 6. Garage und Lackierungen

- [ ] Garage (Hauptmenü oder Werkstatt → Lackiererei): 20 Lackierungen in der Liste, nach Preis sortiert. Der Bus dreht sich in der Vorschau.
- [ ] Neu und in der Vorschau gut zu erkennen: Modellreihe Kompakt Rot, Mittelklasse Silber (C-Klasse-Stil), Business Blau, Oberklasse Schwarz, Gelände Oliv, Sport Mattgrau, Elektro Weiß (blaues Lichtband), dazu Tarnmuster, Flammen und Neon (Linien leuchten, auch nachts).
- [ ] Lackierung kaufen: Geld sinkt, der Bus im Spiel hat die neue Farbe. Zu teuer: Knopf gesperrt.
- [ ] Welche Lackierung gefällt nicht oder sieht falsch aus? ____
- [ ] Spiel beenden und neu starten: Geld, Lackierungen und Einstellungen sind noch da.
- [ ] Garage → oben „Auto (Limousine)“: Das Auto erscheint in der Vorschau, im Spiel sitzt du im Auto. Zurück auf „Stadtbus“ klappt auch.
- [ ] Im Auto: Beschleunigung, Bremse, Lenkung (alle 3 Stufen) und Nitro fühlen sich genauso an wie im Bus. Welche Unterschiede merkst du? ____
- [ ] Im Auto: Kamera (C) in allen drei Stellungen, Fahrerplatz ohne Fehler, Lackierungen sehen am Auto richtig aus.
- [ ] Im Auto: Haltestelle anfahren, Linie fahren (L), Rennen starten: alles geht wie im Bus.
- [ ] LAN: Ein Mitspieler im Auto wird bei den anderen als Auto gezeigt (und umgekehrt), auch nach dem Wechsel in der Garage.

## 7. Große Karte

- [ ] M öffnet die Karte. Mausrad zoomt, Ziehen verschiebt, Rechtsklick springt zum Bus.
- [ ] Ganz herausgezoomt passt die ganze Stadt von Löbtau bis zum Fernsehturm auf die Karte.
- [ ] Alle 9 Rennfelder sind mit Ziel beschriftet (zum Beispiel „Illegal → Straßburger Platz“), blau = organisiert, rot = illegal.

## 8. Buslinien

- [ ] L öffnet „Buslinie wählen“: 61, 63, 85 und 62 in beiden Richtungen, „Freie Fahrt“, „Zurück“. Alles passt auf den Bildschirm.
- [ ] Linie 63 Tharandter Straße → Körnerplatz: Start an der Tharandter Straße, Anzeige „63  Körnerplatz“, oben links der nächste Halt.
- [ ] Mini-Karte und große Karte zeigen den Linienweg. Am Halt 2 s halten: Gong, „+150 €  (Halt 2/39)“.
- [ ] Einen Halt auslassen und am nächsten halten: Zählt trotzdem.
- [ ] R setzt den Bus an den zuletzt bedienten Halt zurück.
- [ ] Ganze Linie: „Linie 63 geschafft! +500 € Bonus“, danach Gegenrichtung.
- [ ] Linie 61 ab Fernsehturm: Start am Fernsehturm, erster Halt Pappritz. Der Weg hinauf nach Bühlau passt.
- [ ] Der Linienweg führt nirgends durch Häuser oder über Wiesen. Stellen notieren: ____

## 9. Rennen allein (KI-Gegner)

- [ ] In irgendeinem Rennfeld anhalten (zum Beispiel Postplatz oder Körnerplatz). Am Ring steht Start, Ziel und Einsatz bzw. Preis.
- [ ] Nach etwa 8 s startet ein KI-Gegner. Beim Countdown steht ihr am selben Punkt mit derselben Richtung (Busse stecken ineinander, Geisterstart).
- [ ] Nach „LOS!“ kein Krach am Start. Ab etwa 14 m Abstand stoßt ihr wieder normal zusammen.
- [ ] Die Karte zeigt den Weg und das Ziel dieses Feldes. Im Ziel: Gewinn bzw. Hinweis.
- [ ] Nach dem Rennen im Ziel stehen bleiben: Es startet nicht aus Versehen gleich das nächste Rennen (15 Sekunden Sperre).
- [ ] Alle Felder einmal anfahren: Liegt eines an einer blöden Stelle (Kreuzung, zu eng)? ____
- [ ] Esc → „Rennen aufgeben“ beendet das Rennen.

## 10. LAN (mindestens 2 PCs, besser 4 oder mehr)

- [ ] Alle PCs haben dieselbe, neue EXE.
- [ ] Beide „Im LAN fahren“: Nach etwa 5 s steht oben „LAN: 2 Spieler“, jeder hat eine eigene Nummer.
- [ ] Windows-Firewall-Abfrage: „Zulassen“.
- [ ] Der andere Bus fährt flüssig, mit Namen, in seiner Lackierung (auch die neuen), mit Nitro-Flammen und Liniennummer.
- [ ] Enter: Chat. Tab: Spielerliste.
- [ ] Busse stoßen zusammen (außerhalb eines Rennens): Beide bekommen denselben Schaden.
- [ ] Ein PC beendet das Spiel: Der andere fährt weiter.

## 11. Rennen und Einladung im LAN

- [ ] Spieler A drückt I irgendwo in der Stadt: A wird ins nächste Rennfeld gesetzt, Meldung „Einladung an alle …“.
- [ ] Alle anderen hören einen Gong und sehen oben „A lädt zum Rennen ein: … J = annehmen (20 s)“.
- [ ] J drücken: Man steht sofort mit im Ring. Die Busse im Ring stecken ineinander und stoßen nicht zusammen.
- [ ] Nach 2 Sekunden Countdown bei allen gleichzeitig, alle am selben Startpunkt.
- [ ] Nach 20 Sekunden verschwindet die Einladung ohne Annehmen.
- [ ] Wer zuerst am Ziel ankommt, gewinnt (organisiert 1.000 €, illegal der Topf). Alle sehen das Ergebnis.
- [ ] I drücken, während man schon in einem Feld steht: Einladung genau für dieses Feld.
- [ ] Ein Teilnehmer beendet das Spiel mitten im Rennen: Das Rennen läuft weiter. Der Rennhost beendet das Spiel: Abbruch, alle bekommen ihren Einsatz zurück.

## 12. Klassenraum mit vielen PCs

- [ ] So viele PCs wie möglich (bis 12) gleichzeitig im LAN. Anzahl: ____
- [ ] Alle sehen sich, die Nummern sind verschieden (Tab).
- [ ] Einladung an alle, möglichst viele nehmen an: Rennen mit ____ Teilnehmern. Probleme? ____
- [ ] Bildrate mit vielen Spielern (F3): ____ FPS. Netzlast: ____ kB/s.
- [ ] Ein 13. PC bekommt die Meldung „Das LAN-Spiel ist voll“.

## Was bereits automatisch getestet ist

- Fahrmodell, Schaden, Nitro, Handbremse, Geld, Reparaturkosten, Lackierungskauf, Speicherstand (auch kaputte Datei): Werte wie in der Agenda, unverändert.
- Lenkung (`--test-lenkung`), Extra-Turbo (`--test-sweetspot`): Werte wie in der Agenda.
- Gelände (`--test-steigung`): Radeberger Landstraße mit 5,8 %: bergauf nach 20 s 51 km/h, bergab 95 km/h, Bus immer genau auf dem Boden, am Hang anhalten geht. Höchste Straßenbrücke (15 m über dem Tal): oben fahrend bleibt man auf dem Deck, von unten fährt man drunter durch. Alle anderen Tests danach unverändert, die Linien- und Rennzeiten der KI auch.
- Rennfelder (`--test-rennfelder`): Für alle 9 Felder gibt es einen Weg zum Ziel, die KI fährt ihn bis ins Ziel ab (2:11 bis 5:29 Minuten).
- LAN-Rennen mit 2 Bots am Postplatz: gleicher Startpunkt, Ziel Straßburger Platz, Sieger bekommt 400 €, kein Zusammenstoß im Ziel. KI-Rennen am Körnerplatz: Spieler und KI am selben Punkt.
- Einladung mit 3 Bots: A lädt ein (wird ins Feld am Postplatz gesetzt), B und C nehmen an, Rennen mit 3 Teilnehmern, Topf 600 €.
- Buslinien (`--test-linien`): Die KI fährt alle 8 Richtungen komplett ab. Alle Linienwege liegen auf Straßen der Karte.
- Lackierungen: Screenshot aller 20 Lackierungen nebeneinander, Nahaufnahmen der neuen.
- 12 Bots gleichzeitig im LAN (noch mit der kleinen Karte gemessen): etwa 23 kB/s je Spieler.

## Noch nicht gebaut

- Aufträge als Einnahmequelle, Schaltung im Fahrmodell, Fahrplan für die Linien
- Geparkte Autos, Innenraum des Busses (außer Fahrerplatz), freie Kamera (Etappe 19), einstellbarer Verkehr (Etappe 20), Tunnel
