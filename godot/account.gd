extends RefCounted
## Speicherstand (Etappe 7): Das Konto liegt als JSON-Datei auf dem eigenen PC (user://konto.json).
## Unter Windows: %APPDATA%\Godot\app_userdata\Bus Simulator Dresden\konto.json
## Gespeichert wird beim Kauf, nach Rennen, alle 20 Sekunden und beim Beenden.

const ECON = preload("res://economy.gd")
const VERSION := 1

static var path := "user://konto.json"


static func fresh(default_name: String) -> Dictionary:
	return {
		"version": VERSION,
		"name": default_name,
		"money": ECON.START_MONEY,
		"skins": ["dresden"],
		"skin": "dresden",
		"stats": {"stops": 0, "races": 0, "wins": 0, "km": 0.0, "earned": 0.0},
		"settings": {"quality": 2, "time": 0, "weather": 0, "volume": 0.8, "cam": 0, "steer": 1},
	}


static func load_account(default_name: String) -> Dictionary:
	var acc := fresh(default_name)
	if not FileAccess.file_exists(path):
		return acc
	var txt := FileAccess.get_file_as_string(path)
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		push_warning("Konto beschädigt, neues Konto angelegt")
		return acc
	# Bekannte Felder übernehmen, fehlende mit Standardwerten auffüllen
	for k in acc:
		if d.has(k):
			if typeof(acc[k]) == TYPE_DICTIONARY and typeof(d[k]) == TYPE_DICTIONARY:
				for k2 in acc[k]:
					if d[k].has(k2):
						acc[k][k2] = d[k][k2]
			else:
				acc[k] = d[k]
	acc["money"] = maxf(0.0, float(acc["money"]))
	if not (acc["skins"] is Array) or acc["skins"].is_empty():
		acc["skins"] = ["dresden"]
	if not acc["skins"].has("dresden"):
		acc["skins"].append("dresden")
	if not acc["skins"].has(acc["skin"]):
		acc["skin"] = "dresden"
	return acc


static func save_account(acc: Dictionary) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Konto konnte nicht gespeichert werden")
		return false
	f.store_string(JSON.stringify(acc, "  "))
	f.close()
	# Erst schreiben, dann umbenennen: so bleibt bei einem Absturz die alte Datei heil
	var dir := DirAccess.open("user://")
	if dir:
		if dir.file_exists(path.get_file()):
			dir.remove(path.get_file())
		dir.rename((path + ".tmp").get_file(), path.get_file())
	return true
