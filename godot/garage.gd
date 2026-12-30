extends RefCounted
## Besitz und Aufbau der Fahrzeuge (Etappen 37, 38, 41). Reine Regeln ohne Oberfläche, die Werkstatt ruft sie auf.
## - Jedes Modell hat seinen eigenen Aufbau. Gekaufte Teile passen in alle Modelle und lassen sich frei tauschen.
## - Serienteile eigener Modelle gibt es in allen anderen kostenlos (Kjell: wer ein Modell besitzt, tauscht frei).
## - Gekaufte Teile kann man zum vollen Preis zurückgeben.
## - Teile kann man vormerken („Geplant“), zusammen Probe fahren und auf einmal kaufen. Das bleibt je Modell gespeichert.
## - Freie Werkstatt: alles kostenlos, mit eigenen Aufbauten, Spielgeld und eigenen Bestenlisten, ohne Skin-Fortschritt.
## - Lackierungen kauft man je Modell. Gold: alle Grundskins des Modells. Diamant: Gold und 5 perfekte Linien (Bus)
##   oder Rennen (PKW) mit diesem Modell.

const Tuning = preload("res://tuning.gd")
const Models = preload("res://models.gd")
const Skins = preload("res://skins.gd")

const PERFECT_NEED := 5
const FREE_MONEY := 50000.0      # Spielgeld in der Freien Werkstatt

var main


func _init(m) -> void:
	main = m


func acc() -> Dictionary:
	return main.acc


func is_free() -> bool:
	return bool(acc()["free"])


func set_free(on: bool) -> void:
	if on == is_free():
		return
	store_build()
	acc()["free"] = on
	if on:
		acc()["free_money"] = main.money
		acc()["own_vehicle"] = int(acc()["vehicle"])
		main.money = FREE_MONEY
	else:
		main.money = float(acc()["free_money"])
		if not owns_model(int(acc()["vehicle"])):
			acc()["vehicle"] = int(acc()["own_vehicle"]) if owns_model(int(acc()["own_vehicle"])) else Models.START
	use_model(int(acc()["vehicle"]))


# --- Modelle -------------------------------------------------------------------------

func owns_model(m: int) -> bool:
	return is_free() or (acc()["models"] as Array).has(m)


func buy_model(m: int) -> String:
	if owns_model(m):
		return ""
	var p: float = float(Models.of(m)["preis"])
	if main.money < p:
		return "Zu wenig Geld: %s kostet %d €" % [Models.name_of(m), int(p)]
	main.money -= p
	(acc()["models"] as Array).append(m)
	return ""


## Modell fahren: Aufbau und Lackierung des Modells übernehmen
func use_model(m: int) -> void:
	acc()["vehicle"] = m
	acc()["tuning"] = build(m).duplicate()
	acc()["skin"] = skin_of(m)
	main.apply_vehicle()


func name_of(m: int) -> String:
	var n: String = str((acc()["names"] as Dictionary).get(m, ""))
	return n if n != "" else Models.name_of(m)


func set_name(m: int, n: String) -> void:
	n = n.strip_edges().substr(0, 24)
	if n == "" or n == Models.name_of(m):
		(acc()["names"] as Dictionary).erase(m)
	else:
		acc()["names"][m] = n


# --- Aufbau --------------------------------------------------------------------------

func _builds() -> Dictionary:
	return acc()["free_builds" if is_free() else "builds"]


## Aufbau eines Modells (nur Teile, die man hat und die passen)
func build(m: int) -> Dictionary:
	var t: Dictionary = Tuning.fresh()
	var b: Dictionary = _builds().get(m, {})
	for key in t:
		var lv: int = Tuning.level(b, key)
		if lv > 0 and Tuning.fits(m, key, lv) and part_source(m, key, lv) != "":
			t[key] = lv
	return t


## Aktuellen Aufbau beim Modell ablegen
func store_build() -> void:
	_builds()[int(acc()["vehicle"])] = (acc()["tuning"] as Dictionary).duplicate()


func set_part(m: int, key: String, lv: int) -> void:
	var t: Dictionary = build(m)
	t[key] = lv
	_builds()[m] = t
	if not is_free():
		unplan(m, key)
	if m == int(acc()["vehicle"]):
		acc()["tuning"] = t.duplicate()
		main.apply_vehicle()


func reset_build(m: int) -> void:
	_builds()[m] = Tuning.fresh()
	if not is_free():
		clear_planned(m)
	if m == int(acc()["vehicle"]):
		acc()["tuning"] = Tuning.fresh()
		main.apply_vehicle()


# --- Teile ---------------------------------------------------------------------------

static func tag(key: String, lv: int) -> String:
	return "%s:%d" % [key, lv]


## Woher darf man das Teil nehmen? "" = gar nicht, sonst "Serie", "gekauft", "frei", "kostenlos" oder "aus <Modell>"
func part_source(m: int, key: String, lv: int) -> String:
	if lv == 0:
		return "Serie"
	if is_free():
		return "frei"
	if (acc()["parts"] as Array).has(tag(key, lv)):
		return "gekauft"
	if (acc()["salvage"] as Array).has(tag(key, lv)):
		return "ausgebaut"
	if int(Tuning.item(key, lv)["preis"]) == 0:
		return "kostenlos"
	if Tuning.serie_level(m, key) == lv:
		return "Serie"
	for o in acc()["models"]:
		if Tuning.serie_level(int(o), key) == lv:
			return "aus " + Models.name_of(int(o))
	return ""


## Bei einem Spender zählen die tatsächlich verbauten Teile einschließlich Serienmotor.
static func donor_parts(car: Dictionary) -> Dictionary:
	var result := {}
	var m: int = car["model"]
	for part in Tuning.PARTS:
		var key: String = part["key"]
		var lv := Tuning.level(car["tuning"], key)
		if lv == 0:
			lv = Tuning.serie_level(m, key)
		if lv > 0 and Tuning.fits(m, key, lv) and Tuning.item(key, lv)["preis"] > 0:
			result[key] = lv
	return result


## Einlagern behält auch zwei Autos desselben Typs als getrennte Spender.
func dismantle(index: int) -> int:
	var cars: Array = acc()["donors"]
	if is_free() or index < 0 or index >= cars.size():
		return 0
	var items: Dictionary = donor_parts(cars[index])
	var stock: Array = acc()["salvage"]
	var before := stock.size()
	for key in items:
		var id := tag(key, items[key])
		if not stock.has(id):
			stock.append(id)
	cars.remove_at(index)
	return stock.size() - before


func keep_car(index: int) -> bool:
	var cars: Array = acc()["donors"]
	if is_free() or index < 0 or index >= cars.size():
		return false
	var car: Dictionary = cars[index]
	var m: int = car["model"]
	if owns_model(m):
		return false
	cars.remove_at(index)
	acc()["models"].append(m)
	acc()["fuel"][m] = car["fuel"]
	use_model(m)
	return true


func buy_part(m: int, key: String, lv: int) -> String:
	if part_source(m, key, lv) != "":
		return ""
	var p: float = float(Tuning.item(key, lv)["preis"])
	if main.money < p:
		return "Zu wenig Geld für %s %s (%d €)" % [Tuning.part(key)["name"], Tuning.item(key, lv)["name"], int(p)]
	main.money -= p
	(acc()["parts"] as Array).append(tag(key, lv))
	return ""


## Zurückgeben zum vollen Preis. Das Teil wird überall ausgebaut, wo man es nicht mehr hat.
func sell_part(key: String, lv: int) -> bool:
	if is_free() or not (acc()["parts"] as Array).has(tag(key, lv)):
		return false
	(acc()["parts"] as Array).erase(tag(key, lv))
	main.money += float(Tuning.item(key, lv)["preis"])
	for m in acc()["builds"]:
		if Tuning.level(acc()["builds"][m], key) == lv and part_source(int(m), key, lv) == "":
			acc()["builds"][m][key] = 0
	var v: int = int(acc()["vehicle"])
	if Tuning.level(acc()["tuning"], key) == lv and part_source(v, key, lv) == "":
		acc()["tuning"][key] = 0
		main.apply_vehicle()
	return true


# --- Geplant: vorgemerkte Teile je Modell --------------------------------------------

## Vorgemerkte Teile {Platz: Stufe}, ohne alles, was schon eingebaut ist. In der Freien Werkstatt leer (dort kostet nichts).
func planned(m: int) -> Dictionary:
	var out: Dictionary = {}
	if is_free():
		return out
	var p: Dictionary = (acc()["planned"] as Dictionary).get(m, {})
	var b: Dictionary = build(m)
	for q in Tuning.PARTS:
		var key: String = q["key"]
		if p.has(key):
			var lv: int = Tuning.level(p, key)
			if lv != int(b[key]) and Tuning.fits(m, key, lv):
				out[key] = lv
	return out


## Aufbau mit allen vorgemerkten Teilen
func planned_build(m: int) -> Dictionary:
	var t: Dictionary = build(m)
	t.merge(planned(m), true)
	return t


func plan_part(m: int, key: String, lv: int) -> void:
	var p: Dictionary = planned(m)
	p[key] = lv
	acc()["planned"][m] = p
	acc()["planned"][m] = planned(m)      # Eingebautes fällt heraus


func unplan(m: int, key: String) -> void:
	var p: Dictionary = planned(m)
	p.erase(key)
	acc()["planned"][m] = p


func clear_planned(m: int) -> void:
	(acc()["planned"] as Dictionary).erase(m)


## Was die Teile kosten, die man noch nicht hat
func cost(m: int, t: Dictionary) -> float:
	var sum := 0.0
	for key in t:
		var lv: int = Tuning.level(t, key)
		if Tuning.fits(m, key, lv) and part_source(m, key, lv) == "":
			sum += float(Tuning.item(key, lv)["preis"])
	return sum


## Alles Geplante kaufen und einbauen, ganz oder gar nicht. Ergebnis: "" oder was fehlt
func buy_planned(m: int) -> String:
	var p: Dictionary = planned(m)
	var c: float = cost(m, p)
	if main.money < c:
		return "Dir fehlen %d € für alle geplanten Teile." % int(ceilf(c - main.money))
	for key in p:
		buy_part(m, key, int(p[key]))
	var t: Dictionary = build(m)
	t.merge(p, true)
	_builds()[m] = t
	clear_planned(m)
	if m == int(acc()["vehicle"]):
		acc()["tuning"] = t.duplicate()
		main.apply_vehicle()
	return ""


# --- Baupläne ------------------------------------------------------------------------

## Speichert, was in der Werkstatt zu sehen ist: Aufbau mit vorgemerkten Teilen
func save_plan(n: String) -> void:
	n = n.strip_edges().substr(0, 24)
	var v: int = int(acc()["vehicle"])
	if n == "":
		n = "%s %d" % [name_of(v), (acc()["plans"] as Array).size() + 1]
	var p := {"name": n, "model": v, "tuning": planned_build(v), "skin": acc()["skin"]}
	for i in range((acc()["plans"] as Array).size()):
		if acc()["plans"][i]["name"] == n:
			acc()["plans"][i] = p
			return
	(acc()["plans"] as Array).append(p)


## Bauplan laden. Fehlende Teile kommen auf die Liste „Geplant“. Ergebnis: "" oder was fehlt
func load_plan(p: Dictionary) -> String:
	var m: int = int(p["model"])
	if not owns_model(m):
		return "Dafür brauchst du das Modell %s." % Models.name_of(m)
	var fehlt: Array = []
	var offen: Dictionary = {}
	var t: Dictionary = Tuning.fresh()
	for key in t:
		var lv: int = Tuning.level(p["tuning"], key)
		if lv > 0 and Tuning.fits(m, key, lv):
			if part_source(m, key, lv) == "":
				fehlt.append("%s %s" % [Tuning.part(key)["name"], Tuning.item(key, lv)["name"]])
				offen[key] = lv
			else:
				t[key] = lv
	_builds()[m] = t
	if not is_free():
		acc()["planned"][m] = offen
	if has_skin(m, str(p.get("skin", ""))):
		acc()["skin_m"][m] = p["skin"]
	use_model(m)
	return "" if fehlt.is_empty() else "Es fehlt noch: " + ", ".join(fehlt)


# --- Lackierungen (Etappe 41) --------------------------------------------------------

func skins_of(m: int) -> Array:
	return (acc()["skins_m"] as Dictionary).get(m, ["dresden"])


func has_skin(m: int, id: String) -> bool:
	if id == Skins.GOLD:
		return gold_count(m)[0] >= gold_count(m)[1]
	if id == Skins.DIAMANT:
		return has_skin(m, Skins.GOLD) and perfect_count(m) >= PERFECT_NEED
	return skins_of(m).has(id)


func skin_of(m: int) -> String:
	var id: String = str((acc()["skin_m"] as Dictionary).get(m, "dresden"))
	return id if has_skin(m, id) else "dresden"


func buy_skin(m: int, id: String) -> String:
	if has_skin(m, id):
		return ""
	if id in [Skins.GOLD, Skins.DIAMANT]:
		return "Diese Lackierung schaltest du frei, kaufen kann man sie nicht."
	var p: float = float(Skins.by_id(id)["price"])
	if main.money < p:
		return "Zu wenig Geld für diese Lackierung (%d €)" % int(p)
	main.money -= p
	var list: Array = skins_of(m).duplicate()
	list.append(id)
	acc()["skins_m"][m] = list
	return ""


func set_skin(m: int, id: String) -> void:
	acc()["skin_m"][m] = id
	if m == int(acc()["vehicle"]):
		acc()["skin"] = id
		main.apply_vehicle()


## [gekaufte Grundskins, alle Grundskins]
func gold_count(m: int) -> Array:
	var n := 0
	for s in Skins.LIST:
		if skins_of(m).has(s["id"]):
			n += 1
	return [n, Skins.LIST.size()]


func perfect_count(m: int) -> int:
	return int((acc()["perfect"] as Dictionary).get(m, 0))


## Perfekte Linie (Bus) oder perfektes Rennen (PKW) zählen. Ergebnis: Text für die Meldung
func add_perfect(m: int) -> String:
	if is_free():
		return ""
	acc()["perfect"][m] = perfect_count(m) + 1
	var n: int = perfect_count(m)
	var was: String = "Perfekte Linie" if Models.is_bus(m) else "Perfektes Rennen"
	if n == PERFECT_NEED and has_skin(m, Skins.GOLD):
		return "%s! Diamant für %s freigeschaltet" % [was, Models.name_of(m)]
	return "%s! %d von %d für Diamant" % [was, mini(n, PERFECT_NEED), PERFECT_NEED]
