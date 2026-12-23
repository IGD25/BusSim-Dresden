# Baukasten: Daten und Entwürfe

Stand 21.12.2026. Diese Kopie ist unabhängig von Google und liegt komplett im Repository. **Ab jetzt gilt diese Kopie**; das Google Sheet wird nicht automatisch nachgezogen und auch nicht von hier gelesen.

Alle Werte sind Vorschläge. Seit Version 38 ist der Baukasten im Spiel. Dort gelten die Zahlen in `godot/models.gd` (Fahrzeuge) und `godot/tuning.gd` (Teile), die aus diesen Tabellen stammen. Wer hier etwas ändert, muss es dort nachtragen.

## Tabellen

CSV mit Semikolon und UTF-8. Öffnet in Excel oder LibreOffice, GitHub zeigt sie als Text oder Tabelle.

| Datei | Inhalt |
|---|---|
| [Fahrzeuge.csv](Fahrzeuge.csv) | Alle Modelle mit Gruppe, Klasse, Rennklasse, 14 Werten, Plätzen, Preis, Stärken und Schwächen |
| [Teilekatalog.csv](Teilekatalog.csv) | Ausführlicher Teilekatalog: Platz, Teil, Sitz im Fahrzeug, Vor- und Nachteil, Gewicht, Preis, Wirkung |
| [Teile.csv](Teile.csv) | Erste, kurze Teileliste (vom Teilekatalog abgelöst) |
| [Umbau.csv](Umbau.csv) | Umbau-Regeln, Preisanteile je Platz, Beispiel Busmotor in der Limousine, Freiheits-Grundsätze |
| [Balance.csv](Balance.csv) | Geld auf der Linie, Leistungsindex und Rennklassen |
| [Karosserie.csv](Karosserie.csv) | Karosserie-Baukasten (nur Aussehen) |
| [Skins.csv](Skins.csv) | Skin-Stufen Grundskins, Gold, Diamant, Meister |
| [Etappen.csv](Etappen.csv) | Erste Etappenliste (maßgeblich ist die Agenda) |

## Formeln (in CSV stehen nur die Ergebnisse)

- **Leistungsindex** = 30 % Beschleunigung + 25 % Höchstgeschwindigkeit + 20 % Handling + 15 % Bremsen + 10 % Grip bei Nässe, gerundet.
- **Rennklasse:** D ab 0, C ab 40, B ab 50, A ab 65, S ab 75.
- **Geld je Halt:** 20 € Grundgeld + 8 € je Fahrgast; höchstens so viele Fahrgäste wie Plätze. Noch nicht im Spiel, dort gelten weiter 100 € je Halt und 2 € je Fahrgast.
- **Einzelteile:** zusammen 125 % vom Preis des ganzen Modells. Im Spiel gelten die festen Preise aus dem Teilekatalog.
- **Reichweite (km)** = Tank / Verbrauch je 100 km × 100.

## Hinweis

„Rennwagen F1?“ in Fahrzeuge.csv ist ein geschützter Name. Im Spiel heißt er „Formelwagen“ (Vorschlag).

## Menü-Entwurf

Skizzen, die den Aufbau zeigen. Im Spiel steht an der Stelle der Zeichnung das echte 3D-Modell.

### 1. Klasse und Modell wählen

![Klasse und Modell](menue/1_Klasse_und_Modell.png)

### 2. Werkstatt

![Werkstatt](menue/2_Werkstatt.png)

### 3. Teil wählen

![Teil wählen](menue/3_Teil_waehlen.png)
