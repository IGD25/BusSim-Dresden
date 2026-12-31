# Bus-Simulator Dresden · Testliste

Stand 30.12.2026 · Version 41 für Windows x64.

Die neue Spielwelt wurde mit Grafik unter macOS und mit zwei lokalen LAN-Clients geprüft. Die folgenden Punkte sind für den Praxistest unter Windows und im Schulnetz gedacht.

## Neu nach Version 41: Detailreiche Karte (noch nicht in der EXE)

- [ ] M drücken und nah heranzoomen. Stehen die Straßennamen an den richtigen Straßen und sind sie lesbar?
- [ ] Sind Kopfsteinpflaster (pink) und Betonpflaster (gelb) dort eingefärbt, wo es beim Fahren rumpelt?
- [ ] Sind die Tankstellen und Ladesäulen für das eigene Fahrzeug groß und die anderen klein und blass zu sehen?
- [ ] Karte ziehen und zoomen. Bleibt das flüssig?

## Neu in Version 40: Aussteigen und Garage

- [ ] In freier Fahrt am Altmarkt anhalten, G drücken und mit WASD zum nächsten weißen Punkt gehen. Mit Shift rennen, mit Q/E oder gedrückter rechter Maustaste umsehen. Bleibt der Bus stehen?
- [ ] Neben einem parkenden Wagen G drücken. Der Parkplatz ist leer und auf der Minikarte erscheint der Weg zur Werkstatt. Mit R abbrechen. Stimmen Tank, Schäden und Umbauten des eigenen Fahrzeugs?
- [ ] Einen anderen Wagen klauen. Mit M die acht Werkstätten ansehen, ein anderes W wählen und mit V die nächste Werkstatt suchen. Ist die Strecke bis zum Ziel sichtbar?
- [ ] Vor der Werkstatt im Stand T drücken, das Auto eingelagert lassen und das Spiel neu starten. Ist der Wagen in der Garage?
- [ ] Teileliste prüfen, „Auto zerlegen“ bestätigen und ein passendes Teil in das eigene Fahrzeug einbauen. Ist der Wagen weg, das Geld unverändert und der Umbau nach dem Neustart noch da?
- [ ] Ein bisher fehlendes Modell als Serienwagen übernehmen, umbauen und fahren. Sind die eigenen anderen Fahrzeuge unverändert?
- [ ] Zu zweit im LAN aussteigen. Sieht der andere die Person und nach dem Klauen den leeren Parkplatz? Können beide denselben Wagen nehmen?

Der automatische Test läuft im Projektstamm mit `godot --headless --fixed-fps 60 --path godot -- --test-freilauf`.

## Neu in Version 41: Straßen

- [ ] Königsbrücker Straße oder Augsburger Straße: Kopfsteinpflaster ist zu sehen. Sieht es nah und aus der Ferne gut aus, flimmert es beim Fahren? ____
- [ ] Mit 50 km/h darüber: Es rumpelt und klappert, der Komfort sinkt. Mit 25 km/h bleibt er stehen. Zu stark oder zu schwach? ____
- [ ] Bei Regen auf Kopfsteinpflaster eine Kurve fahren: Es rutscht deutlich mehr als auf Asphalt.
- [ ] Bekannte Straßen vergleichen: Stimmt die Breite ungefähr? Wo nicht: ____
- [ ] Kommen Bus und Gegenverkehr in schmalen Straßen aneinander vorbei? Wo nicht: ____
- [ ] Übergänge zwischen Asphalt und Pflaster: Gibt es Löcher oder Flackern im Boden? Wo: ____

## Neu in Version 38: Baukasten

**Alter Spielstand**

- [ ] Geld, vier Fahrzeuge, Tuning-Teile und Lackierungen sind nach dem Start noch da. Alte Rennzeiten stehen in der Bestenliste unter Klasse C.

**Hauptmenü und Fahrzeuge**

- [ ] Dein Fahrzeug dreht sich im Hauptmenü. Ladezeit bis dahin: ____ s. Läuft das Bild flüssig? ____
- [ ] Fahrzeuge: Bus und PKW, Klassen links, Modelle unten. Alle 35 einmal ansehen. Welche Form sieht falsch oder langweilig aus? ____
- [ ] Mit der Maus drehen und zoomen. Ein Modell kaufen und fahren.

**Werkstatt**

- [ ] Jede Seite (Antrieb, Fahren, Karosserie, Innen, Lack) öffnen. Zeigen die Linien auf die richtige Stelle?
- [ ] Limousine: Busdiesel anklicken. Steht der Hinweis „kopflastig“ da, und wird er kostenlos eingebaut, weil du den Stadtbus besitzt?
- [ ] Probefahrt mit einem Teil, das du nicht hast. Mit T zurück: Geld und Umbau sind wie vorher.
- [ ] Drei Teile auf verschiedenen Seiten „Vormerken“. Unten steht „Geplant: 3 Teile“ mit dem Gesamtpreis, das Fahrzeug zeigt alle drei.
- [ ] Geplant öffnen, „Probefahrt mit allen Teilen“, mit T zurück: Die Liste ist noch da. Spiel beenden und neu starten: immer noch da.
- [ ] „Alles kaufen und einbauen“: Der Gesamtpreis wird abgezogen, alle Teile sind drin. Mit zu wenig Geld ist der Knopf gesperrt.
- [ ] Umbau als Bauplan speichern, zurück auf Serie, Bauplan laden. Code an einen Mitschüler geben, er übernimmt ihn. Was ihm fehlt, steht bei ihm unter „Geplant“.
- [ ] Teil kaufen und zurückgeben: Das Geld ist wieder da.
- [ ] Freie Werkstatt an und wieder aus: Eigenes Geld und Fahrzeug sind unverändert.
- [ ] Fühlen sich die Fahrzeuge wirklich verschieden an? Welches ist zu stark, welches zu schwach? ____

**Kraftstoff**

- [ ] Der Tank sinkt beim Fahren. An einer Tankstelle (orange auf der Karte) anhalten und F drücken. Mit Elektro-Motor an einer Ladesäule (grün).
- [ ] Muss man zu oft oder zu selten tanken? Sind Tankstellen gut zu finden? ____
- [ ] Tank leer fahren: höchstens 15 km/h.
- [ ] Stehen Säulen an unmöglichen Stellen (im Haus, auf dem Gehweg)? Wo: ____

**Klassen und Skins**

- [ ] LAN, organisiertes Rennfeld: Zwei Fahrzeuge gleicher Klasse starten gegeneinander. Bei verschiedenen Klassen steht dort, wer nicht passt.
- [ ] Sind die Rennen in einer Klasse ausgeglichen? Welches Modell gewinnt immer? ____
- [ ] Bestenliste (B): eine Liste je Klasse.
- [ ] Lackierung kaufen: Sie gilt nur für dieses Modell. Gold und Diamant kann man ansehen, aber nicht kaufen.
- [ ] Eine Linie ohne Fehler fahren: Meldung „Perfekte Linie! 1 von 5 für Diamant“.
- [ ] LAN: Mitspieler sehen Modell, Karosserie, Anbauteile und Klasse.

## Innenraum und Lenkung

- In der Werkstatt nacheinander Stadtbus, Limousine, Kleinwagen und Gelenkbus auswählen. Aus der ersten Außenansicht zweimal C drücken und über Q/E oder mit der rechten Maustaste umsehen. Beim Wechsel zurück dürfen keine Innenraumteile vor der Außenkamera stehen.
- A oder Pfeil links bewegt die Markierung gegen den Uhrzeigersinn, D oder Pfeil rechts im Uhrzeigersinn. Vorwärts und rückwärts fahren und beide Tasten loslassen. Die Markierung muss mit den Vorderrädern in die Mitte zurückkehren.
- Bei Stillstand, Vorwärts- und Rückwärtsfahrt auf N, D und R achten. Tempo, Nitro und Ziel kontrollieren. Regen einstellen und danach wieder ausschalten. Die Wischer sollen ihren Durchlauf beenden und in Ruheposition bleiben.
- Automatischer Test mit Godot aus dem Projektstamm über `godot --headless --fixed-fps 60 --path godot --script "$PWD/tools/cockpit_check.gd" -- --start --bench=5000 --lite`. Die Sichtprobe in GitHub Actions rendert zusätzlich Innen- und Außenansichten. Die EXE wird auf zwei Windows-Runnern ohne Grafikfenster geprüft.

## Version 32

Stand 21.12.2026 · Version 32 für Windows x64.

## Straßenleben und Leistung

- [ ] Vom Altmarkt die Wilsdruffer Straße entlangfahren. Blumenkästen, Fahrräder und Banner stehen außerhalb der Fahrbahn. Die Ampeln sind auch nach einem Ortswechsel in der Nähe sichtbar.
- [ ] Am Altmarkt die Kamera drehen. Die Marktdächer und Sonnenschirme haben wechselnde Farben, das Licht wird abends warm.
- [ ] Bei Regen mit eingeschalteten Fußgängern eine Haltestelle anfahren. Draußen tragen Fußgänger Schirme. Beim Einsteigen verlassen Wartende ihre Plätze, sofern der Bus noch Platz hat.
- [ ] Fußgänger auf null stellen, dann wieder aktivieren. Grafik von Niedrig auf Hoch und zurück wechseln. Prüfen, ob Details auch ohne Neustart angepasst werden.
- [ ] Mit F3 die gleiche Strecke wie in v31 bei identischer Auflösung, Verkehrsdichte, Tageszeit und Grafikstufe vergleichen. Bildrate und längste Aussetzer erfassen. Bei Nacht und Regen wiederholen.

## Bisherige Tests

Vor dem ersten Start bei Bedarf die bisherige `konto.json` sichern.

Haken setzen, was klappt. Bei Abweichung kurz notieren: was du gemacht hast, was passiert ist, was du erwartet hast. Fehlermeldungen bitte abfotografieren oder kopieren.

## Gewicht (Etappe 34)

- [ ] Werkstatt: rechts stehen Gewicht, Anteil vorn und ein Hinweis, die Teile zeigen ihre kg.
- [ ] Der Stadtbus ab Werk fährt sich genau wie vorher.
- [ ] Mit Motor 3, großem Nitro-Tank und Rennflügel: Ist das Fahrzeug spürbar schwerer, aber noch klar schneller als Serie? ____
- [ ] LAN: Kleinwagen und Bus stoßen zusammen. Der Kleinwagen nimmt mehr Schaden. Fair oder zu viel? ____

## Neu: Nitro zum Einsammeln

- [ ] Spielstart: Der Nitro-Tank ist zu einem Drittel voll und füllt sich beim Fahren nicht.
- [ ] Blaue Flaschen liegen auf der Straße, auch auf der kleinen und großen Karte als Punkte. Drüberfahren: Meldung, +25 %.
- [ ] Findet man oft genug eine Flasche (je 300 m Feld eine)? Zu viele, zu wenige? ____
- [ ] Liegen Flaschen an Stellen, wo man nicht hinkommt (in Wänden, unter Brücken, auf Gehwegen)? Wo: ____
- [ ] Sind sie bei Nacht und Regen gut zu sehen?
- [ ] Rennen: Alle starten mit einem Drittel, Flaschen liegen an der Strecke. Holt der Führende alle und ist das unfair? ____
- [ ] LAN: Sammelt einer eine Flasche ein, ist sie bei allen weg und nur er bekommt Nitro.

## 1. Start und Menü

- [ ] Das ZIP entpacken, dann die EXE starten (nicht direkt aus dem ZIP-Fenster).
- [ ] Mehrmals mit Motorgeräusch bei trockenem Wetter und Regen starten und über das Menü oder das Fenster schließen. Der Prozess soll ohne Fehlermeldung enden.
- [ ] Windows-Warnung „geschützt“: „Weitere Informationen“, dann „Trotzdem ausführen“.
- [ ] Hauptmenü erscheint: Name, Allein fahren, Mit anderen, Fahrzeuge, Werkstatt, Bestenlisten, Einstellungen, Anleitung, Beenden.
- [ ] Den Namen ändern, Spiel beenden, neu starten: Der Name ist noch da.
- [ ] Anleitung lässt sich scrollen. Sie erklärt Buslinien, Extra-Turbo, Rennfelder und Einladung (I/J).
- [ ] Ladezeit bis zum Menü notieren: ____ Sekunden.
- [ ] Nach dem ersten Start gibt es den Ordner `H:\BusSim` mit `spielstand.dat`. Einstellungen zeigen „Spielstand: H:\BusSim\spielstand.dat“. Geld verdienen, beenden, neu starten: Das Geld ist noch da.
- [ ] `spielstand.dat` mit dem Editor öffnen, etwas ändern, speichern, Spiel starten: Meldung „Spielstand war verändert“, neues Konto mit 500 €, daneben liegt `konto_ungueltig.dat`.
- [ ] Im Rennfeld allein: Es startet keine KI von selbst. K drücken: Rennen gegen die KI startet.
- [ ] Nach einem Rennen: Meldung mit Platz in der Bestenliste. B zeigt die Bestenlisten. Im Ring steht die Bestzeit.
- [ ] Eigenes Rennen: M, dann N, Start und Ziel anklicken. Grüner Ring erscheint. Dort anhalten, I drücken: Die anderen bekommen die Einladung und den Ring, J bringt sie hin. Rennen startet, kein Geld.
- [ ] LAN: Nach einem Rennen stehen die Zeiten auch auf den anderen PCs in der Bestenliste (B).
- [ ] Komfort: oben im HUD. Handbremse oder scharfe Kurve: Komfort fällt. Ruhig fahren: steigt wieder. Am Halt: Meldung mit Aus- und Einsteigern und Komfort, Bonus passt dazu.
- [ ] Linie bis zum Ende fahren: Meldung „Linienwertung … Punkte“, Eintrag unter B.
- [ ] Gelenkbus fahren. Er knickt in Kurven am Gelenk. Sieht das gut aus? ____
- [ ] O drücken: Auftrag vom BSZ ET. Lila Ziel auf der Karte, oben Zeit. Abholen (2 s halten), hinbringen: Geld und Meldung. Zu spät: halbe Bezahlung. Passen Ziele und Zeit? ____
- [ ] LAN, zwei PCs auf derselben Linie mit etwas Abstand: Am Halt „Takt mit … +30 €“.
- [ ] LAN: Ein Spieler fährt seinen Motor kaputt (rote Motoranzeige). Der andere fährt hin und drückt Z: „abgeschleppt“, der Motor läuft wieder, der Helfer bekommt 100 €.
- [ ] Wer schon mit einer älteren EXE gespielt hat: Geld und Lackierungen sind nach dem Start mit der neuen EXE noch da (aus dem alten Ort übernommen).

## 2. Einstellungen und Leistung

- [ ] F3 zeigt die Bildrate. Werte notieren:
  - Hoch, Tag, Innenstadt: ____ FPS
  - Hoch, Tag, neue Stadtteile (Südhöhe, Striesen, Bühlau, Fernsehturm): ____ FPS
  - Ultra, Tag: ____ FPS
  - Maximal, Tag: ____ FPS / Maximal, Nacht: ____ FPS (nur auf starken PCs, z. B. RTX 4060)
  - Mittel, Nacht: ____ FPS
- [ ] Maximal gegen Hoch vergleichen: Sieht Maximal sichtbar besser aus (Licht in Schattenseiten, Schatten weit hinten, schärfere Kanten)? Ruckelt es? ____
- [ ] Grafikstufe wechseln: Schatten und Effekte ändern sich sofort. Bei Niedrig und Mittel verschwinden sehr weit entfernte Häuser im Dunst, das ist Absicht.
- [ ] Tageszeit, Wetter und Lautstärke wirken.
- [ ] Lenkung: Realistisch, Normal (Standard) und Sportlich. Die Wahl wirkt sofort und ist nach einem Neustart noch da.

### Verkehr in deiner Nähe

- [ ] KI-Autos auf 0, Fußgänger auf 73 stellen und übernehmen. F3 zeigt die Werte an. Straßenbahnen fahren weiter.
- [ ] Im Pausenmenü „Voll“ auswählen und mit Esc bestätigen. Die Pause bleibt offen. Beim Weiterfahren sind je 300 aktiv. Auch „Ruhig“ (40) und „Standard“ (120) ausprobieren.
- [ ] Bei gleicher Grafikstufe am selben Ort mit F3 messen. Ruhig ____ FPS, Standard ____ FPS, Voll ____ FPS.
- [ ] Beide Regler auf 0 stellen. Keine KI-Autos, Fußgänger oder roten Kreise mehr. Nach dem Neustart bleiben die Werte erhalten. Fahrzeug und Kameraabstand ebenfalls prüfen.
- [ ] Eine Linie am anderen Ende der Stadt starten und mehrere Halte fahren. Autos und Fußgänger sind in der Nähe. Bei Kurven auf Sprünge achten.
- [ ] An einem Zebrastreifen auf querende Fußgänger und bremsende Autos achten. Auf Brücken lösen Fahrzeuge darunter keinen Treffer aus.
- [ ] Im LAN unterschiedliche Dichten an zwei PCs einstellen. Die Werte bleiben lokal, Mitspieler bleiben sichtbar.

## 3. Grafik und Stadt

- [ ] Dieselbe Straße in beiden Versionen bei Tag und am Abend abfahren. Türen, Schaufenster und Markisen sitzen an den Fassaden. Die Türen sind rein optisch.
- [ ] An einer Wohnstraße die Giebel und Dachfirste prüfen. Auf offene Dächer und abgeschnittene Fenster achten.
- [ ] Auf dem Mac die ZIP entpacken und die App in Programme kopieren. Auf Apple Silicon den Start, das Speichern und die Bildrate mit F3 prüfen.
- [ ] Beim Stadtbau `python3 tools/osm/test_architecture.py` und nach dem Bau `python3 tools/osm/check_facades.py` ausführen. Die zweite Prüfung gibt die Anzahl der Bauteile aus und schreibt Kamerapositionen in `kameras.txt`.

- [ ] Am selben Ort Tag, Abend und Nacht vergleichen. Bei Regen sollen weder die Sonnenscheibe noch Sterne durch die dichte Wolkendecke scheinen.
- [ ] An einer Häuserzeile vorbeifahren. Sprossen, Rollos und Licht in den Fenstern bleiben an der Fassade. Auf flimmernde Kanten in der Ferne achten.
- [ ] Nachts im Regen über einen Zebrastreifen fahren. Bus und Bordsteine bleiben auch zwischen den Laternen sichtbar. Die Streifen sind erkennbar, Reflexe liegen auf dem nassen Asphalt. Zurück auf „Klar“ wechseln und prüfen, ob der Nässeeffekt verschwindet.
- [ ] Bei derselben Kameraposition auf „Hoch“ die Bildrate mit F3 vergleichen. Trocken ____ FPS, Regen ____ FPS. Auf „Ultra“ zusätzlich die Fernsicht und Spiegelungen prüfen.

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
- [ ] Freie Kamera (neu, Version 24, braucht eine neue EXE): Rechte Maustaste halten und die Maus bewegen. Hinter dem Bus kreist die Kamera um den Bus, auch einmal ganz herum. Loslassen: Sie dreht in etwa 1 s sanft zurück hinter den Bus.
- [ ] Im Fahrerplatz (C) mit der rechten Maustaste den Kopf drehen (bis etwa 120° zur Seite), nach oben und unten schauen. Loslassen: Blick wieder nach vorn.
- [ ] Mausrad: Kamera näher oder weiter weg (hinter dem Bus und weit). Nach einem Neustart ist der Abstand noch so eingestellt.
- [ ] Q / E halten: Blick nach links / rechts. Loslassen: zurück nach vorn.
- [ ] Beim Umschauen verschwindet der Mauszeiger und ist nach dem Loslassen wieder da, auch nach Alt+Tab. Maus zu schnell, zu langsam oder richtig? ____
- [ ] Im Chat (Enter) Q und E tippen: Die Kamera dreht sich dabei nicht.
- [ ] Leertaste: Handbremse. H: Hupe. Nachts leuchten die Scheinwerfer die Straße an.
- [ ] Driften: bei 50 bis 70 km/h lenken und Leertaste halten: Heck bricht aus. Loslassen: fängt sich. Bei Regen rutscht es früher und dreht weniger. Fühlt sich der Drift gut an? Zu stark oder zu schwach? ____

## 5. Geld, Haltestellen, Schaden, Werkstatt

- [ ] Freie Fahrt: Haltestelle anfahren (gelbe Säule), 2 s halten: Gong und „+150 €“ bzw. „+100 €“.
- [ ] Fahrgeld: etwa 1 € je 100 m.
- [ ] Unfall mit Auto oder Straßenbahn: Schaden in der Seitengrafik, Krachgeräusch.
- [ ] Bei Fußgängerkontakt in Fahrt kippt die Person einmal um. Der rote Kreis verschwindet nach etwa 150 m Abstand. Geld und Haltestellenbonus bleiben erhalten. Im Stand löst das Fahrzeug keinen Sturz aus.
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

- [ ] L öffnet „Buslinie wählen“: 61, 63, 85, 62 und 66 in beiden Richtungen, „Freie Fahrt“, „Zurück“. Alles passt auf den Bildschirm.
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

- `--test-verkehr` prüft Regler und Speicherung, Pause, Abstände und Übergänge, Treffer auf verschiedenen Höhen, Sturz, Bonus, Wiederverwendung und Linienwechsel. Mit `--lite` bleiben der Straßengraph verfügbar und die Verkehrslisten leer.
- Fahrmodell, Schaden, Nitro, Handbremse, Geld, Reparaturkosten, Lackierungskauf, Speicherstand (auch kaputte Datei): Werte wie in der Agenda, unverändert.
- Speicherort (`--test-konto`): Ordner wird angelegt, altes Konto wird übernommen, Speichern und Laden im neuen Ordner. Nur unter Linux mit einem Ersatzordner geprüft, nicht mit einem echten Laufwerk H:.
- Lenkung (`--test-lenkung`), Extra-Turbo (`--test-sweetspot`): Werte wie in der Agenda.
- Freie Kamera (`--test-kamera`, mit nachgeahmter Maus und Tastatur): Umschauen, Zurückdrehen, Mausrad, Q, Fahrerplatz mit Grenze 120°, keine Wirkung im Pausenmenü. Werte in der Agenda (Etappe 19). Echte Maus und Bildschirm sind noch nicht getestet.
- Gelände (`--test-steigung`): Radeberger Landstraße mit 5,8 %: bergauf nach 20 s 51 km/h, bergab 95 km/h, Bus immer genau auf dem Boden, am Hang anhalten geht. Höchste Straßenbrücke (15 m über dem Tal): oben fahrend bleibt man auf dem Deck, von unten fährt man drunter durch. Alle anderen Tests danach unverändert, die Linien- und Rennzeiten der KI auch.
- Rennfelder (`--test-rennfelder`): Für alle 9 Felder gibt es einen Weg zum Ziel, die KI fährt ihn bis ins Ziel ab (2:11 bis 5:29 Minuten).
- LAN-Rennen mit 2 Bots am Postplatz: gleicher Startpunkt, Ziel Straßburger Platz, Sieger bekommt 400 €, kein Zusammenstoß im Ziel. KI-Rennen am Körnerplatz: Spieler und KI am selben Punkt.
- Einladung mit 3 Bots: A lädt ein (wird ins Feld am Postplatz gesetzt), B und C nehmen an, Rennen mit 3 Teilnehmern, Topf 600 €.
- Buslinien (`--test-linien`): Die KI fährt alle 8 Richtungen komplett ab. Alle Linienwege liegen auf Straßen der Karte.
- Lackierungen: Screenshot aller 20 Lackierungen nebeneinander, Nahaufnahmen der neuen.
- 12 Bots gleichzeitig im LAN (noch mit der kleinen Karte gemessen): etwa 23 kB/s je Spieler.

## Noch nicht gebaut

- Aufträge als Einnahmequelle, Schaltung im Fahrmodell, Fahrplan für die Linien
- Geparkte Autos, Innenraum des Busses (außer Fahrerplatz), Tunnel
