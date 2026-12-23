extends RefCounted
## Bestenlisten (Etappe 28 und 30): Rennen je Feld und Linien je Richtung.
## Datei: bestenliste.dat neben dem Spielstand (H:\BusSim), geschützt wie spielstand.dat.
## Im LAN schickt jeder seine neuen Einträge an alle (Nachricht RECORD), jeder PC speichert eine Kopie.
## Eintrag: {"t": Sekunden, "name": Fahrer, "veh": Fahrzeug, "date": "21.12.2026", "score": Punkte, "safe": 0..100}
## Rennen haben je Feld und Leistungsklasse eine eigene Liste ("F4/C", Etappe 39), die Freie Werkstatt ihre eigene ("F4/C frei").
## Rennen werden nach Zeit sortiert, Linien nach Punkten (Zeit und Sicherheit, siehe line_score).

const Account = preload("res://account.gd")
const FILE := "bestenliste.dat"
const KEEP := 10               # Einträge je Liste

static var data: Dictionary = {"race": {}, "line": {}}
static var loaded := false
static var file_override := ""   # nur für Tests


static func _file() -> String:
	return file_override if file_override != "" else Account.folder().path_join(FILE)


static func load_all() -> void:
	loaded = true
	data = {"race": {}, "line": {}}
	var r: Dictionary = Account.load_blob(_file())
	if r["ok"]:
		var d: Dictionary = r["data"]
		for cat in ["race", "line"]:
			if d.has(cat) and d[cat] is Dictionary:
				data[cat] = d[cat]
		# Einträge vor Etappe 39: Alle Fahrzeuge fuhren wie der Stadtbus, das ist Klasse C
		for key in data["race"].keys():
			if not str(key).contains("/"):
				if not data["race"].has(str(key) + "/C"):
					data["race"][str(key) + "/C"] = data["race"][key]
				data["race"].erase(key)
	elif r["bad"]:
		Account.notice = "Bestenliste war verändert oder kaputt und wurde geleert."
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_file()))


static func save() -> bool:
	return Account.save_blob(_file(), data)


static func _ensure() -> void:
	if not loaded:
		load_all()


## Punkte für eine Linienfahrt: schneller und sicherer = mehr. Sollzeit: 1 min je km (Vorschlag).
static func line_score(secs: float, km: float, safe: float) -> int:
	var ref: float = maxf(60.0, km * 60.0)
	var speed_pts: float = clampf(ref / maxf(secs, 1.0), 0.0, 2.0) * 500.0
	return int(round(speed_pts + clampf(safe, 0.0, 100.0) * 5.0))


static func _better(cat: String, a: Dictionary, b: Dictionary) -> bool:
	if cat == "line":
		return int(a.get("score", 0)) > int(b.get("score", 0))
	return float(a["t"]) < float(b["t"])


## Eintrag hinzufügen. Gibt den Platz zurück (1 = Bestwert), 0 wenn er nicht in die Liste kommt.
## Gleicher Fahrer: nur sein bester Eintrag bleibt.
static func add(cat: String, key: String, e: Dictionary, do_save := true) -> int:
	_ensure()
	var lists: Dictionary = data[cat]
	var lst: Array = lists.get(key, [])
	for i in range(lst.size()):
		var o: Dictionary = lst[i]
		if str(o["name"]) == str(e["name"]):
			if not _better(cat, e, o):
				return 0
			lst.remove_at(i)
			break
	lst.append(e)
	lst.sort_custom(func(x, y): return _better(cat, x, y))
	if lst.size() > KEEP:
		lst.resize(KEEP)
	lists[key] = lst
	var rank: int = lst.find(e) + 1
	if do_save:
		save()
	return rank


static func top(cat: String, key: String) -> Array:
	_ensure()
	return data[cat].get(key, [])


static func best_text(cat: String, key: String) -> String:
	var lst: Array = top(cat, key)
	if lst.is_empty():
		return ""
	var b: Dictionary = lst[0]
	return "%s (%s)" % [fmt_time(float(b["t"])), str(b["name"])]


static func fmt_time(s: float) -> String:
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


static func today() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%02d.%02d.%04d" % [int(d["day"]), int(d["month"]), int(d["year"])]


static func top_keys(cat: String) -> Array:
	_ensure()
	var k: Array = data[cat].keys()
	k.sort()
	return k
