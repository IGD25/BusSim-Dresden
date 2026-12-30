extends RefCounted
## Speicherstand (Etappe 7, 25): Das Konto liegt als geschützte Binärdatei spielstand.dat.
## Ort: fest H:\BusSim\spielstand.dat (der Ordner wird bei Bedarf angelegt). Gibt es kein Laufwerk H:
## oder lässt es sich nicht beschreiben, bleibt die Datei am alten Ort user://spielstand.dat
## (Windows: %APPDATA%\Godot\app_userdata\Bus Simulator Dresden\).
## Format (Etappe 25): "BSDR", Formatnummer, HMAC-SHA256 (32 Byte), dann die Daten
## (Godot-Binärformat, gzip). Wer die Datei von Hand ändert, macht die Prüfsumme ungültig:
## Das Spiel legt dann ein neues Konto an und lässt die Datei als konto_ungueltig.dat liegen.
## Ehrlich: Der Schlüssel steckt in der EXE. Wer ihn dort herausholt, kann trotzdem schummeln.
## Ein altes konto.json (Version 27 in H:\BusSim oder vom alten Ort) wird einmal übernommen und
## danach gelöscht, damit man nicht über die JSON-Datei schummeln kann.
## Mit --speicher=ORDNER lässt sich ein anderer Ordner vorgeben.
## Gespeichert wird beim Kauf, nach Rennen, alle 20 Sekunden und beim Beenden.

const ECON = preload("res://economy.gd")
const Tuning = preload("res://tuning.gd")
const VERSION := 1
const TRAFFIC_DEFAULT := 120
const TRAFFIC_MAX := 300

const SAVE_DIR := "H:/BusSim"
const FILE_NAME := "spielstand.dat"
const MAGIC := "BSDR"
const FORMAT := 1
const SECRET := "BusSim-Dresden/IGD25/7f3c9a51e4b2d8061c5f"   # Schlüssel für die Prüfsumme

static var path := "user://spielstand.dat"
static var old_path := "user://spielstand.dat"   # alter Ort (ohne Laufwerk H:)
static var fallback := false                     # true: H:\BusSim ging nicht, Konto am alten Ort
static var notice := ""                          # Meldung für das Spiel (z. B. ungültige Datei)


## Legt fest, wo das Konto liegt, und legt den Ordner an. override_dir: Ordner aus --speicher=
static func choose_path(override_dir: String = "") -> String:
	var dir := override_dir
	if dir == "" and OS.get_name() == "Windows" and DirAccess.dir_exists_absolute("H:/"):
		dir = SAVE_DIR
	fallback = true
	path = old_path
	if dir != "":
		dir = ProjectSettings.globalize_path(dir)
		if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
			push_warning("Ordner %s ließ sich nicht anlegen, Konto bleibt am alten Ort" % dir)
		else:
			# Probe: lässt sich der Ordner beschreiben?
			var probe := dir.path_join(".schreibtest")
			var f := FileAccess.open(probe, FileAccess.WRITE)
			if f == null:
				push_warning("Ordner %s ist nicht beschreibbar, Konto bleibt am alten Ort" % dir)
			else:
				f.close()
				DirAccess.remove_absolute(probe)
				path = dir.path_join(FILE_NAME)
				fallback = false
	_migrate()
	return path


## Ordner, in dem auch Bestenlisten und eigene Strecken liegen
static func folder() -> String:
	return path.get_base_dir()


## Altes Konto übernehmen: spielstand.dat vom alten Ort, sonst konto.json (hier oder alter Ort)
static func _migrate() -> void:
	if FileAccess.file_exists(path):
		return
	if path != old_path and FileAccess.file_exists(old_path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(old_path), ProjectSettings.globalize_path(path))
		return
	for js in [path.get_base_dir().path_join("konto.json"), old_path.get_base_dir().path_join("konto.json")]:
		if FileAccess.file_exists(js):
			var json := JSON.new()
			if json.parse(FileAccess.get_file_as_string(js)) == OK and typeof(json.data) == TYPE_DICTIONARY:
				if save_blob(path, json.data):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(js))
					notice = "Alter Spielstand (konto.json) übernommen."
			return


static func _mac(data: PackedByteArray) -> PackedByteArray:
	var h := HMACContext.new()
	h.start(HashingContext.HASH_SHA256, SECRET.to_utf8_buffer())
	h.update(data)
	return h.finish()


## Speichert ein Dictionary geschützt (erst .tmp, dann umbenennen: bei Absturz bleibt die alte Datei heil)
static func save_blob(file: String, d: Dictionary) -> bool:
	var data := var_to_bytes(d).compress(FileAccess.COMPRESSION_GZIP)
	var f := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("%s konnte nicht gespeichert werden" % file.get_file())
		return false
	f.store_buffer(MAGIC.to_ascii_buffer())
	f.store_8(FORMAT)
	f.store_32(var_to_bytes(d).size())
	f.store_buffer(_mac(data))
	f.store_buffer(data)
	f.close()
	var abs_path := ProjectSettings.globalize_path(file)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)
	return DirAccess.rename_absolute(abs_path + ".tmp", abs_path) == OK


## Lädt ein geschütztes Dictionary. Ergebnis: {"ok": bool, "data": Dictionary, "bad": bool}
## bad = Datei da, aber kaputt oder verändert
static func load_blob(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {"ok": false, "bad": false, "data": {}}
	var raw := FileAccess.get_file_as_bytes(file)
	if raw.size() < 41 or raw.slice(0, 4).get_string_from_ascii() != MAGIC:
		return {"ok": false, "bad": true, "data": {}}
	var size := raw.decode_u32(5)
	var mac := raw.slice(9, 41)
	var data := raw.slice(41)
	if _mac(data) != mac or size <= 0 or size > 64 * 1024 * 1024:
		return {"ok": false, "bad": true, "data": {}}
	var d = bytes_to_var(data.decompress(size, FileAccess.COMPRESSION_GZIP))
	if typeof(d) != TYPE_DICTIONARY:
		return {"ok": false, "bad": true, "data": {}}
	return {"ok": true, "bad": false, "data": d}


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
		"tuning": Tuning.fresh(),     # Etappe 31: eingebaute Stufe je Teil
		"parts": [],                  # gekaufte Teile "motor:2"
		"donors": [],                 # in der Werkstatt abgegebene Fahrzeuge
		"salvage": [],                # ausgebaute Teile, ohne Kaufpreis
		# Baukasten (Etappen 37 bis 41), siehe garage.gd. Schlüssel der Tabellen ist die Modellnummer
		"models": [0],                # Modelle im Besitz
		"builds": {}, "names": {},    # Aufbau und eigener Name je Modell
		"skins_m": {}, "skin_m": {},  # gekaufte und gewählte Lackierung je Modell
		"perfect": {},                # perfekte Linien oder Rennen je Modell
		"plans": [],                  # Baupläne
		"planned": {},                # vorgemerkte Teile je Modell: {Modell: {"motor": 7}}
		"fuel": {},                   # Tankinhalt je Modell (0 bis 1)
		"free": false, "free_builds": {}, "free_money": 0.0, "own_vehicle": 0,
		"stats": {"stops": 0, "lines": 0, "races": 0, "wins": 0, "jobs": 0, "km": 0.0, "earned": 0.0},
		"settings": {"quality": 2, "time": 0, "weather": 0, "volume": 0.8, "cam": 0, "cam_zoom": 1.0, "steer": 1,
				"cars": TRAFFIC_DEFAULT, "peds": TRAFFIC_DEFAULT},
	}


static func load_account(default_name: String) -> Dictionary:
	var acc := fresh(default_name)
	var r := load_blob(path)
	if r["bad"]:
		# Verändert oder kaputt: neues Konto, die Datei bleibt zum Nachsehen liegen
		var bad_path := ProjectSettings.globalize_path(path.get_base_dir().path_join("konto_ungueltig.dat"))
		if FileAccess.file_exists(bad_path):
			DirAccess.remove_absolute(bad_path)
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), bad_path)
		push_warning("Spielstand ungültig (verändert oder kaputt), neues Konto angelegt")
		notice = "Spielstand war verändert oder kaputt. Neues Konto angelegt (alte Datei: konto_ungueltig.dat)."
		return acc
	if not r["ok"]:
		return acc
	var d: Dictionary = r["data"]
	_baukasten(d)
	# Bekannte Felder übernehmen, fehlende mit Standardwerten auffüllen
	for k in acc:
		if d.has(k):
			if k in ["builds", "names", "skins_m", "skin_m", "perfect", "fuel", "free_builds", "planned"]:
				if d[k] is Dictionary:
					acc[k] = d[k]
				continue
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


## Spielstände vor dem Baukasten: Die vier alten Fahrzeuge bleiben im Besitz, mit ihrem Aufbau und den Lackierungen
static func _baukasten(d: Dictionary) -> void:
	if d.has("models"):
		return
	d["models"] = [0, 1, 2, 3]
	d["builds"] = {}
	d["skins_m"] = {}
	d["skin_m"] = {}
	for m in d["models"]:
		if d.get("tuning") is Dictionary:
			d["builds"][m] = (d["tuning"] as Dictionary).duplicate()
		if d.get("skins") is Array:
			d["skins_m"][m] = (d["skins"] as Array).duplicate()
		d["skin_m"][m] = str(d.get("skin", "dresden"))


static func save_account(acc: Dictionary) -> bool:
	return save_blob(path, acc)
