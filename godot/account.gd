extends RefCounted
## Speicherstand (Etappe 7): Das Konto liegt als JSON-Datei konto.json.
## Ort: fest H:\BusSim\konto.json (der Ordner wird bei Bedarf angelegt). Gibt es kein Laufwerk H:
## oder lässt es sich nicht beschreiben, bleibt das Konto am alten Ort user://konto.json
## (Windows: %APPDATA%\Godot\app_userdata\Bus Simulator Dresden\konto.json).
## Ein Konto vom alten Ort wird beim ersten Start nach H:\BusSim kopiert (das Original bleibt liegen).
## Mit --speicher=ORDNER lässt sich ein anderer Ordner vorgeben.
## Gespeichert wird beim Kauf, nach Rennen, alle 20 Sekunden und beim Beenden.

const ECON = preload("res://economy.gd")
const VERSION := 1
const TRAFFIC_DEFAULT := 120
const TRAFFIC_MAX := 300

const SAVE_DIR := "H:/BusSim"
const FILE_NAME := "konto.json"

static var path := "user://konto.json"
static var old_path := "user://konto.json"   # alter Ort, von dort wird übernommen
static var fallback := false                 # true: H:\BusSim ging nicht, Konto am alten Ort


## Legt fest, wo das Konto liegt, und legt den Ordner an. override_dir: Ordner aus --speicher=
static func choose_path(override_dir: String = "") -> String:
	var dir := override_dir
	if dir == "" and OS.get_name() == "Windows" and DirAccess.dir_exists_absolute("H:/"):
		dir = SAVE_DIR
	fallback = true
	path = old_path
	if dir == "":
		return path
	dir = ProjectSettings.globalize_path(dir)
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		push_warning("Ordner %s ließ sich nicht anlegen, Konto bleibt am alten Ort" % dir)
		return path
	# Probe: lässt sich der Ordner beschreiben?
	var probe := dir.path_join(".schreibtest")
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		push_warning("Ordner %s ist nicht beschreibbar, Konto bleibt am alten Ort" % dir)
		return path
	f.close()
	DirAccess.remove_absolute(probe)
	path = dir.path_join(FILE_NAME)
	fallback = false
	# Altes Konto übernehmen, wenn es am neuen Ort noch keins gibt
	if not FileAccess.file_exists(path) and FileAccess.file_exists(old_path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(old_path), path)
	return path


## Ort der Datei zum Anzeigen (unter Windows mit \)
static func where() -> String:
	var p := ProjectSettings.globalize_path(path)
	return p.replace("/", "\\") if OS.get_name() == "Windows" else p


static func fresh(default_name: String) -> Dictionary:
	return {
		"version": VERSION,
		"name": default_name,
		"money": ECON.START_MONEY,
		"skins": ["dresden"],
		"skin": "dresden",
		"vehicle": 0,
		"stats": {"stops": 0, "lines": 0, "races": 0, "wins": 0, "km": 0.0, "earned": 0.0},
		"settings": {"quality": 2, "time": 0, "weather": 0, "volume": 0.8, "cam": 0, "cam_zoom": 1.0, "steer": 1,
				"cars": TRAFFIC_DEFAULT, "peds": TRAFFIC_DEFAULT},
	}


static func load_account(default_name: String) -> Dictionary:
	var acc := fresh(default_name)
	if not FileAccess.file_exists(path):
		return acc
	var txt := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(txt) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("Konto beschädigt, neues Konto angelegt")
		return acc
	var d: Dictionary = json.data
	# Bekannte Felder übernehmen, fehlende mit Standardwerten auffüllen
	for k in acc:
		if d.has(k):
			if typeof(acc[k]) == TYPE_DICTIONARY:
				if typeof(d[k]) != TYPE_DICTIONARY:
					continue
				for k2 in acc[k]:
					if d[k].has(k2):
						acc[k][k2] = d[k][k2]
			else:
				acc[k] = d[k]
	for key in ["cars", "peds"]:
		var count = acc["settings"][key]
		acc["settings"][key] = clampi(int(count), 0, TRAFFIC_MAX) if count is float or count is int else TRAFFIC_DEFAULT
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
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)
	return DirAccess.rename_absolute(abs_path + ".tmp", abs_path) == OK
