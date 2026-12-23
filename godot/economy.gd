extends RefCounted
## Alle Geldwerte an einer Stelle (Etappe 5, 11, 12). Werte sind Vorschläge und lassen sich hier ändern.

const START_MONEY := 500.0        # Startgeld für ein neues Konto
const STOP_PAY := 100.0           # Haltestelle angefahren
const TAKT_BONUS := 30.0         # Etappe 33: Halt bedient, während ein Mitspieler auf derselben Linie im Takt fährt
const TOW_PAY := 100.0           # Etappe 33: Mitspieler abgeschleppt (Helfer bekommt das)
const FARE := 2.0                # Etappe 29: je einsteigendem Fahrgast
const STOP_BONUS := 50.0          # Bonus, wenn seit der letzten Haltestelle kein Unfall war
const LINE_BONUS := 500.0         # Linie bis zur Endhaltestelle gefahren
const PER_METER := 0.01           # Fahrgeld: 1 € je 100 m
const REPAIR_PER_PERCENT := 1.5   # Reparatur: € je Prozent Schaden

const RACE_PRIZE := 1000.0        # Organisiertes Rennen: fester Preis für den Sieger
const RACE_STAKE := 200.0         # Illegales Rennen: Einsatz je Teilnehmer, der Sieger bekommt den Topf
const AI_RACE_PRIZE := 300.0      # Organisiertes Rennen gegen die KI (allein): kleinerer Preis
const LITER := 1.70               # Etappe 36: € je Liter
const KWH := 0.55                 # € je kWh an der Ladesäule
