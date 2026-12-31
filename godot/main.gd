extends Node3D
## Bus Simulator Dresden: frei durch die echte Innenstadt fahren.
## Ziele sind echte Haltestellen aus OpenStreetMap. Geld gibt es für Haltestellen, Strecke und Rennen.
## Im LAN fahren bis zu 12 Spieler in derselben Stadt (Vollvernetzung, siehe net.gd).

const CityScript = preload("res://city.gd")
const TrafficScript = preload("res://traffic.gd")
const BusScript = preload("res://bus.gd")
const ECON = preload("res://economy.gd")
const GfxScript = preload("res://gfx.gd")
const NetScript = preload("res://net.gd")
const RaceScript = preload("res://race.gd")
const PickupScript = preload("res://pickups.gd")
const Skins = preload("res://skins.gd")
const Account = preload("res://account.gd")
const BusModel = preload("res://bus_model.gd")
const AI = preload("res://ai_driver.gd")
const Veh = preload("res://vehicles.gd")
const Sound = preload("res://sound.gd")
const LinesScript = preload("res://lines.gd")
const Terrain = preload("res://terrain.gd")
const Records = preload("res://records.gd")
const Tuning = preload("res://tuning.gd")
const Weight = preload("res://weight.gd")
const Stats = preload("res://stats.gd")
const Models = preload("res://models.gd")
const GarageScript = preload("res://garage.gd")
const FuelScript = preload("res://fuel.gd")
const WerkstattScript = preload("res://werkstatt.gd")
const MenuScript = preload("res://hauptmenue.gd")
const Belag = preload("res://belag.gd")
const JobsScript = preload("res://jobs.gd")

const MAX_LIFE := 100.0
const STOP_RADIUS := 12.0
const STOP_SPEED := 4.0
const STOP_TIME := 2.0
const PART_NAMES := {"front": "Front", "seite": "Seite", "heck": "Heck", "motor": "Motor"}
const ACCENT := Color(1.0, 0.78, 0.15)
const PANEL_BG := Color(0.07, 0.085, 0.11, 0.92)
const MAP_MIN := 300.0
const MAP_MAX := 14000.0

const ST_MENU := 0
const ST_ROUND := 1
const ST_SHOP := 2
const ST_PAUSE := 3

var state := ST_MENU
var city
var walk := preload("res://freilauf.gd").new()
var yards := preload("res://werkhoefe.gd").new()
var traffic
var bus
var net
var race
var pickups
var gfx
var snd
var cam: Camera3D
var mini_vp: SubViewport
var mini_cam: Camera3D
var big_vp: SubViewport
var big_cam: Camera3D
var beacon: MeshInstance3D
var acc: Dictionary = {}
var no_save := false
var money: float = ECON.START_MONEY
var stops_done := 0
var clean := true
# Etappe 29: Fahrgäste und Komfort. Komfort 0..100 sinkt bei harter Bremsung, schneller Kurve,
# Unfall und Drift und erholt sich langsam. Er bestimmt den Bonus am Halt (Vorschlag).
const COMFORT_BRAKE := 4.0      # m/s² Verzögerung, ab der es unangenehm wird (Betriebsbremse 3,5 ist noch angenehm)
const COMFORT_LAT := 3.0        # m/s² Querbeschleunigung, ab der es unangenehm wird
const PERFECT_COMFORT := 90.0   # % Komfort im Schnitt für eine perfekte Linie (Etappe 41)
const COMFORT_HIT := 20.0       # je Unfall
const COMFORT_DRIFT := 25.0     # je Sekunde Drift
const COBBLE_KMH := 30.0         # Kopfsteinpflaster: bis hierhin angenehm
const COMFORT_COBBLE := 0.12     # darüber je km/h und Sekunde (50 km/h: 2,4 % je Sekunde, Vorschlag)
const COMFORT_BACK := 1.5       # je Sekunde ruhiger Fahrt zurück
var comfort := 100.0
var comfort_v := 0.0
var comfort_imp := 0
var riders := 0                 # Fahrgäste an Bord
var waiting: Dictionary = {}    # Halt-Index -> wartende Fahrgäste
var line_run: Dictionary = {}   # Etappe 30: laufende Linienfahrt {t0, csum, ct, imp, km}
var line_last := {}             # letzte fertige Linienfahrt (für Tests)
var seen_impacts := 0
var next_stop := -1
var dwell := 0.0
var toast_t := 0.0
var save_t := 20.0
var km_acc := 0.0
var lan := false
var cam_mode := 0
# Freie Kamera (Etappe 19). Die Werte sind Vorschläge (Agenda, „Vorschläge“).
const LOOK_SENS := 0.004        # Drehung je Bildpunkt Mausbewegung (Bogenmaß)
const LOOK_PEEK := 1.48         # Q/E: Blick zur Seite, etwa 85°
const LOOK_COCKPIT := 2.09      # Fahrerplatz: Kopf höchstens etwa 120° zur Seite drehen
const ZOOM_MIN := 0.6           # Mausrad: Abstand hinter dem Fahrzeug als Faktor
const ZOOM_MAX := 2.2
var look_yaw := 0.0             # aktuelle Drehung der Kamera (+ = nach links)
var look_pitch := 0.0           # aktuelle Neigung (+ = nach oben)
var look_to := Vector2.ZERO     # Ziel aus der Maus: Drehung, Neigung
var look_drag := false          # rechte Maustaste gehalten
var look_fixed := Vector2.INF   # --look=drehung,neigung in Grad (für Screenshots)
var cam_zoom := 1.0             # Abstand hinter dem Fahrzeug (Mausrad), wird gespeichert
var lines                      # Buslinien (lines.gd)
var line_panel: Control
var test_lines := false       # --test-linien
var line_runs := 0            # ganze Linien in dieser Sitzung (für Tests)
var arg_line := ""            # --linie=63: Linie 63 direkt starten (Richtung 1: --linie=63/2)
# Nitro-Effekt (Etappe 17)
var nitro_fx := 0.0           # 0 = aus, 1 = voll (Bildwinkel, Streifen, Zittern)
var nitro_kick := 0.0         # Zündstoß, klingt in gut 0,5 s ab
var seen_ign := 0             # zuletzt gesehene Zündung des Busses
var fov_base := 68.0
var shake_t := 0.0
var force_nitro_fx := false   # --nitro-fx: Effekt für Screenshots dauerhaft an
var force_turbo_fx := false   # --turbo-fx: zusätzlich Extra-Turbo-Anzeige
var fx_rect: ColorRect
var lbl_perfect: Label
var perfect_t := 0.0
var seen_supers := 0
var super_k := 0.0
var fx_mat: ShaderMaterial
var fps_on := false
var street_t := 0.0
var night_t := 0.0
var map_center := Vector2.ZERO
var map_size := 2400.0
var map_center_arg := Vector2.INF   # nur für Screenshots
var open_lines_menu := false
var arg_gallery := 0
var veh_gallery := false     # --fahrzeug-galerie: alle Modelle nebeneinander (Screenshots)
var skin_gallery := false    # --skin-galerie: alle Lackierungen nebeneinander (für Screenshots)
var invite_after := -1.0     # Bots: nach so vielen Sekunden alle einladen
var bot_custom: Array = []      # Bots: eigene Strecke [sx, sz, fx, fz] anlegen und hineinstellen
var bot_motor_broken := false  # Bots: Motor kaputt (wartet aufs Abschleppen)
var tow_after := -1.0          # Bots: ab so vielen Sekunden jede Sekunde Z (abschleppen) versuchen
var auto_accept := false     # Bots: Einladungen sofort annehmen
var map_dirty := true
var karte := preload("res://karte.gd").new()
var map_drag := false
var map_edit := 0               # Etappe 28: eigenes Rennen auf der Karte. 0 aus, 1 Start wählen, 2 Ziel wählen
var map_edit_start := Vector2.ZERO
var map_press := Vector2.ZERO
var board_open := false         # Taste B: Bestenlisten
var board_label: Label
var board_text: Label
var arg_view := ""             # --werkstatt=Feld:Stufe, "menue", "fahrzeuge", "lack", "plan" (Screenshots)
var jobs                         # Etappe 32: Aufträge BSZ ET
# Etappe 33: gemeinsam im LAN
const TAKT_MIN := 300.0          # m Abstand zum Mitspieler auf derselben Linie, ab dem es Takt ist
const TAKT_MAX := 2500.0
const TOW_R := 18.0              # m, so nah muss man am liegengebliebenen Mitspieler sein
const TOW_MOTOR := 85.0          # % Motorschaden, ab dem man abgeschleppt werden kann
var tow_cd: Dictionary = {}      # Mitspieler -> Zeit (ms), ab der wieder abgeschleppt werden darf
var takt_count := 0
var big_map := false
var chat_open := false
var chat_lines: Array = []
var list_open := false
var full_warned := false

# Oberfläche
var hud: CanvasLayer
var ui: Control
var theme_main: Theme
var lbl_money: Label
var lbl_stops: Label
var lbl_target: Label
var lbl_street: Label
var lbl_toast: Label
var lbl_race: Label
var lbl_fps: Label
var lbl_hint: Label
var lbl_chat: Label
var chat_edit: LineEdit
var player_list: Label
var speedo: Control
var mini_rect: TextureRect
var mini_over: Control
var dmg_icon: Control
var life_bar: ProgressBar
var big_root: Control
var big_rect: TextureRect
var big_over: Control
var map_shops: VBoxContainer
var map_info: VBoxContainer
var map_location: Label
var map_route: Label
var top_box: Control
var menu_panel: Control
var menu_info: Label
var name_edit: LineEdit
var pause_panel: Control
var pause_giveup: Button
var tut_panel: Control
var set_panel: Control
var set_quality: OptionButton
var set_time: OptionButton
var set_weather: OptionButton
var set_steer: OptionButton
var set_volume: HSlider
var set_cars: HSlider
var set_peds: HSlider
var set_back_to := 0
var garage_panel: Control      # werkstatt.gd: Fahrzeuge und Umbau
var belag := Belag.new()       # Kopfsteinpflaster unter dem Fahrzeug
var garage                     # garage.gd: Besitz, Aufbauten, Preise
var fuel                       # fuel.gd: Tank, Verbrauch, Tankstellen
var seats_n := 60              # Plätze des aktuellen Fahrzeugs
var my_klasse := "C"           # Leistungsklasse des aktuellen Fahrzeugs (Etappe 39)
var tacho_max := 160.0
var testfahrt: Dictionary = {} # Probefahrt aus der Werkstatt (leer = keine)
var board_panel: Control
var shop_panel: Control
var shop_icon: Control
var shop_labels: Dictionary = {}
var shop_btns: Dictionary = {}
var shop_money: Label
var shop_btn_all: Button

# Tests und Messungen
var auto_start := false
var auto_drive := false
var auto_big := false
var auto_lan := false
var bot_mode := false
var lite := false
var arg_name := ""
var arg_vehicle := -1            # --fahrzeug=0..3 (Screenshots, wird nicht gespeichert)
var arg_tuning: Dictionary = {}   # --tuning=M,B,N,S,F,R (Screenshots)
var tune_rec: Dictionary = {}    # --test-tuning: Messwerte
var drift_rec: Dictionary = {}   # --test-drift: Messwerte
var arg_save_dir := ""       # --speicher=ORDNER: anderer Ordner für den Spielstand
var arg_field := 1
var arg_quit := 0.0
var closing := false
var stats_every := 0.0
var stats_t := 0.0
var run_t := 0.0
var frame_times: Array = []
var bot_drv = null
var bot_phase := ""
var leave_host := -1.0
var at_field := false
var no_jitter := false
var park := Vector3.INF
var bus_at := Vector3.INF      # --bus-at=x,z,Grad: Bus vor dem Screenshot dorthin setzen
var look_tram := false
var open_garage := false
var arg_auto := false           # --auto: Test mit dem Auto statt mit dem Bus (nicht gespeichert)
var leave_race := -1.0
var shot_path := ""
var shot_delay := 5.0
var shot_cam: Array = []
var shot_cams: Array = []
var arg_time := -1
var arg_wet := -1.0
var gfx_quality := -1
var test_near_stop := false
var test_shop := false
var bench_s := 0.0
var bench_t := 0.0
var bench_frames := 0
var bench_min_fps := 1e9
var bench_max_dt := 0.0
var fm_test := ""
var fm_t := 0.0
var fm_dist := 0.0
var fm_prev := Vector3.ZERO
var fm_max_lat := 0.0
var fm_money0 := 0.0
var fm_rot0 := 0.0
var fm_m50 := false
var fm_fx_step := 0
var fm_case := 0
var fm_cases: Array = []
var fm_m100 := false
var kam_ref := Vector3.ZERO      # --test-kamera: Lage der Kamera in Ruhe
var kam_ang0 := Vector2.ZERO     # --test-kamera: Blickwinkel im Fahrerplatz vor dem Umschauen


func _ready() -> void:
	randomize()
	_parse_args()
	get_tree().set_auto_accept_quit(false)
	_bind("gas", [KEY_W, KEY_UP])
	_bind("brake", [KEY_S, KEY_DOWN])
	_bind("steer_left", [KEY_A, KEY_LEFT])
	_bind("steer_right", [KEY_D, KEY_RIGHT])
	_bind("map_toggle", [KEY_M])
	_bind("pause_game", [KEY_ESCAPE])
	_bind("reset_bus", [KEY_R])
	_bind("fps_toggle", [KEY_F3])
	_bind("repair", [KEY_T])
	_bind("nitro", [KEY_SHIFT])
	_bind("handbrake", [KEY_SPACE])
	_bind("chat", [KEY_ENTER, KEY_KP_ENTER])
	_bind("players", [KEY_TAB])
	_bind("camera", [KEY_C])
	_bind("look_left", [KEY_Q])
	_bind("look_right", [KEY_E])
	_bind("horn", [KEY_H])
	_bind("line_menu", [KEY_L])
	_bind("race_invite", [KEY_I])
	_bind("race_accept", [KEY_J])
	_bind("race_ai", [KEY_K])
	_bind("board", [KEY_B])
	_bind("map_new_race", [KEY_N])
	_bind("job", [KEY_O])
	_bind("tow", [KEY_Z])
	_bind("fuel", [KEY_F])
	_bind("interact", [KEY_G])
	_bind("navigate", [KEY_V])
	_bind("map_zoom_in", [KEY_EQUAL, KEY_KP_ADD, KEY_PLUS])
	_bind("map_zoom_out", [KEY_MINUS, KEY_KP_SUBTRACT])

	var testing: bool = fm_test != "" or bot_mode or shot_path != "" or bench_s > 0.0 or test_shop or test_near_stop
	if testing:
		no_save = true
		Account.path = "user://konto_test.dat"
		Records.loaded = true   # Tests: Bestenliste leer im Speicher, nichts laden oder speichern
		acc = Account.fresh(_pc_name())
	else:
		Account.choose_path(arg_save_dir)
		print("Spielstand: %s%s" % [Account.where(), "  (H:\\BusSim nicht erreichbar, alter Ort)" if Account.fallback else ""])
		acc = Account.load_account(_pc_name())
		if Account.notice != "":
			call_deferred("toast", Account.notice)
	if arg_name != "":
		acc["name"] = arg_name
	money = float(acc["money"])
	var st: Dictionary = acc["settings"]
	if gfx_quality < 0:
		gfx_quality = int(st["quality"])
	else:
		st["quality"] = gfx_quality
	if cam_mode == 0:
		cam_mode = int(st.get("cam", 0))
	cam_zoom = clampf(float(st.get("cam_zoom", 1.0)), ZOOM_MIN, ZOOM_MAX)

	gfx = GfxScript.new()
	add_child(gfx)
	gfx.setup(self)

	city = CityScript.new()
	add_child(city)
	city.build(gfx_quality, lite or fm_test == "traffic_start")
	gfx.city = city
	Terrain.load_data(city.data)
	gfx.apply_quality(gfx_quality, get_viewport())
	gfx.set_wetness(1.0 if int(st["weather"]) == 1 else 0.0)
	gfx.set_time_mode(int(st["time"]))

	traffic = TrafficScript.new()
	add_child(traffic)
	traffic.build(city.data["roads"], CityScript.HALF_W)
	belag.setup(city.data["roads"])
	karte.setup(city.data["roads"], city.data["names"])
	if not lite:
		if city.data.has("trams"):
			traffic.build_trams(city.data["trams"])
		traffic.spawn_all(int(st["cars"]), int(st["peds"]), city.spawn)
		traffic.view.platforms = preload("res://platforms.gd").new()

	jobs = JobsScript.new()
	jobs.setup(city, traffic)
	lines = LinesScript.new()
	lines.load_data()

	bus = BusScript.new()
	bus.skin = Skins.by_id(str(acc["skin"]))
	garage = GarageScript.new(self)
	var veh0: int = 1 if arg_auto else (arg_vehicle if arg_vehicle >= 0 else clampi(int(acc["vehicle"]), 0, Models.LIST.size() - 1))
	if arg_auto or arg_vehicle >= 0:
		if not garage.owns_model(veh0):
			(acc["models"] as Array).append(veh0)      # nur für Tests und Screenshots
		acc["vehicle"] = veh0
	elif not garage.owns_model(veh0):
		acc["vehicle"] = Models.START
	acc["tuning"] = garage.build(int(acc["vehicle"]))
	acc["skin"] = garage.skin_of(int(acc["vehicle"]))
	bus.skin = Skins.by_id(str(acc["skin"]))
	bus.vehicle = int(acc["vehicle"])
	if not arg_tuning.is_empty():
		acc["tuning"] = arg_tuning
		acc["builds"][bus.vehicle] = arg_tuning.duplicate()
		for tk in arg_tuning:
			(acc["parts"] as Array).append(GarageScript.tag(tk, int(arg_tuning[tk])))
	bus.tuning = (acc["tuning"] as Dictionary).duplicate()
	bus.bridge_at = city.bridge_road_at
	add_child(bus)
	bus.position = city.spawn + Vector3(0.0, 1.0, 0.0)
	bus.rotation.y = city.spawn_yaw
	bus.snap_to_ground()
	bus.set_handling(int(acc["settings"].get("steer", 1)))
	add_child(yards)
	add_child(walk)
	walk.setup(self)

	net = NetScript.new()
	net.world = self
	add_child(net)
	net.joined.connect(_on_joined)
	net.left.connect(_on_left)
	net.chat_in.connect(_on_chat)
	net.bus_hit.connect(_on_bus_hit)

	race = RaceScript.new()
	add_child(race)
	race.setup(self, net, traffic, city)
	pickups = PickupScript.new()
	add_child(pickups)
	pickups.setup(self, net, traffic)
	fuel = FuelScript.new()
	add_child(fuel)
	fuel.setup(self, traffic)
	fuel.on = fm_test == "" and not bot_mode
	_vehicle_changed()
	net.message.connect(pickups.on_message)
	net.message.connect(walk.on_message)
	if traffic.view:
		traffic.view.players = net.players
	net.joined.connect(func(tok: int, _n: String) -> void: pickups.send_state(tok))
	race.ai_auto = (bot_mode or fm_test != "") and bot_custom.is_empty()
	net.message.connect(race.on_message)

	snd = Sound.new()
	add_child(snd)
	snd.setup(self)
	snd.set_volume(float(st["volume"]))

	cam = Camera3D.new()
	cam.near = 0.25
	cam.far = 6000.0
	cam.fov = 70.0
	cam.cull_mask = 0xFFFFF & ~GfxScript.LAYER_MAPLIGHT
	add_child(cam)
	cam.current = true

	_build_beacon()
	_build_maps()
	_build_theme()
	_build_hud()
	_build_panels()
	_show_menu()
	print("Ladezeit bis Spielstart: %d ms, Arbeitsspeicher %.0f MB" % [Time.get_ticks_msec(), OS.get_static_memory_usage() / 1.0e6])
	if arg_time >= 0:
		gfx.set_time_mode(arg_time)
	if arg_wet >= 0.0:
		gfx.set_wetness(arg_wet)
		gfx.set_time_mode(gfx.time_mode)
	if bot_mode:
		call_deferred("_bot_start")
		if arg_line != "":
			call_deferred("_auto_line")
	elif auto_lan:
		call_deferred("_start_lan")
		if arg_line != "":
			call_deferred("_auto_line")
	elif auto_start:
		call_deferred("_start_round")
		if arg_line != "":
			call_deferred("_auto_line")
	if auto_big:
		get_tree().create_timer(1.0).timeout.connect(_toggle_map)
	if open_lines_menu:
		get_tree().create_timer(1.0).timeout.connect(_open_lines)
	if skin_gallery:
		_build_skin_gallery()
	if veh_gallery:
		_build_vehicle_gallery()
	if arg_view != "":
		call_deferred("_shot_view")
	if open_garage:
		call_deferred("_open_garage", false)
	if test_near_stop:
		call_deferred("_test_near_stop")
	if test_shop:
		call_deferred("_test_shop")
	if auto_drive:
		Input.action_press("gas")
	if shot_path != "":
		get_tree().create_timer(shot_delay).timeout.connect(_take_shot)


func _parse_args() -> void:
	for s in OS.get_cmdline_user_args():
		if s == "--start":
			auto_start = true
		elif s == "--drive":
			auto_drive = true
		elif s == "--bigmap":
			auto_big = true
		elif s == "--near-stop":
			test_near_stop = true
		elif s == "--shop":
			test_shop = true
		elif s == "--lan":
			auto_lan = true
		elif s == "--bot":
			bot_mode = true
			lite = true
		elif s == "--lite":
			lite = true
		elif s.begins_with("--speicher="):
			arg_save_dir = s.substr(11)
		elif s.begins_with("--name="):
			arg_name = s.substr(7)
		elif s.begins_with("--field="):
			arg_field = int(s.substr(8))
		elif s.begins_with("--quit-after="):
			arg_quit = float(s.substr(13))
		elif s == "--at-field":
			at_field = true
		elif s == "--auto":
			arg_auto = true
		elif s == "--garage":
			open_garage = true
		elif s == "--look-tram":
			look_tram = true
		elif s == "--no-jitter":
			no_jitter = true
		elif s.begins_with("--bus-at="):
			var bv: PackedStringArray = s.substr(9).split(",")
			bus_at = Vector3(float(bv[0]), float(bv[2]) if bv.size() > 2 else 0.0, float(bv[1]))
		elif s.begins_with("--park="):
			var pv := s.substr(7).split(",")
			park = Vector3(float(pv[0]), 0.0, float(pv[1]))
		elif s.begins_with("--leave-if-host="):
			leave_host = float(s.substr(16))
		elif s.begins_with("--leave-in-race="):
			leave_race = float(s.substr(16))
		elif s.begins_with("--stats="):
			stats_every = float(s.substr(8))
		elif s.begins_with("--bench="):
			bench_s = float(s.substr(8))
		elif s == "--flach":
			Terrain.flat = true
		elif s == "--test-steigung":
			fm_test = "slope_start"
		elif s == "--test-fahrmodell":
			Terrain.flat = true   # Testfeld westlich der Stadt: eben wie vor Etappe 23
			fm_test = "start"
		elif s == "--test-schaden":
			Terrain.flat = true   # Testfeld westlich der Stadt: eben wie vor Etappe 23
			fm_test = "dmg_start"
		elif s == "--test-nitro":
			Terrain.flat = true   # Testfeld westlich der Stadt: eben wie vor Etappe 23
			fm_test = "nitro_start"
		elif s == "--test-flammen-netz":
			Terrain.flat = true   # Testfeld westlich der Stadt: eben wie vor Etappe 23
			fm_test = "rflame_start"
		elif s == "--test-geld":
			fm_test = "geld_start"
		elif s == "--test-weg":
			fm_test = "path_start"
		elif s == "--test-verkehr":
			fm_test = "traffic_start"
		elif s == "--test-konto":
			fm_test = "konto_start"
		elif s.begins_with("--shot="):
			shot_path = s.substr(7)
		elif s.begins_with("--shot-after="):
			shot_delay = float(s.substr(13))
		elif s.begins_with("--cam="):
			var v := s.substr(6).split(",")
			if v.size() == 6:
				shot_cams.append([Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5]))])
		elif s.begins_with("--cam-bus="):
			# wie --cam, aber in Bus-Koordinaten (x rechts, y hoch, z nach hinten)
			var v := s.substr(10).split(",")
			if v.size() == 6:
				shot_cams.append([Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])), true])
		elif s.begins_with("--time="):
			arg_time = int(s.substr(7))
		elif s.begins_with("--wet="):
			arg_wet = float(s.substr(6))
		elif s.begins_with("--quality="):
			gfx_quality = int(s.substr(10))
		elif s.begins_with("--cammode="):
			cam_mode = int(s.substr(10))
		elif s.begins_with("--look="):
			var lv: PackedStringArray = s.substr(7).split(",")
			if lv.size() == 2:
				look_fixed = Vector2(deg_to_rad(float(lv[0])), deg_to_rad(float(lv[1])))
		elif s == "--test-kamera":
			fm_test = "kam_start"
		elif s == "--nitro-fx":
			force_nitro_fx = true
		elif s == "--turbo-fx":
			force_nitro_fx = true
			force_turbo_fx = true
		elif s == "--test-linien":
			fm_test = "lines_start"
		elif s.begins_with("--fahrzeug="):
			arg_vehicle = clampi(int(s.substr(11)), 0, Models.LIST.size() - 1)
		elif s.begins_with("--werkstatt="):
			arg_view = s.substr(12)
		elif s.begins_with("--fahrzeug-galerie"):
			veh_gallery = true
			arg_gallery = int(s.get_slice("=", 1)) if s.contains("=") else 0
		elif s.begins_with("--tuning="):
			arg_tuning = Tuning.unpack(Array(s.substr(9).split(",")).map(func(x): return int(x)))
		elif s == "--test-auftrag":
			fm_test = "job_start"
		elif s == "--test-tuning":
			Terrain.flat = true
			fm_test = "tune_start"
		elif s == "--test-komfort":
			Terrain.flat = true
			fm_test = "komf_start"
		elif s == "--test-bestenliste":
			fm_test = "board_start"
		elif s == "--test-drift":
			Terrain.flat = true
			fm_test = "drift_start"
		elif s == "--test-lenkung":
			Terrain.flat = true   # Testfeld westlich der Stadt: eben wie vor Etappe 23
			fm_test = "lenk_start"
		elif s == "--test-sweetspot":
			Terrain.flat = true   # Testfeld westlich der Stadt: eben wie vor Etappe 23
			fm_test = "sweet_start"
		elif s == "--test-baukasten":
			fm_test = "build_start"
		elif s == "--test-belag":
			fm_test = "belag_start"
		elif s == "--test-werkstatt":
			fm_test = "shop_start"
		elif s == "--test-freilauf":
			fm_test = "walk_start"
		elif s == "--test-nitro-flaschen":
			fm_test = "pickups_start"
		elif s == "--test-rennfelder":
			fm_test = "fields_start"
		elif s.begins_with("--linie="):
			arg_line = s.substr(8)
		elif s == "--linienmenue":
			open_lines_menu = true
		elif s == "--skin-galerie":
			skin_gallery = true
		elif s.begins_with("--einladen-nach="):
			invite_after = float(s.substr(16))
		elif s.begins_with("--eigenes-rennen="):
			var ev: PackedStringArray = s.substr(17).split(",")
			if ev.size() == 4:
				bot_custom = [float(ev[0]), float(ev[1]), float(ev[2]), float(ev[3])]
		elif s == "--motor-kaputt":
			bot_motor_broken = true
		elif s.begins_with("--abschleppen-nach="):
			tow_after = float(s.substr(19))
		elif s == "--einladung-annehmen":
			auto_accept = true
		elif s.begins_with("--map-size="):
			map_size = float(s.substr(11))
		elif s.begins_with("--map-center="):
			var mc := s.substr(13).split(",")
			map_center_arg = Vector2(float(mc[0]), float(mc[1]))


func _pc_name() -> String:
	var n: String = OS.get_environment("USERNAME")
	if n == "":
		n = OS.get_environment("USER")
	if n == "" or n == "root":
		n = OS.get_environment("COMPUTERNAME")
	return n if n != "" else "Fahrer"


func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and look_drag:
		_end_look()   # Maus nicht gefangen lassen, wenn das Fenster den Fokus verliert


func _take_shot() -> void:
	if bus_at != Vector3.INF:
		place_bus(Vector3(bus_at.x, 0.0, bus_at.z), deg_to_rad(bus_at.y))
		for _f in range(3):
			await get_tree().physics_frame
	if shot_cams.is_empty():
		for _f in range(3):
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)
	else:
		for i in range(shot_cams.size()):
			shot_cam = shot_cams[i]
			for _f in range(4):
				await RenderingServer.frame_post_draw
			var p: String = shot_path.get_basename() + "_%d.png" % i
			get_viewport().get_texture().get_image().save_png(p)
	print("Bild: %d Draw Calls, %.2f Mio. Dreiecke, Grafikspeicher %.0f MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1.0e6])
	print("Schnappschuss: Geld %d €, Haltestellen %d, Leben %d, Tempo %.1f m/s, Pos (%.0f, %.0f)" % [int(money), stops_done, int(bus.life), bus.speed, bus.position.x, bus.position.z])
	_finish_game()


## Konto ------------------------------------------------------------------------

func save_now() -> void:
	acc["money"] = float(testfahrt["money"]) if not testfahrt.is_empty() else money
	if fuel != null and testfahrt.is_empty():
		fuel.store()
	if not no_save:
		Account.save_account(acc)


func stat_add(key: String, v: float) -> void:
	var s: Dictionary = acc["stats"]
	s[key] = float(s.get(key, 0.0)) + v


## Welt ---------------------------------------------------------------------------

func _build_beacon() -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 1.2
	cyl.height = 60.0
	beacon = MeshInstance3D.new()
	beacon.mesh = cyl
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.2, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon.material_override = m
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.visible = false
	add_child(beacon)


func _build_maps() -> void:
	mini_vp = SubViewport.new()
	mini_vp.size = Vector2i(320, 320)
	mini_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mini_vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(mini_vp)
	mini_cam = Camera3D.new()
	mini_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	mini_cam.size = 300.0
	mini_cam.far = 3000.0
	mini_cam.near = 1.0
	mini_cam.environment = gfx.env_flat
	mini_cam.cull_mask = 1 | GfxScript.LAYER_MAPLIGHT | 16
	mini_vp.add_child(mini_cam)
	mini_cam.current = true

	big_vp = SubViewport.new()
	big_vp.size = Vector2i(1024, 1024)
	big_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	big_vp.msaa_3d = Viewport.MSAA_2X
	add_child(big_vp)
	big_cam = Camera3D.new()
	big_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	big_cam.size = map_size
	big_cam.far = 4000.0
	big_cam.near = 1.0
	big_cam.environment = gfx.env_flat
	big_cam.cull_mask = 1 | GfxScript.LAYER_MAPLIGHT
	big_cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	big_vp.add_child(big_cam)
	big_cam.current = true


## Oberfläche ---------------------------------------------------------------------

func _sb(col: Color, radius: int = 8, margin: int = 10, border := Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	return sb


func _build_theme() -> void:
	theme_main = Theme.new()
	theme_main.default_font_size = 18
	theme_main.set_stylebox("panel", "PanelContainer", _sb(PANEL_BG, 12, 20))
	theme_main.set_stylebox("normal", "Button", _sb(Color(0.16, 0.18, 0.22), 8, 10))
	theme_main.set_stylebox("hover", "Button", _sb(Color(0.24, 0.27, 0.32), 8, 10, ACCENT, 2))
	theme_main.set_stylebox("pressed", "Button", _sb(Color(0.3, 0.26, 0.1), 8, 10, ACCENT, 2))
	theme_main.set_stylebox("disabled", "Button", _sb(Color(0.12, 0.13, 0.15), 8, 10))
	theme_main.set_stylebox("focus", "Button", _sb(Color(0, 0, 0, 0), 8, 10, ACCENT, 2))
	theme_main.set_color("font_color", "Button", Color(0.95, 0.95, 0.95))
	theme_main.set_color("font_hover_color", "Button", ACCENT)
	theme_main.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.5))
	theme_main.set_stylebox("normal", "LineEdit", _sb(Color(0.12, 0.13, 0.16), 6, 8))
	theme_main.set_stylebox("focus", "LineEdit", _sb(Color(0.12, 0.13, 0.16), 6, 8, ACCENT, 2))
	theme_main.set_stylebox("normal", "OptionButton", _sb(Color(0.16, 0.18, 0.22), 8, 8))
	theme_main.set_stylebox("hover", "OptionButton", _sb(Color(0.24, 0.27, 0.32), 8, 8, ACCENT, 2))
	theme_main.set_stylebox("background", "ProgressBar", _sb(Color(0.1, 0.1, 0.12, 0.8), 5, 0))
	theme_main.set_stylebox("fill", "ProgressBar", _sb(Color(0.3, 0.85, 0.4), 5, 0))
	theme_main.set_stylebox("panel", "ItemList", _sb(Color(0.1, 0.11, 0.14), 6, 6))
	theme_main.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.75))
	theme_main.set_constant("shadow_offset_x", "Label", 2)
	theme_main.set_constant("shadow_offset_y", "Label", 2)


func _label(parent: Control, fs: int, col := Color(1, 1, 1)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _anchor(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, orr: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = orr
	c.offset_bottom = ob


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	# Nitro-Effekt über dem Bild, unter allen Anzeigen: Tempostreifen, Unschärfe am Rand, blauer Rand
	fx_rect = ColorRect.new()
	fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_mat = ShaderMaterial.new()
	fx_mat.shader = load("res://shaders/nitro_fx.gdshader")
	fx_rect.material = fx_mat
	fx_rect.visible = false
	hud.add_child(fx_rect)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = theme_main
	hud.add_child(ui)

	# Oben links: Geld, Haltestellen, Ziel
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _sb(Color(0.05, 0.06, 0.08, 0.6), 10, 12))
	_anchor(tp, 0, 0, 0, 0, 14, 12, 440, 118)
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tp)
	top_box = tp
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tp.add_child(vb)
	lbl_money = _label(vb, 30, ACCENT)
	lbl_stops = _label(vb, 15, Color(0.85, 0.87, 0.9))
	lbl_target = _label(vb, 18)

	# Oben rechts: Schaden und Leben
	dmg_icon = Control.new()
	dmg_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(dmg_icon, 1, 0, 1, 0, -280, 40, -20, 130)
	ui.add_child(dmg_icon)
	dmg_icon.draw.connect(Callable(self, "_draw_damage").bind(dmg_icon))
	life_bar = ProgressBar.new()
	life_bar.max_value = MAX_LIFE
	life_bar.show_percentage = false
	life_bar.add_theme_stylebox_override("fill", _sb(Color(0.3, 0.85, 0.4), 5, 0))
	_anchor(life_bar, 1, 0, 1, 0, -270, 16, -20, 30)
	ui.add_child(life_bar)
	lbl_fps = _label(ui, 14, Color(0.8, 0.8, 0.8))
	_anchor(lbl_fps, 1, 0, 1, 0, -550, 134, -20, 154)
	lbl_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Mitte oben: Meldungen und Rennen
	lbl_toast = _label(ui, 28)
	_anchor(lbl_toast, 0.5, 0, 0.5, 0, -480, 70, 480, 110)
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_race = _label(ui, 24, Color(1.0, 0.92, 0.6))
	_anchor(lbl_race, 0.5, 0, 0.5, 0, -520, 16, 520, 56)
	lbl_race.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Extra-Turbo: große Meldung in der Bildmitte
	lbl_perfect = _label(ui, 54, Color(1.0, 0.85, 0.2))
	_anchor(lbl_perfect, 0.5, 0.3, 0.5, 0.3, -500, -40, 500, 40)
	lbl_perfect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_perfect.add_theme_constant_override("outline_size", 10)
	lbl_perfect.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.3))
	lbl_perfect.text = "PERFEKT!  EXTRA-TURBO"
	lbl_perfect.visible = false

	# Unten links: Tacho
	speedo = Control.new()
	speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(speedo, 0, 1, 0, 1, 14, -244, 244, -14)
	ui.add_child(speedo)
	speedo.draw.connect(_draw_speedo)
	lbl_hint = _label(ui, 14)
	_anchor(lbl_hint, 0.5, 1, 0.5, 1, -355, -40, 355, -9)
	lbl_hint.add_theme_stylebox_override("normal", _sb(Color(0.035, 0.055, 0.07, 0.84), 6, 5))
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Unten Mitte: Straßenname
	lbl_street = _label(ui, 20, Color(0.95, 0.95, 0.95))
	_anchor(lbl_street, 0.5, 1, 0.5, 1, -300, -72, 300, -44)
	lbl_street.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Unten rechts: runde Mini-Karte
	mini_rect = TextureRect.new()
	mini_rect.texture = mini_vp.get_texture()
	mini_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_anchor(mini_rect, 1, 1, 1, 1, -254, -254, -14, -14)
	var mm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ vec2 d = UV - 0.5; float r = length(d); vec4 c = texture(TEXTURE, UV); float edge = 1.0 - smoothstep(0.485, 0.5, r); float ring = smoothstep(0.47, 0.48, r) * (1.0 - smoothstep(0.49, 0.5, r)); COLOR = vec4(mix(c.rgb, vec3(1.0, 0.78, 0.15), ring), edge); }"
	mm.shader = sh
	mini_rect.material = mm
	mini_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mini_rect)
	mini_over = Control.new()
	mini_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(mini_over, 1, 1, 1, 1, -254, -254, -14, -14)
	ui.add_child(mini_over)
	mini_over.draw.connect(_draw_mini)

	# Chat links
	lbl_chat = _label(ui, 17)
	_anchor(lbl_chat, 0, 0.5, 0, 0.5, 16, -60, 620, 120)
	lbl_chat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_chat.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	chat_edit = LineEdit.new()
	chat_edit.placeholder_text = "Nachricht (Enter sendet, Esc bricht ab)"
	_anchor(chat_edit, 0, 0.5, 0, 0.5, 16, 128, 560, 164)
	chat_edit.visible = false
	chat_edit.max_length = 120
	chat_edit.text_submitted.connect(_on_chat_submit)
	ui.add_child(chat_edit)

	# Spielerliste (Tab)
	player_list = _label(ui, 18)
	_anchor(player_list, 0.5, 0.5, 0.5, 0.5, -260, -200, 260, 200)
	player_list.add_theme_stylebox_override("normal", _sb(PANEL_BG, 12, 18))
	player_list.visible = false
	board_label = _label(ui, 16)
	_anchor(board_label, 0.5, 0.5, 0.5, 0.5, -330, -260, 330, 260)
	board_label.add_theme_stylebox_override("normal", _sb(PANEL_BG, 12, 18))
	board_label.visible = false

	# Große Karte
	big_root = Control.new()
	big_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	big_root.visible = false
	big_root.mouse_filter = Control.MOUSE_FILTER_STOP
	big_root.gui_input.connect(_on_map_input)
	ui.add_child(big_root)
	var dim := ColorRect.new()
	dim.color = Color("101721")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_root.add_child(dim)
	big_rect = TextureRect.new()
	big_rect.texture = big_vp.get_texture()
	big_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big_rect.stretch_mode = TextureRect.STRETCH_SCALE
	big_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_root.add_child(big_rect)
	big_over = Control.new()
	big_over.clip_contents = true
	big_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_root.add_child(big_over)
	big_over.draw.connect(_draw_big)
	map_shops = VBoxContainer.new()
	map_shops.add_theme_constant_override("separation", 6)
	big_root.add_child(map_shops)
	_label(map_shops, 23, yards.TEAL).text = "Werkstätten"
	for i in range(yards.SITES.size()):
		var button := preload("res://ui_stil.gd").button("", _navigate.bind(i), 0, 15)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(260, 50)
		map_shops.add_child(button)
	map_info = VBoxContainer.new()
	map_info.add_theme_constant_override("separation", 13)
	map_info.custom_minimum_size.x = 244
	big_root.add_child(map_info)
	_label(map_info, 24, ACCENT).text = "Dresden"
	map_location = _label(map_info, 17)
	map_route = _label(map_info, 16, yards.TEAL)
	for line in [map_location, map_route]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_info.add_child(HSeparator.new())
	for item in [["W    Werkstatt und Garage", yards.TEAL], ["●    Haltestelle", Color("8fbaff")],
			["●    Nitro", Color("46e3ff")], ["■    Tankstelle", Color("ffaf49")],
			["■    Ladesäule", Color("51de89")], ["▬    Kopfsteinpflaster", Color("ee73cc")],
			["▬    Betonpflaster", Color("f2d459")], ["◯    Organisiertes Rennen", Color("56c9ff")],
			["◯    Illegales Rennen", Color("ff8170")], ["◯    Eigene Strecke", Color("65ef91")]]:
		_label(map_info, 16, item[1]).text = item[0]
	var mh := _label(big_root, 15, Color(0.9, 0.9, 0.9))
	_anchor(mh, 0, 1, 1, 1, 10, -54, -10, -6)
	mh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mh.text = "Mausrad oder +/- zoomen   ·   Ziehen verschiebt die Karte   ·   Rechtsklick zentriert   ·   M schließen\nW anklicken für Werkstattroute   ·   V nächste Werkstatt   ·   N eigenes Rennen"


func _make_panel(title: String, items: Array, width: float = 440.0) -> Control:
	var root := CenterContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	ui.add_child(root)
	var pc := PanelContainer.new()
	root.add_child(pc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(width, 0)
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", ACCENT)
	vb.add_child(t)
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(0, 42)
		b.pressed.connect(it[1])
		vb.add_child(b)
	return root


func _panel_box(p: Control) -> VBoxContainer:
	return p.get_child(0).get_child(0) as VBoxContainer


func _build_panels() -> void:
	# Hauptmenü
	menu_panel = MenuScript.new()
	ui.add_child(menu_panel)
	menu_panel.setup(self)
	menu_info = menu_panel.info
	name_edit = menu_panel.name_edit

	# Pause
	pause_panel = _make_panel("Pause", [
		["Weiterfahren", _resume],
		["Einstellungen", _open_settings.bind(1)],
		["Anleitung", _show_tut],
		["Hauptmenü", _back_to_menu],
	])
	pause_giveup = Button.new()
	pause_giveup.text = "Rennen aufgeben (Einsatz bleibt im Topf)"
	pause_giveup.custom_minimum_size = Vector2(0, 42)
	pause_giveup.pressed.connect(func(): race.give_up(); _resume())
	_panel_box(pause_panel).add_child(pause_giveup)
	_panel_box(pause_panel).move_child(pause_giveup, 2)

	# Anleitung
	tut_panel = _make_panel("Anleitung", [], 760)
	var tv := _panel_box(tut_panel)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(740, 430)
	tv.add_child(sc)
	var tl := Label.new()
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.custom_minimum_size = Vector2(710, 0)
	tl.add_theme_font_size_override("font_size", 16)
	tl.text = _tutorial_text()
	sc.add_child(tl)
	var tb := Button.new()
	tb.text = "Zurück"
	tb.custom_minimum_size = Vector2(0, 42)
	tb.pressed.connect(_close_tut)
	tv.add_child(tb)

	_build_settings()
	# Bestenlisten aus dem Hauptmenü
	board_panel = _make_panel("Bestenlisten", [], 760)
	var bv := _panel_box(board_panel)
	var bs := ScrollContainer.new()
	bs.custom_minimum_size = Vector2(740, 470)
	bv.add_child(bs)
	board_text = Label.new()
	board_text.add_theme_font_size_override("font_size", 16)
	bs.add_child(board_text)
	var bb := Button.new()
	bb.text = "Zurück"
	bb.custom_minimum_size = Vector2(0, 42)
	bb.pressed.connect(func(): board_panel.visible = false; _show_menu())
	bv.add_child(bb)
	garage_panel = WerkstattScript.new()
	ui.add_child(garage_panel)
	garage_panel.setup(self)
	shop_panel = _build_shop()
	line_panel = _build_lines_panel()
	ui.move_child(lbl_toast, -1)      # Meldungen auch über Menü und Werkstatt


func _tutorial_text() -> String:
	return ("Fahr frei durch Dresden. Die Stadt ist aus echten Kartendaten gebaut (OpenStreetMap), mit echten Höhen: bergauf wird der Bus langsamer, bergab schneller.\n"
		+ "Quellen: Kartendaten © OpenStreetMap-Mitwirkende (ODbL). Höhen: Geodaten Sachsen (Datenlizenz Deutschland – Namensnennung 2.0).\n\n"
		+ "TASTEN\n"
		+ "W / S oder Pfeile: Gas und Bremse (S im Stand: rückwärts)\n"
		+ "A / D oder Pfeile: lenken. Im Schritttempo dreht der Bus auf der Stelle.\n"
		+ "Shift: Nitro (bis 150 km/h, solange der Tank reicht). Start mit 1/3 Tank, blaue Flaschen auf der Straße füllen ihn auf\n"
		+ "I: alle im LAN zum Rennen einladen   J: Einladung annehmen   K: im Rennfeld gegen die KI fahren   B: Bestenlisten\n"
		+ "Eigenes Rennen: große Karte (M), dann N, Start und Ziel anklicken. Es entsteht ein grüner Ring (ohne Geld, nur Bestzeit).\n"
		+ "LAN: Fahrt ihr dieselbe Linie mit 300 m bis 2,5 km Abstand, gibt es an jedem Halt +%d € Takt-Bonus. Z schleppt einen Mitspieler mit kaputtem Motor ab (+%d €).\n" % [int(ECON.TAKT_BONUS), int(ECON.TOW_PAY)]
		+ "O: Auftrag vom BSZ Elektrotechnik (Strehlener Platz): Schüler abholen und wegbringen, mit Zeitvorgabe. O noch einmal bricht ab.\n"
		+ "Extra-Turbo: Nitro genau bei 18 bis 22 km/h zünden (gelbe Marke im Tacho): 3 Sekunden doppelte Kraft, der Tank verbraucht so lange nichts.\n"
		+ "Kopfsteinpflaster rumpelt: über 30 km/h sinkt der Komfort, und bei Regen rutscht es dort stärker.\n"
		+ "Leertaste: Handbremse (stärker als S, bricht Nitro ab). Bei Tempo mit Lenkeinschlag: Driften, das Heck bricht aus.\n"
		+ "F: tanken oder laden (im Ring an der Säule, im Stand)\n"
		+ "G: im Stand aussteigen, am eigenen Fahrzeug einsteigen oder in freier Fahrt ein geparktes Auto klauen. Zu Fuß mit WASD gehen, mit Shift rennen, mit Q/E oder gedrückter rechter Maustaste drehen. R bringt dich zurück.\n"
		+ "V: Weg zur nächsten Werkstatt. Auf der Karte kannst du ein W anklicken. Dort im Stand T drücken, um das Auto einzulagern. Unter Garage kannst du es als Serienwagen übernehmen oder für das Teilelager zerlegen. R bricht eine Überführung ab.\n"
		+ "L: Buslinie wählen   T: Werkstatt (nur im Stand)   M: große Karte   C: Kamera wechseln   H: Hupe\n"
		+ "Rechte Maustaste halten: umschauen (im Fahrerplatz den Kopf drehen, sonst um das Fahrzeug kreisen). Mausrad: Abstand. Q / E: Blick nach links / rechts.\n"
		+ "R: Bus zurücksetzen   Esc: Pause   F3: Bildrate   Enter: Chat (LAN)   Tab: Spielerliste (LAN)\n\n"
		+ "GELD\n"
		+ "Die gelbe Säule zeigt die nächste Haltestelle. Dort 2 Sekunden anhalten: +%d €, ohne Unfall seit der letzten Haltestelle +%d € Bonus.\n" % [int(ECON.STOP_PAY), int(ECON.STOP_BONUS)]
		+ "Jede Strecke bringt etwas Fahrgeld (1 € je 100 m).\n"
		+ "Unter Einstellungen kannst du KI-Autos und Fußgänger getrennt regeln. Achte auf Zebrastreifen. Bei Kontakt mit Fußgängern bleiben Geld und Haltestellenbonus erhalten.\n"
		+ "Das Geld wird auf deinem PC gespeichert und bleibt zwischen den Fahrten erhalten.\n\n"
		+ "BUSLINIEN\n"
		+ "Mit L wählst du eine echte Dresdner Linie (61, 63, 85, 62 oder 66) und eine Richtung. Der Bus steht dann an der Endhaltestelle.\n"
		+ "Fahr die Halte der Reihe nach an, die Karte zeigt den Weg. Jeder Halt bringt Geld wie oben, die ganze Linie bis zur Endhaltestelle +%d € Bonus.\n" % int(ECON.LINE_BONUS)
		+ "Danach geht es automatisch in Gegenrichtung weiter. Ein ausgelassener Halt bringt nichts, du kannst aber einfach weiterfahren. R setzt dich an den letzten Halt zurück.\n\n"
		+ "SCHADEN UND WERKSTATT\n"
		+ "Unfälle beschädigen Front, Seite, Heck und Motor. Front: Lenkung schwächer, kurz gesperrt. Heck: längerer Bremsweg. Motor: weniger Leistung, ganz kaputt fährt der Bus nicht mehr.\n"
		+ "Die Seitengrafik oben rechts zeigt den Zustand (grün = gut, rot = kaputt). In der Werkstatt (T) kostet die Reparatur %.1f € je Prozent Schaden.\n" % ECON.REPAIR_PER_PERCENT
		+ "Alle Teile kaputt: der Bus wird abgeschleppt.\n\n"
		+ "TANKEN\n"
		+ "Der grüne Bogen im Tacho zeigt den Tank. Ein Kilometer im Spiel verbraucht so viel wie zehn echte. Tankstellen und Ladesäulen stehen an ihren echten Orten auf der Karte.\n"
		+ "Mit leerem Tank fährst du nur noch Schritttempo. In Rennen zählt der Sprit nicht, und vor jeder Buslinie tankt der Betriebshof voll (kostet den normalen Preis).\n\n"
		+ "FAHRZEUGE UND WERKSTATT\n"
		+ "Unter Fahrzeuge wählst du Bus oder PKW, die Klasse und eines von %d Modellen. In der Werkstatt baust du es um: Jedes Teil passt überall hinein und hat Vor- und Nachteile.\n" % Models.LIST.size()
		+ "Serienteile deiner Modelle tauschst du kostenlos zwischen ihnen. Einzelne Teile kaufst du, und du bekommst beim Zurückgeben den vollen Preis.\n"
		+ "Mit Vormerken sammelst du mehrere Teile. Unter Geplant siehst du den Gesamtpreis, fährst mit allen Probe und kaufst sie auf einmal. Die Liste bleibt gespeichert.\n"
		+ "Die Probefahrt ist immer kostenlos. In der Freien Werkstatt kostet gar nichts etwas, dafür gibt es eigene Bestenlisten.\n"
		+ "Baupläne speicherst du unter einem Namen oder gibst sie als Code an Mitschüler weiter.\n\n"
		+ "LACKIERUNGEN\n"
		+ "Du kaufst sie in der Werkstatt unter Lack, für jedes Modell einzeln. Gold bekommst du, wenn du alle Grundskins des Modells hast.\n"
		+ "Diamant: Gold und 5 perfekte Linien (Bus: jeder Halt, kein Unfall, Komfort mindestens 90 %) oder 5 perfekte Rennen (PKW: Sieg ohne Unfall).\n\n"
		+ "RENNEN\n"
		+ "In der ganzen Stadt liegen Rennfelder (leuchtende Ringe, auf der Karte markiert), jedes mit eigenem Ziel.\n"
		+ "Dein Umbau bestimmt die Klasse D, C, B, A oder S. In organisierten Rennen fährt nur dieselbe Klasse gegeneinander, die Bestenlisten sind nach Klassen getrennt.\n"
		+ "Blau: Organisiertes Rennen. Kostet nichts, der Sieger bekommt %d €.\n" % int(ECON.RACE_PRIZE)
		+ "Rot: Illegales Straßenrennen. Jeder zahlt %d € Einsatz, der Sieger bekommt den ganzen Topf.\n" % int(ECON.RACE_STAKE)
		+ "Im Feld anhalten. Sobald mindestens zwei Spieler bereit sind, startet ein Countdown. Das Ziel steht am Ring und auf der Karte.\n"
		+ "Zum Countdown stehen alle am selben Startpunkt mit derselben Richtung. Bis ihr euch getrennt habt, fahrt ihr durcheinander durch.\n"
		+ "Im LAN lädt I alle zum Rennen ein (Feld, in dem du stehst, sonst das nächste). Wer J drückt, steht sofort mit im Ring.\n"
		+ "Bist du allein im Feld, wartest du auf Mitspieler. Mit K fährst du stattdessen gegen einen KI-Gegner (organisiert: %d € Preis).\n" % int(ECON.AI_RACE_PRIZE)
		+ "Wer das Rennen aufgibt oder die Verbindung trennt, bekommt seinen Einsatz nicht zurück. Verlässt der Rennhost das Spiel, gibt es alles zurück.\n\n"
		+ "LAN\n"
		+ "„Mit anderen“ sucht automatisch andere Spieler im selben Netz. Windows fragt beim ersten Start nach der Firewall: bitte „Zulassen“ (UDP 7788 und 7789).")


func _build_settings() -> void:
	set_panel = _make_panel("Einstellungen", [], 800)
	var v := _panel_box(set_panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	v.add_child(columns)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	columns.add_child(grid)
	var steer_names: Array = []
	for hd in BusScript.HANDLING:
		steer_names.append(str(hd[0]))
	for row in [["Grafikstufe", GfxScript.QUALITY_NAMES], ["Tageszeit", GfxScript.TIME_NAMES], ["Wetter", ["Klar", "Regen"]], ["Lenkung", steer_names]]:
		var l := Label.new()
		l.text = row[0]
		grid.add_child(l)
		var ob := OptionButton.new()
		for n in row[1]:
			ob.add_item(n)
		ob.custom_minimum_size = Vector2(260, 38)
		grid.add_child(ob)
		match row[0]:
			"Grafikstufe":
				set_quality = ob
			"Tageszeit":
				set_time = ob
			"Wetter":
				set_weather = ob
			"Lenkung":
				set_steer = ob
	var vl := Label.new()
	vl.text = "Lautstärke"
	grid.add_child(vl)
	set_volume = HSlider.new()
	set_volume.min_value = 0.0
	set_volume.max_value = 1.0
	set_volume.step = 0.05
	set_volume.custom_minimum_size = Vector2(260, 30)
	grid.add_child(set_volume)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _sb(Color(0.115, 0.135, 0.17), 10, 16))
	columns.add_child(card)
	var density := VBoxContainer.new()
	density.add_theme_constant_override("separation", 8)
	card.add_child(density)
	_label(density, 20, ACCENT).text = "Verkehr in deiner Nähe"
	set_cars = _traffic_slider(density, "KI-Autos")
	set_peds = _traffic_slider(density, "Fußgänger")
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 8)
	density.add_child(presets)
	for preset in [["Ruhig", 40], ["Standard", Account.TRAFFIC_DEFAULT], ["Voll", Account.TRAFFIC_MAX]]:
		var btn := Button.new()
		btn.text = preset[0]
		btn.add_theme_font_size_override("font_size", 16)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_traffic_preset.bind(preset[1]))
		presets.add_child(btn)
	_label(density, 14, Color(0.78, 0.82, 0.88)).text = "Gilt nach dem Übernehmen nur auf deinem PC."
	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(790, 0)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82))
	hint.text = ("Ab Mittel gibt es Schatten, ab Hoch Umgebungsverdeckung und ab Ultra Spiegelungen und Lichtnebel. Maximal braucht eine starke Grafikkarte. Baumdichte und Sichtweite ändern sich beim Neustart.\n"
		+ "Die realistische Lenkung fährt bei hohem Tempo weite Kurven. Normal reagiert direkter, Sportlich ermöglicht engere Kurven.\n"
		+ "Spielstand: " + Account.where() + (" (H:\\BusSim nicht erreichbar)" if Account.fallback else ""))
	v.add_child(hint)
	var b := Button.new()
	b.text = "Übernehmen und zurück"
	b.custom_minimum_size = Vector2(0, 42)
	b.pressed.connect(_apply_settings)
	v.add_child(b)


func _traffic_slider(parent: VBoxContainer, title: String) -> HSlider:
	var header := HBoxContainer.new()
	parent.add_child(header)
	_label(header, 17).text = title
	var value := _label(header, 17, ACCENT)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.max_value = Account.TRAFFIC_MAX
	slider.step = 1
	slider.custom_minimum_size.y = 24
	slider.scrollable = false
	slider.value_changed.connect(func(n: float): value.text = "%d" % int(n) if n > 0 else "Aus")
	slider.value = Account.TRAFFIC_DEFAULT
	parent.add_child(slider)
	return slider


func _traffic_preset(count: int) -> void:
	set_cars.value = count
	set_peds.value = count


func _open_settings(from: int) -> void:
	set_back_to = from
	var st: Dictionary = acc["settings"]
	set_quality.select(clampi(int(st["quality"]), 0, GfxScript.Q_MAX))
	set_time.select(clampi(int(st["time"]), 0, 3))
	set_weather.select(clampi(int(st["weather"]), 0, 1))
	set_steer.select(clampi(int(st.get("steer", 1)), 0, BusScript.HANDLING.size() - 1))
	set_volume.value = float(st["volume"])
	set_cars.value = st["cars"]
	set_peds.value = st["peds"]
	menu_panel.visible = false
	pause_panel.visible = false
	set_panel.visible = true


func _apply_settings() -> void:
	var st: Dictionary = acc["settings"]
	st["quality"] = set_quality.selected
	st["time"] = set_time.selected
	st["weather"] = set_weather.selected
	st["steer"] = set_steer.selected
	bus.set_handling(int(st["steer"]))
	st["volume"] = set_volume.value
	st["cars"] = int(set_cars.value)
	st["peds"] = int(set_peds.value)
	if not lite:
		traffic.set_counts(st["cars"], st["peds"], bus.global_position)
	gfx.apply_quality(int(st["quality"]), get_viewport())
	city.set_far_range(int(st["quality"]))
	gfx.set_wetness(1.0 if int(st["weather"]) == 1 else 0.0)
	gfx.set_time_mode(int(st["time"]))
	snd.set_volume(float(st["volume"]))
	save_now()
	set_panel.visible = false
	if set_back_to == 0:
		menu_panel.visible = true
	else:
		pause_panel.visible = true


## Werkstatt und Fahrzeuge (Etappe 38, werkstatt.gd) -------------------------------------

func _open_garage(from_shop: bool) -> void:
	menu_panel.visible = false
	shop_panel.visible = false
	garage_panel.open(from_shop)


func _open_werkstatt() -> void:
	menu_panel.visible = false
	garage_panel.open(false, true)


func _close_garage() -> void:
	var shop: bool = garage_panel.from_shop
	garage_panel.close()
	garage.store_build()
	save_now()
	if shop:
		shop_panel.visible = true
		_update_shop()
	else:
		_show_menu()


## Fahrzeug, Aufbau und Lackierung aus dem Konto übernehmen (und den Mitspielern schicken)
func apply_vehicle() -> void:
	if fuel != null:
		fuel.store()
	var v: int = int(acc["vehicle"])
	bus.tuning = (acc["tuning"] as Dictionary).duplicate()
	bus.set_vehicle(v)
	bus.set_tuning(acc["tuning"])
	bus.set_skin(Skins.by_id(str(acc["skin"])))
	_vehicle_changed()


func _vehicle_changed() -> void:
	seats_n = Stats.seats(bus.vehicle, bus.tuning)
	riders = mini(riders, seats_n)
	my_klasse = Stats.klasse(bus.vehicle, bus.tuning)
	var top: float = 120.0 + float(bus.fx["top"]) * 3.6 + 30.0
	tacho_max = 160.0 if top <= 162.0 else ceilf(top / 20.0) * 20.0
	net.my_vehicle = bus.vehicle
	net.my_tuning = Tuning.pack(bus.tuning)
	net.my_skin = Skins.pack(bus.skin)
	net.send_look()
	if fuel != null:
		fuel.refresh()


## Probefahrt: Umbau aus der Werkstatt ausprobieren, auch ohne ihn zu kaufen. Geld und Sprit zählen nicht.
func start_testfahrt(t: Dictionary, slot: String, lv: int, geplant := false) -> void:
	var from_menu: bool = state == ST_MENU
	testfahrt = {"money": money, "slot": slot, "lv": lv, "menu": from_menu, "geplant": geplant}
	garage_panel.close()
	if from_menu:
		_start_round()
	shop_panel.visible = false
	state = ST_ROUND
	bus.controlled = true
	testfahrt["pos"] = bus.global_position
	testfahrt["yaw"] = bus.rotation.y
	bus.set_tuning(t)
	_vehicle_changed()
	bus.nitro = 100.0
	toast("Probefahrt mit vollem Nitro. T oder Esc: zurück in die Werkstatt")


func end_testfahrt() -> void:
	var tf: Dictionary = testfahrt
	testfahrt = {}
	money = float(tf["money"])
	bus.repair_all()
	bus.set_tuning(acc["tuning"])
	_vehicle_changed()
	place_bus(tf["pos"], float(tf["yaw"]))
	bus.speed = 0.0
	bus.nitro = bus.NITRO_START
	bus.controlled = false
	if tf["menu"]:
		_show_menu()
		menu_panel.visible = false
	else:
		state = ST_SHOP
	garage_panel.open(not bool(tf["menu"]), true, str(tf["slot"]), int(tf["lv"]), bool(tf["geplant"]))


## Werkstatt ------------------------------------------------------------------------

func _build_shop() -> Control:
	var root := CenterContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	ui.add_child(root)
	var pc := PanelContainer.new()
	root.add_child(pc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(420, 0)
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	var t := Label.new()
	t.text = "Werkstatt"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", ACCENT)
	vb.add_child(t)
	shop_icon = Control.new()
	shop_icon.custom_minimum_size = Vector2(400, 170)
	shop_icon.draw.connect(Callable(self, "_draw_damage").bind(shop_icon))
	vb.add_child(shop_icon)
	shop_money = Label.new()
	shop_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_money.add_theme_font_size_override("font_size", 20)
	vb.add_child(shop_money)
	for part in BusScript.PARTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)
		var lb := Label.new()
		lb.custom_minimum_size = Vector2(230, 0)
		lb.add_theme_font_size_override("font_size", 18)
		row.add_child(lb)
		shop_labels[part] = lb
		var b := Button.new()
		b.text = "Reparieren"
		b.custom_minimum_size = Vector2(170, 36)
		b.pressed.connect(Callable(self, "_repair_part").bind(part))
		row.add_child(b)
		shop_btns[part] = b
	shop_btn_all = Button.new()
	shop_btn_all.custom_minimum_size = Vector2(0, 42)
	shop_btn_all.pressed.connect(_repair_all_parts)
	vb.add_child(shop_btn_all)
	var paint := Button.new()
	paint.text = "Fahrzeuge, Umbau und Lack"
	paint.custom_minimum_size = Vector2(0, 42)
	paint.pressed.connect(_open_garage.bind(true))
	vb.add_child(paint)
	var btn_back := Button.new()
	btn_back.text = "Zurück (T oder Esc)"
	btn_back.custom_minimum_size = Vector2(0, 42)
	btn_back.pressed.connect(_close_shop)
	vb.add_child(btn_back)
	return root


func _open_shop() -> void:
	state = ST_SHOP
	bus.controlled = false
	shop_panel.visible = true
	_update_shop()


func _close_shop() -> void:
	if state != ST_SHOP:
		return
	state = ST_ROUND
	bus.controlled = not race.is_racing() or race.state == race.RUN
	shop_panel.visible = false
	garage_panel.close()
	save_now()


func _repair_cost(part: String) -> float:
	return ECON.REPAIR_PER_PERCENT * float(bus.parts[part])


func _repair_total() -> float:
	var t: float = 0.0
	for part in BusScript.PARTS:
		t += _repair_cost(part)
	return t


func _repair_part(part: String) -> void:
	var c: float = _repair_cost(part)
	if c > money:
		toast("Zu wenig Geld: %d € nötig" % int(ceilf(c)))
		return
	money -= c
	bus.repair_part(part)
	toast("%s repariert: -%d €" % [PART_NAMES[part], int(ceilf(c))])
	_update_shop()


func _repair_all_parts() -> void:
	var t: float = _repair_total()
	if t > money:
		toast("Zu wenig Geld: %d € nötig" % int(ceilf(t)))
		return
	money -= t
	bus.repair_all()
	toast("Bus komplett repariert: -%d €" % int(ceilf(t)))
	_update_shop()


func _update_shop() -> void:
	shop_money.text = "Geld: %s €" % _fmt_money(money)
	for part in BusScript.PARTS:
		var d: float = float(bus.parts[part])
		var c: float = _repair_cost(part)
		var lb: Label = shop_labels[part]
		lb.text = "%s: %s" % [PART_NAMES[part], _status_text(part, d)]
		lb.add_theme_color_override("font_color", _dmg_color(d))
		var b: Button = shop_btns[part]
		b.text = "Reparieren (%d €)" % int(ceilf(c))
		b.disabled = d < 1.0 or c > money
	var t: float = _repair_total()
	shop_btn_all.text = "Alles reparieren (%d €)" % int(ceilf(t))
	shop_btn_all.disabled = t < 1.0 or t > money
	shop_icon.queue_redraw()


func _status_text(part: String, d: float) -> String:
	if d < 1.0:
		return "intakt"
	if part == "motor" and d >= 100.0:
		return "ausgefallen"
	if d < 30.0:
		return "leicht beschädigt"
	if d < 60.0:
		return "schwer beschädigt"
	if d < 100.0:
		return "stark beschädigt"
	return "kaputt"


func _dmg_color(d: float) -> Color:
	if d < 1.0:
		return Color(0.35, 0.8, 0.4)
	if d < 30.0:
		return Color(0.85, 0.85, 0.3)
	if d < 60.0:
		return Color(0.95, 0.6, 0.2)
	if d < 100.0:
		return Color(0.9, 0.3, 0.2)
	return Color(0.55, 0.08, 0.08)


# Seitengrafik: Bus von der Seite, vorne rechts. Jedes Bauteil in der Farbe seines Schadens
# (grün = intakt, rot = kaputt). Zonen: Heck hinten, Motor unten hinten, Seite Mitte, Front vorne.
# Ab 300 px Breite (Werkstatt) mit Beschriftung.
func _draw_damage(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	var wheel := Color(0.07, 0.07, 0.08)
	var hub := Color(0.55, 0.56, 0.6)
	var glass := Color(0.1, 0.13, 0.18)
	if not Models.is_bus(bus.vehicle):
		# Auto: Limousine von der Seite (vorne rechts), gleiche Zonen wie beim Bus
		c.draw_rect(Rect2(w * 0.05, h * 0.5, w * 0.9, h * 0.24), Color(0.25, 0.27, 0.31))
		c.draw_rect(Rect2(w * 0.12, h * 0.5, w * 0.7, h * 0.24), _dmg_color(float(bus.parts["seite"])))
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.82, h * 0.5), Vector2(w * 0.97, h * 0.58), Vector2(w * 0.97, h * 0.74), Vector2(w * 0.82, h * 0.74)]),
			_dmg_color(float(bus.parts["front"])))
		c.draw_rect(Rect2(w * 0.05, h * 0.52, w * 0.07, h * 0.22), _dmg_color(float(bus.parts["heck"])))
		c.draw_rect(Rect2(w * 0.60, h * 0.52, w * 0.22, h * 0.14), _dmg_color(float(bus.parts["motor"])))
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.28, h * 0.5), Vector2(w * 0.38, h * 0.26), Vector2(w * 0.62, h * 0.26), Vector2(w * 0.74, h * 0.5)]), glass)
		for wx in [0.27, 0.74]:
			c.draw_circle(Vector2(w * wx, h * 0.76), h * 0.12, wheel)
			c.draw_circle(Vector2(w * wx, h * 0.76), h * 0.045, hub)
	else:
		c.draw_rect(Rect2(w * 0.02, h * 0.18, w * 0.84, h * 0.56), Color(0.25, 0.27, 0.31))
		c.draw_rect(Rect2(w * 0.07, h * 0.18, w * 0.79, h * 0.56), _dmg_color(float(bus.parts["seite"])))
		var front_pts := PackedVector2Array([
			Vector2(w * 0.86, h * 0.18), Vector2(w * 0.94, h * 0.24), Vector2(w * 0.98, h * 0.42),
			Vector2(w * 0.98, h * 0.74), Vector2(w * 0.86, h * 0.74)])
		c.draw_colored_polygon(front_pts, _dmg_color(float(bus.parts["front"])))
		c.draw_rect(Rect2(w * 0.02, h * 0.24, w * 0.05, h * 0.5), _dmg_color(float(bus.parts["heck"])))
		c.draw_rect(Rect2(w * 0.08, h * 0.56, w * 0.17, h * 0.2), _dmg_color(float(bus.parts["motor"])))
		for seg in [[0.10, 0.20], [0.23, 0.38], [0.41, 0.56], [0.59, 0.72], [0.76, 0.84]]:
			c.draw_rect(Rect2(w * seg[0], h * 0.25, w * (seg[1] - seg[0]), h * 0.22), glass)
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.915, h * 0.27), Vector2(w * 0.94, h * 0.28),
			Vector2(w * 0.955, h * 0.42), Vector2(w * 0.915, h * 0.42)]), glass)
		for wx in [0.28, 0.74]:
			c.draw_circle(Vector2(w * wx, h * 0.78), h * 0.13, wheel)
			c.draw_circle(Vector2(w * wx, h * 0.78), h * 0.05, hub)
	if w >= 300.0:
		var f: Font = ThemeDB.fallback_font
		var tc := Color(0.92, 0.92, 0.92)
		c.draw_string(f, Vector2(w * 0.02, h * 0.14), "Heck", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tc)
		c.draw_string(f, Vector2(w * 0.84, h * 0.13), "Front", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tc)
		c.draw_string(f, Vector2(w * 0.40, h * 0.99), "Seite", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tc)
		c.draw_string(f, Vector2(w * 0.07, h * 0.99), "Motor", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tc)


## Tacho: Zeiger von 0 bis 160 km/h, innen der Nitro-Bogen
func _draw_speedo() -> void:
	var c: Control = speedo
	var ctr := c.size * 0.5
	var r: float = minf(c.size.x, c.size.y) * 0.5 - 6.0
	c.draw_circle(ctr, r + 4.0, Color(0.04, 0.05, 0.07, 0.72))
	var a0 := deg_to_rad(135.0)
	var a1 := deg_to_rad(405.0)
	c.draw_arc(ctr, r - 4.0, a0, a1, 64, Color(1, 1, 1, 0.18), 3.0, true)
	var f: Font = ThemeDB.fallback_font
	for v in range(0, int(tacho_max) + 1, 10 if tacho_max <= 160.0 else 20):
		var a: float = lerpf(a0, a1, float(v) / tacho_max)
		var dir := Vector2(cos(a), sin(a))
		var big: bool = v % (20 if tacho_max <= 160.0 else 40) == 0
		c.draw_line(ctr + dir * (r - (16.0 if big else 10.0)), ctr + dir * (r - 4.0), Color(1, 1, 1, 0.8 if big else 0.4), 2.0 if big else 1.0, true)
		if big:
			var tp: Vector2 = ctr + dir * (r - 30.0) + Vector2(-11, 5)
			c.draw_string(f, tp, str(v), HORIZONTAL_ALIGNMENT_CENTER, 22, 12, Color(1, 1, 1, 0.75))
	# Bereich über dem eigenen Höchsttempo (nur mit Nitro) rot markieren
	c.draw_arc(ctr, r - 6.0, lerpf(a0, a1, clampf((120.0 + float(bus.fx["top"]) * 3.6) / tacho_max, 0.0, 1.0)), a1, 16, Color(1.0, 0.3, 0.2, 0.7), 4.0, true)
	# Fenster für den Extra-Turbo (Nitro hier zünden)
	var sw0: float = lerpf(a0, a1, bus.SWEET_LO * 3.6 / tacho_max)
	var sw1: float = lerpf(a0, a1, bus.SWEET_HI * 3.6 / tacho_max)
	c.draw_arc(ctr, r - 6.0, sw0, sw1, 8, Color(1.0, 0.85, 0.2, 0.95), 6.0, true)
	var nk: float = clampf(float(bus.nitro) / 100.0, 0.0, 1.0)
	if nitro_fx > 0.01:
		# Leuchtring um den Tacho, solange Nitro läuft
		c.draw_arc(ctr, r + 3.0, 0.0, TAU, 64, Color(0.4, 0.7, 1.0, 0.55 * nitro_fx + 0.4 * nitro_kick), 5.0, true)
	if nk > 0.0:
		var nc: Color = Color(0.75, 0.92, 1.0) if bus.boost_on else Color(0.3, 0.7, 1.0)
		if bus.boost_on:
			c.draw_arc(ctr, r * 0.42, a0, lerpf(a0, a1, nk), 32, Color(0.3, 0.6, 1.0, 0.35), 14.0, true)
		c.draw_arc(ctr, r * 0.42, a0, lerpf(a0, a1, nk), 32, nc, 6.0, true)
	var kmh: float = absf(bus.speed) * 3.6
	var an: float = lerpf(a0, a1, clampf(kmh / tacho_max, 0.0, 1.0))
	var nd := Vector2(cos(an), sin(an))
	c.draw_line(ctr - nd * 12.0, ctr + nd * (r - 14.0), Color(1.0, 0.25, 0.15), 4.0, true)
	c.draw_circle(ctr, 8.0, Color(0.9, 0.9, 0.9))
	var txt: String = ("R " if bus.speed < -0.1 else "") + str(int(kmh))
	c.draw_string(f, ctr + Vector2(-60, r * 0.62), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 34, Color(1, 1, 1))
	c.draw_string(f, ctr + Vector2(-60, r * 0.62 + 18), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 1, 1, 0.7))
	# Tank: Bogen außen um den Nitro-Bogen, grün bis rot
	var tk: float = fuel.level
	var tc: Color = Color(1.0, 0.3, 0.2) if tk < 0.15 else (Color(1.0, 0.8, 0.2) if tk < 0.35 else Color(0.35, 0.85, 0.45))
	c.draw_arc(ctr, r * 0.56, a0, a1, 40, Color(1, 1, 1, 0.12), 4.0, true)
	if tk > 0.005:
		c.draw_arc(ctr, r * 0.56, a0, lerpf(a0, a1, tk), 40, tc, 4.0, true)
	c.draw_string(f, ctr + Vector2(-60, r * 0.24), "%s %d km" % ["Akku" if fuel.strom else "Tank", int(fuel.km_left())], HORIZONTAL_ALIGNMENT_CENTER, 120, 11, tc)
	var nl: Color = Color(0.7, 0.9, 1.0, 0.6 + 0.4 * nitro_fx) if nitro_fx > 0.01 else Color(1, 1, 1, 0.5)
	if bus.super_t > 0.0:
		c.draw_string(f, ctr + Vector2(-70, -r * 0.18), "EXTRA-TURBO", HORIZONTAL_ALIGNMENT_CENTER, 140, 13, Color(1.0, 0.85, 0.2))
	else:
		c.draw_string(f, ctr + Vector2(-60, -r * 0.18), "NITRO", HORIZONTAL_ALIGNMENT_CENTER, 120, 11 + int(3.0 * nitro_fx), nl)


## Mini-Karte: Pfeil in der Mitte (Bus), Ziel als Punkt am Rand, wenn es außerhalb liegt
func _draw_mini() -> void:
	var c: Control = mini_over
	var ctr := c.size * 0.5
	var r: float = c.size.x * 0.5
	var arrow := PackedVector2Array([ctr + Vector2(0, -11), ctr + Vector2(8, 9), ctr + Vector2(0, 4), ctr + Vector2(-8, 9)])
	c.draw_colored_polygon(arrow, Color(1.0, 0.3, 0.2))
	c.draw_polyline(arrow + PackedVector2Array([arrow[0]]), Color(1, 1, 1), 1.5, true)
	var tgt := Vector3.INF
	if yards.target >= 0 and not race.is_racing():
		yards.draw_route(c, _mini_project, true)
	elif lines.active and not race.is_racing() and not walk.walking:
		_draw_mini_route(c, ctr, r)
	if race.is_racing():
		tgt = race.finish
	elif walk.walking:
		tgt = bus.position
	elif yards.target >= 0:
		tgt = Vector3.INF
	elif lines.active:
		var nx: Vector2 = lines.next_xy()
		tgt = Vector3(nx.x, 0.0, nx.y)
	elif next_stop >= 0:
		tgt = city.stop_pos[next_stop]
	if tgt != Vector3.INF:
		var off: Vector2 = _mini_project(tgt) - ctr
		if off.length() > r - 10.0:
			off = off.normalized() * (r - 10.0)
		c.draw_circle(ctr + off, 6.0, Color(1.0, 0.85, 0.2))
		c.draw_arc(ctr + off, 6.0, 0, TAU, 16, Color(0, 0, 0, 0.6), 1.5)
	for fo in fuel.orte:
		if fo[2] != null and (int(fo[1]) == 1) == fuel.strom:
			var fo2: Vector2 = _mini_project(fo[0]) - ctr
			if fo2.length() < r - 6.0:
				c.draw_rect(Rect2(ctr + fo2 - Vector2(4, 5), Vector2(8, 10)), Color(0.2, 0.85, 0.45) if fuel.strom else Color(1.0, 0.6, 0.1))
	for k in pickups.nodes:
		var bo: Vector2 = _mini_project(pickups.nodes[k].position) - ctr
		if bo.length() < r - 6.0:
			c.draw_circle(ctr + bo, 3.5, Color(0.25, 0.6, 1.0))
			c.draw_arc(ctr + bo, 3.5, 0, TAU, 10, Color(1, 1, 1), 1.0)
	if net.active:
		for t in net.players:
			var pl: Dictionary = net.players[t]
			var node: Node3D = pl["node"]
			if node and node.visible:
				var o: Vector2 = _mini_project(pl.get("foot_pos", node.global_position)) - ctr
				if o.length() < r - 6.0:
					c.draw_circle(ctr + o, 5.0, Color(0.3, 0.8, 1.0))
	if not race.is_racing():
		yards.draw_markers(c, _mini_project, true)
	if walk.walking and city.streets and walk.can_steal():
		for car in city.streets.parked:
			var spot := _mini_project(car[4].origin)
			if spot.distance_to(ctr) < r - 6:
				c.draw_circle(spot, 4, yards.INK)
				c.draw_circle(spot, 2.8, Color.WHITE)
	var f: Font = ThemeDB.fallback_font
	var n_dir: Vector2 = _mini_project(walk.player().position + Vector3(0, 0, -1000.0)) - ctr
	var np: Vector2 = ctr + n_dir.normalized() * (r - 12.0)
	c.draw_string(f, np + Vector2(-6, 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))


## Linienweg auf der Mini-Karte (nur das Stück in der Nähe)
func _draw_mini_route(c: Control, ctr: Vector2, r: float) -> void:
	var bp := Vector2(bus.global_position.x, bus.global_position.z)
	var reach: float = mini_cam.size * 0.75
	var col: Color = lines.color()
	col.a = 0.9
	var prev := Vector2.INF
	for q in lines.path:
		if q.distance_to(bp) > reach:
			prev = Vector2.INF
			continue
		var v: Vector2 = _mini_project(Vector3(q.x, 0.0, q.y))
		if prev != Vector2.INF and (v - ctr).length() < r - 3.0 and (prev - ctr).length() < r - 3.0:
			c.draw_line(prev, v, col, 4.0, true)
		prev = v
	for k in range(lines.next, lines.total()):
		var sq: Vector2 = lines.stop_xy[k]
		if sq.distance_to(bp) > reach:
			continue
		var sv: Vector2 = _mini_project(Vector3(sq.x, 0.0, sq.y))
		if (sv - ctr).length() < r - 6.0:
			c.draw_circle(sv, 4.0, Color(1, 1, 1))
			c.draw_arc(sv, 4.0, 0, TAU, 12, col, 1.5)


func _mini_project(p: Vector3) -> Vector2:
	var bp: Vector3 = walk.player().position
	var rel := Vector2(p.x - bp.x, p.z - bp.z)
	var yaw: float = walk.player().rotation.y
	var x: float = rel.x * cos(yaw) - rel.y * sin(yaw)
	var z: float = rel.x * sin(yaw) + rel.y * cos(yaw)
	var scale: float = mini_over.size.x / mini_cam.size
	return mini_over.size * 0.5 + Vector2(x, z) * scale


## Spielablauf ------------------------------------------------------------------------

func _hide_panels() -> void:
	line_panel.visible = false
	menu_panel.visible = false
	pause_panel.visible = false
	tut_panel.visible = false
	set_panel.visible = false
	garage_panel.close()
	shop_panel.visible = false
	board_panel.visible = false


func _show_menu() -> void:
	state = ST_MENU
	bus.controlled = false
	_hide_panels()
	menu_panel.visible = true
	beacon.visible = false
	var s: Dictionary = acc["stats"]
	menu_info.text = "Haltestellen: %d   Linien: %d   Rennen gewonnen: %d von %d   Gefahren: %d km" % [int(s["stops"]), int(s["lines"]), int(s["wins"]), int(s["races"]), int(s["km"])] + "\nKarte © OpenStreetMap-Mitwirkende (ODbL) · Höhen: Geodaten Sachsen (dl-de/by-2-0)"


func _show_tut() -> void:
	menu_panel.visible = false
	pause_panel.visible = false
	tut_panel.visible = true


func _close_tut() -> void:
	tut_panel.visible = false
	if state == ST_MENU:
		menu_panel.visible = true
	else:
		pause_panel.visible = true


func _quit() -> void:
	if closing:
		return
	save_now()
	net.stop()
	_finish_game()


## Die Audioausgabe läuft unabhängig vom Spieltakt. Erst die Wiedergabe beenden
## und dem Mixer Zeit für die Freigabe geben, dann die Szene abbauen.
func _finish_game(exit_code: int = 0) -> void:
	if closing:
		return
	closing = true
	if DisplayServer.get_name() == "headless" and OS.get_name() != "Windows":
		# Auf Linux beim Testen keine Bildschleife abwarten. Unter Windows muss
		# auch der Testbetrieb vor dem Szenenabbau den Audiomixer freigeben.
		get_tree().quit(exit_code)
		return
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	snd.shutdown()
	var tree := get_tree()
	var deadline := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < deadline:
		await tree.process_frame
	tree.quit(exit_code)


func _start_round() -> void:
	if city.streets:
		city.streets.reset_cars()
	state = ST_ROUND
	bus.nitro = bus.NITRO_START
	seen_impacts = bus.impacts
	stops_done = 0
	clean = true
	lines.stop()
	_reset_bus()
	next_stop = -1
	_pick_stop()
	bus.controlled = true
	_hide_panels()
	save_now()


func _start_lan() -> void:
	if name_edit and name_edit.text.strip_edges() != "":
		acc["name"] = name_edit.text.strip_edges()
	if str(acc["name"]) == "":
		acc["name"] = _pc_name()
	_vehicle_changed()
	var err: String = net.start(str(acc["name"]), Skins.pack(Skins.by_id(str(acc["skin"]))))
	if err != "":
		menu_info.text = err
		return
	lan = true
	_start_round()
	toast("LAN: suche Mitspieler im Netz ...")


func _back_to_menu() -> void:
	walk.restore(false)
	if race.is_racing():
		race.give_up()
	if lan:
		net.stop()
		lan = false
	save_now()
	_show_menu()


func _pause() -> void:
	_end_look()
	state = ST_PAUSE
	if not lan:
		bus.controlled = false
	pause_giveup.visible = race.is_racing()
	pause_panel.visible = true


func _resume() -> void:
	state = ST_ROUND
	bus.controlled = not walk.walking and (not race.is_racing() or race.state == race.RUN)
	pause_panel.visible = false
	set_panel.visible = false
	tut_panel.visible = false


func _reset_bus() -> void:
	var sp: Array = city.spawn_point(randi() if lan else 0)
	if lines != null and lines.active:
		sp = lines.pose_at(lines.next - 1)
	bus.position = (sp[0] as Vector3) + Vector3(0.0, 0.5, 0.0)
	bus.rotation = Vector3(0.0, float(sp[1]), 0.0)
	bus.velocity = Vector3.ZERO
	bus.speed = 0.0
	bus.steer = 0.0
	bus.snap_to_ground()
	cam.global_position = bus.global_transform * Vector3(0.0, 5.0, 14.0)


## Etappe 33: Mitspieler auf derselben Linie und Richtung im passenden Abstand? [Name, Abstand] oder []
func _takt_partner() -> Array:
	if not lan or not lines.active:
		return []
	var my_code: int = lines.code()
	for t in net.players:
		var pl: Dictionary = net.players[t]
		if int(pl.get("line", 0)) != my_code or pl.get("node", null) == null:
			continue
		var d: float = (pl["node"] as Node3D).global_position.distance_to(bus.global_position)
		if d >= TAKT_MIN and d <= TAKT_MAX:
			return [str(pl["name"]), d]
	return []


## Taste Z: liegengebliebenen Mitspieler abschleppen (er wird wieder fahrbereit, du bekommst Geld)
func _try_tow() -> void:
	if not lan:
		toast("Abschleppen geht nur im LAN.")
		return
	var now: int = Time.get_ticks_msec()
	for t in net.players:
		var pl: Dictionary = net.players[t]
		var node: Node3D = pl.get("node", null)
		if node == null or not node.visible:
			continue
		var pose: Array = net.remote_pose(int(t))
		if pose.is_empty():
			continue
		var motor: float = float((pose[4] as Array)[3])
		if node.global_position.distance_to(bus.global_position) > TOW_R or motor < TOW_MOTOR:
			continue
		if now < int(tow_cd.get(t, 0)):
			toast("%s hast du gerade erst abgeschleppt." % str(pl["name"]))
			return
		tow_cd[t] = now + 60000
		net.send_to(int(t), [NetScript.TOW, net.my_name])
		var tow_pay: float = ECON.TOW_PAY * float(bus.fx["tow"])
		money += tow_pay
		save_now()
		toast("%s abgeschleppt: +%d €" % [str(pl["name"]), int(tow_pay)])
		if bot_mode:
			print("ABSCHLEPPEN %s: %s abgeschleppt (Motorschaden %.0f %%), +%d €" % [net.my_name, str(pl["name"]), motor, int(ECON.TOW_PAY)])
		return
	toast("Niemand in der Nähe braucht Hilfe (Mitspieler mit kaputtem Motor, höchstens %d m entfernt)." % int(TOW_R))


## Ein Mitspieler hat mich abgeschleppt: Motor wieder fahrbereit
func on_towed(helper: String) -> void:
	bus.parts["motor"] = minf(float(bus.parts["motor"]), 30.0)
	bus.damage_part("motor", 0.0)
	toast("%s hat dich abgeschleppt. Der Motor läuft wieder." % helper)
	if bot_mode:
		print("ABSCHLEPPEN %s: von %s abgeschleppt, Motorschaden jetzt %.0f %%" % [net.my_name, helper, float(bus.parts["motor"])])


func _tow_bus() -> void:
	if not walk.delivery.is_empty():
		walk.restore(false)
		toast("Überführung abgebrochen · Zurück im eigenen Fahrzeug")
		return
	bus.repair_all()
	_reset_bus()
	toast("Bus abgeschleppt und zum Start gebracht")


func toast(text: String) -> void:
	lbl_toast.text = text
	toast_t = 4.0


func _unhandled_input(event: InputEvent) -> void:
	if chat_open:
		if event.is_action_pressed("pause_game"):
			_close_chat()
			get_viewport().set_input_as_handled()
		return
	if _look_input(event):
		return
	if event.is_action_pressed("map_toggle") and (state == ST_ROUND or big_map):
		_toggle_map()
	elif event.is_action_pressed("pause_game"):
		if not testfahrt.is_empty() and state == ST_ROUND:
			end_testfahrt()
		elif set_panel.visible:
			_apply_settings()
		elif tut_panel.visible:
			_close_tut()
		elif big_map:
			_toggle_map()
		elif state == ST_ROUND:
			_pause()
		elif state == ST_PAUSE:
			_resume()
		elif state == ST_SHOP:
			if garage_panel.visible:
				if not garage_panel.back():
					_close_garage()
			elif line_panel.visible:
				_close_lines()
			else:
				_close_shop()
		elif garage_panel.visible:
			if not garage_panel.back():
				_close_garage()
		elif board_panel.visible:
			board_panel.visible = false
			_show_menu()
	elif not testfahrt.is_empty() and (event.is_action_pressed("line_menu") or event.is_action_pressed("job") or event.is_action_pressed("race_invite")
			or event.is_action_pressed("race_accept") or event.is_action_pressed("race_ai") or event.is_action_pressed("map_new_race")):
		toast("Das geht nach der Probefahrt wieder (T beendet sie).")
	elif event.is_action_pressed("fps_toggle"):
		fps_on = not fps_on
	elif event.is_action_pressed("navigate") and state == ST_ROUND and not race.is_racing():
		var here: Vector3 = walk.player().position
		_navigate(yards.nearest(here) if yards.target < 0 or not walk.delivery.is_empty() else -1)
	elif event.is_action_pressed("interact") and state == ST_ROUND and not big_map:
		walk.interact()
	elif event.is_action_pressed("board") and (state == ST_ROUND or board_open):
		board_open = not board_open
		if board_open:
			_fill_board()
		board_label.visible = board_open
	elif event.is_action_pressed("players") and lan:
		list_open = not list_open
	elif event.is_action_pressed("camera") and state == ST_ROUND and not walk.walking:
		_cycle_camera()
	elif event.is_action_pressed("horn") and state == ST_ROUND and not walk.walking:
		snd.horn()
	elif big_map and event.is_action_pressed("map_zoom_in"):
		_map_zoom(0.8, big_rect.size * 0.5)
	elif big_map and event.is_action_pressed("map_zoom_out"):
		_map_zoom(1.25, big_rect.size * 0.5)
	elif event.is_action_pressed("chat") and state == ST_ROUND and lan:
		_open_chat()
	elif event.is_action_pressed("fuel") and state == ST_ROUND and not walk.walking:
		toast(fuel.toggle())
	elif event.is_action_pressed("reset_bus") and state == ST_ROUND and not race.is_racing():
		if walk.walking or not walk.delivery.is_empty():
			walk.restore(false)
			toast("Zurück im eigenen Fahrzeug")
		else:
			_reset_bus()
	elif event.is_action_pressed("repair") and state == ST_ROUND and testfahrt.is_empty():
		if race.is_racing():
			toast("Während des Rennens geht das nicht")
		elif walk.walking or not walk.delivery.is_empty() or yards.at_site(bus.position):
			walk.workshop()
		elif absf(bus.speed) < 1.0:
			_open_shop()
		else:
			toast("Zum Reparieren anhalten")
	elif state == ST_ROUND and (walk.walking or not walk.delivery.is_empty()):
		return
	elif event.is_action_pressed("race_invite") and state == ST_ROUND:
		race.send_invite()
	elif event.is_action_pressed("race_accept") and state == ST_ROUND:
		if not race.accept_invite():
			toast("Keine Einladung offen.")
	elif event.is_action_pressed("race_ai") and state == ST_ROUND:
		if not race.start_ai_wanted():
			toast("K geht nur, wenn du allein und bereit in einem Rennfeld stehst.")
	elif event.is_action_pressed("line_menu") and state == ST_SHOP and line_panel.visible:
		_close_lines()
	elif event.is_action_pressed("line_menu") and state == ST_ROUND:
		if race.is_racing():
			toast("Während des Rennens geht das nicht")
		else:
			_open_lines()
	elif event.is_action_pressed("repair") and state == ST_SHOP and not garage_panel.visible and not line_panel.visible:
		_close_shop()
	elif event.is_action_pressed("repair") and not testfahrt.is_empty():
		end_testfahrt()
	elif event.is_action_pressed("map_new_race") and big_map and state == ST_ROUND:
		if map_edit > 0:
			map_edit = 0
			toast("Eigenes Rennen abgebrochen.")
		elif race.is_racing():
			toast("Während des Rennens geht das nicht.")
		else:
			map_edit = 1
			toast("Eigenes Rennen: auf der Karte den Start anklicken.")
		map_dirty = true
	elif event.is_action_pressed("tow") and state == ST_ROUND:
		_try_tow()
	elif event.is_action_pressed("job") and state == ST_ROUND:
		if race.is_racing():
			toast("Während des Rennens geht das nicht.")
		elif jobs.active:
			jobs.cancel()
			toast("Auftrag abgebrochen.")
			_pick_stop()
		else:
			if lines.active:
				lines.stop()
				bus.set_destination("Sonderfahrt")
			toast(jobs.start(bus.global_position))
			_job_beacon()


func _cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	acc["settings"]["cam"] = cam_mode
	toast(["Kamera: hinter dem Fahrzeug", "Kamera: weit", "Kamera: Fahrerplatz"][cam_mode])


## Chat
func _open_chat() -> void:
	chat_open = true
	chat_edit.visible = true
	chat_edit.text = ""
	chat_edit.grab_focus()
	bus.controlled = false


func _close_chat() -> void:
	chat_open = false
	chat_edit.visible = false
	chat_edit.release_focus()
	bus.controlled = not walk.walking and state == ST_ROUND and (not race.is_racing() or race.state == race.RUN)


func _on_chat_submit(t: String) -> void:
	net.send_chat(t)
	_close_chat()


func _on_chat(pname: String, text: String) -> void:
	if bot_mode:
		print("CHAT bei %s: %s: %s" % [net.my_name, pname, text])
	chat_lines.append([Time.get_ticks_msec(), "%s: %s" % [pname, text]])
	while chat_lines.size() > 8:
		chat_lines.pop_front()


func _on_joined(tok: int, pname: String) -> void:
	if city.streets and not city.streets.taken.is_empty():
		net.send_to(tok, [NetScript.PARKING, PackedVector2Array(city.streets.taken.keys())])
	toast("%s fährt jetzt mit" % pname)
	_on_chat("LAN", "%s ist dabei" % pname)


func _on_left(tok: int, pname: String) -> void:
	toast("%s hat das Spiel verlassen" % pname)
	_on_chat("LAN", "%s ist weg" % pname)
	race.on_peer_left(tok)


func _on_bus_hit(rel: float, lp: Vector3) -> void:
	bus.take_car_hit(rel, lp)
	if bot_mode:
		print("BUSBUS %s (Nr %d) übernimmt Ergebnis: Relativtempo %.1f m/s, eigener Schaden %s" % [net.my_name, net.my_number, rel, str(bus.parts)])
	clean = false
	snd.crash(rel)
	toast("Zusammenstoß mit einem Mitspieler!")


## Große Karte (Etappe 8): Zoom mit Mausrad oder +/-, Verschieben durch Ziehen

func _toggle_map() -> void:
	_end_look()
	big_map = not big_map
	big_root.visible = big_map
	map_drag = false
	if big_map:
		var here := walk.player().position
		map_center = Vector2(here.x, here.z)
		if yards.target >= 0 and not race.is_racing():
			_fit_workshop_route()
		if map_center_arg != Vector2.INF:
			map_center = map_center_arg
		map_dirty = true
		_layout_map()


func _layout_map() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var side: float = minf(vs.x - 40.0, vs.y - 70.0)
	big_rect.position = Vector2((vs.x - side) * 0.5, 16.0)
	big_rect.size = Vector2(side, side)
	big_over.position = big_rect.position
	big_over.size = big_rect.size
	map_shops.visible = big_rect.position.x >= 284 and not race.is_racing() and map_edit == 0
	map_shops.position = Vector2((big_rect.position.x - 260) * 0.5, 24)
	map_info.visible = big_rect.position.x >= 284
	map_info.position = Vector2(big_rect.position.x + side + (big_rect.position.x - 244) * 0.5, 24)
	map_location.text = city.street_at(walk.player().position)
	map_location.visible = map_location.text != ""
	map_route.visible = yards.target >= 0 and not race.is_racing()
	if map_route.visible:
		var distance := 0.0
		for j in range(1, yards.route.size()):
			distance += yards.route[j].distance_to(yards.route[j - 1])
		map_route.text = "Zur Werkstatt\n%s\n%s Fahrtweg" % [yards.SITES[yards.target][3], _fmt_dist(distance)]
	if not map_shops.visible:
		return
	for i in range(yards.SITES.size()):
		var button: Button = map_shops.get_child(i + 1)
		button.text = "%02d   %s\n        %s" % [i + 1, yards.SITES[i][3], _fmt_dist(walk.player().position.distance_to(yards.road_points[i]))]
		preload("res://ui_stil.gd").style(button, 1 if yards.target == i else 0)


func _fit_workshop_route() -> void:
	var here := walk.player().position
	var box := Rect2(Vector2(here.x, here.z), Vector2.ZERO)
	for p in yards.route:
		box = box.expand(p)
	map_center = box.get_center()
	map_size = clampf(maxf(box.size.x, box.size.y) * 1.24, 440, MAP_MAX)


func _navigate(i: int) -> void:
	if race.is_racing() or map_edit != 0:
		return
	if i == yards.target and walk.delivery.is_empty():
		i = -1
	yards.navigate(i, walk.player().position, traffic)
	if i >= 0:
		if big_map:
			_fit_workshop_route()
		else:
			toast("Werkstatt · " + yards.SITES[i][3])
	else:
		toast("Werkstattroute beendet")
	map_dirty = true


func _on_map_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		var local: Vector2 = mb.position - big_rect.position
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_map_zoom(0.85, local)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_map_zoom(1.18, local)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			map_drag = mb.pressed
			if mb.pressed:
				map_press = mb.position
			elif map_edit > 0 and mb.position.distance_to(map_press) < 6.0:
				_map_edit_click(_map_unproject(local))
			elif mb.position.distance_to(map_press) < 6.0 and Rect2(Vector2.ZERO, big_rect.size).has_point(local):
				for i in range(yards.road_points.size()):
					if local.distance_to(_map_project(yards.road_points[i])) < 16:
						_navigate(i)
						break
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var p := walk.player().position
			map_center = Vector2(p.x, p.z)
			map_dirty = true
	elif ev is InputEventMouseMotion and map_drag:
		var mm: InputEventMouseMotion = ev
		map_center -= mm.relative * map_size / maxf(1.0, big_rect.size.x)
		map_dirty = true


## Eigenes Rennen: Klick auf die Karte setzt Start, dann Ziel (Etappe 28)
func _map_edit_click(p: Vector2) -> void:
	if map_edit == 1:
		map_edit_start = p
		map_edit = 2
		toast("Start gesetzt. Jetzt das Ziel anklicken.")
	elif map_edit == 2:
		map_edit = 0
		var sname: String = city.street_at(Vector3(map_edit_start.x, 0.0, map_edit_start.y))
		var fname: String = city.street_at(Vector3(p.x, 0.0, p.y))
		if sname == "":
			sname = "Start"
		if fname == "":
			fname = "Ziel"
		var fid: int = race.add_custom(map_edit_start, p, sname, fname, true)
		if fid > 0:
			toast("Eigenes Rennen angelegt: %s → %s (%.1f km). Grüner Ring auf der Karte. Dort anhalten, I lädt alle ein." % [sname, fname, race.route_length(fid) / 1000.0])
	map_dirty = true


## Taste B: Bestenlisten anzeigen
func _fill_board() -> void:
	var t := "BESTENLISTEN  (B schließt)\n\nRennen (Zeit)\n"
	var any := false
	for fd in race.fields:
		var kopf := false
		for frei in ["", " frei"]:
			for kl in ["S", "A", "B", "C", "D"]:
				var lst: Array = Records.top("race", race.rkey(int(fd["id"]), kl + frei))
				if lst.is_empty():
					continue
				any = true
				if not kopf:
					kopf = true
					t += "%s\n" % str(fd["name"])
				for i in range(mini(3, lst.size())):
					var e: Dictionary = lst[i]
					var wagen: String = str(e.get("vn", "")) if str(e.get("vn", "")) != "" else Models.name_of(int(e.get("veh", 0)))
					t += "   %s%s  %d. %s  %s, %s  (%s)\n" % [kl, " (Freie Werkstatt)" if frei != "" else "", i + 1, Records.fmt_time(float(e["t"])), str(e["name"]), wagen, str(e.get("date", ""))]
	if not any:
		t += "   noch keine Einträge\n"
	t += "\nLinien (Punkte aus Zeit und Sicherheit)\n"
	var anyl := false
	for key in Records.top_keys("line"):
		var ll: Array = Records.top("line", key)
		anyl = true
		t += "%s\n" % key
		for i in range(mini(3, ll.size())):
			var e2: Dictionary = ll[i]
			t += "   %d. %d Punkte  %s  %s, Sicherheit %d %%\n" % [i + 1, int(e2.get("score", 0)), str(e2["name"]), Records.fmt_time(float(e2["t"])), int(e2.get("safe", 0))]
	if not anyl:
		t += "   noch keine Einträge\n"
	board_label.text = t
	board_text.text = t.replace("BESTENLISTEN  (B schließt)\n\n", "")


func _open_board() -> void:
	menu_panel.visible = false
	_fill_board()
	board_panel.visible = true


func _map_zoom(f: float, local: Vector2) -> void:
	var before: Vector2 = _map_unproject(local)
	map_size = clampf(map_size * f, MAP_MIN, MAP_MAX)
	var after: Vector2 = _map_unproject(local)
	map_center += before - after
	map_dirty = true


func _map_unproject(local: Vector2) -> Vector2:
	var s: float = map_size / maxf(1.0, big_rect.size.x)
	return map_center + (local - big_rect.size * 0.5) * s


func _map_project(p: Vector3) -> Vector2:
	var s: float = big_rect.size.x / map_size
	return big_rect.size * 0.5 + (Vector2(p.x, p.z) - map_center) * s


func _draw_big() -> void:
	var c: Control = big_over
	var f: Font = ThemeDB.fallback_font
	var zoom_k: float = clampf(2400.0 / map_size, 0.6, 3.0)
	var box := Rect2(Vector2.ZERO, c.size)
	var names := {}
	var labels: Array[Rect2] = []
	var halte: Array = []          # [Rechteck, Name]: wird nach den Straßennamen gezeichnet
	karte.draw_belag(c, map_center, map_size)
	if map_size <= 3300 and not lines.active and not race.is_racing():
		for i in range(city.stop_pos.size()):
			var point := _map_project(city.stop_pos[i])
			if not box.has_point(point):
				continue
			var title: String = city.stop_names[i]
			if names.has(title):
				continue
			var rect := Rect2(point + Vector2(6, -10), f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13))
			if not box.encloses(rect) or labels.any(func(r: Rect2): return r.intersects(rect)):
				continue
			labels.append(rect.grow(14.0 if map_size > 1700 else 3.0))
			names[title] = true
			halte.append([rect, title])
	var frei: Array[Rect2] = labels.duplicate()      # Straßennamen nicht unter Werkstatt und Spieler legen
	for wp in yards.road_points:
		frei.append(Rect2(_map_project(wp) - Vector2(14, 14), Vector2(28, 28)))
	frei.append(Rect2(_map_project(walk.player().position) - Vector2(14, 22), Vector2(56, 36)))
	karte.draw_namen(c, f, map_center, map_size, frei)
	for h in halte:
		var hp: Vector2 = h[0].position + Vector2(0, 14)
		c.draw_string_outline(f, hp, h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, yards.INK)
		c.draw_string(f, hp, h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	for p in city.stop_pos:
		var v: Vector2 = _map_project(p)
		if box.has_point(v):
			c.draw_circle(v, 2.5 * zoom_k, Color(0.4, 0.65, 1.0))
	for fo in fuel.orte:
		var fv: Vector2 = _map_project(fo[0])
		if box.has_point(fv):
			var el: bool = int(fo[1]) == 1
			var meins: bool = el == fuel.strom
			if not meins and map_size > 3300:
				continue
			var fc: Color = Color(0.2, 0.85, 0.45) if el else Color(1.0, 0.6, 0.1)
			var gr: float = clampf(zoom_k, 1.0, 1.6) if meins else 0.75
			var fr := Rect2(fv - Vector2(4.5, 6.0) * gr, Vector2(9.0, 12.0) * gr)
			c.draw_rect(fr, fc if meins else Color(fc, 0.6))
			c.draw_rect(fr, Color(1, 1, 1, 1.0 if meins else 0.6), false, 1.5)
			if zoom_k > 1.2:
				c.draw_string(f, fv + Vector2(8, 4), "Laden" if el else "Tanken", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, fc.lightened(0.4))
	for bp3 in pickups.all_spots():
		var bv: Vector2 = _map_project(bp3)
		if box.has_point(bv):
			c.draw_circle(bv, 1.8 * zoom_k, Color(0.25, 0.9, 1.0))
	if lines.active:
		var lpts := PackedVector2Array()
		for q in lines.path:
			lpts.append(_map_project(Vector3(q.x, 0, q.y)))
		var lc: Color = lines.color()
		c.draw_polyline(lpts, Color(0, 0, 0, 0.5), 7.0, true)
		c.draw_polyline(lpts, lc, 4.0, true)
		for k in range(lines.total()):
			var sv: Vector2 = _map_project(Vector3(lines.stop_xy[k].x, 0, lines.stop_xy[k].y))
			if not box.has_point(sv):
				continue
			var done_k: bool = k < lines.next
			c.draw_circle(sv, 5.0, Color(0.6, 0.6, 0.6) if done_k else Color(1, 1, 1))
			c.draw_arc(sv, 5.0, 0, TAU, 12, lc, 2.0)
			if zoom_k > 1.2 and not done_k:
				c.draw_string(f, sv + Vector2(8, 4), str(lines.stop_names[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.85))
		var nv: Vector2 = _map_project(Vector3(lines.next_xy().x, 0, lines.next_xy().y))
		if box.has_point(nv):
			c.draw_circle(nv, 8.0, Color(1.0, 0.85, 0.2))
			c.draw_string(f, nv + Vector2(10, 5), "%s  (%d/%d)" % [lines.next_name(), lines.next + 1, lines.total()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.9, 0.5))
	if race.route.size() > 1:
		var pts := PackedVector2Array()
		for q in race.route:
			pts.append(_map_project(Vector3(q.x, 0, q.y)))
		c.draw_polyline(pts, Color(1.0, 0.9, 0.2, 0.85), 4.0, true)
	for fd in race.fields:
		var fp: Vector2 = _map_project(fd["pos"])
		if not box.has_point(fp):
			continue
		var col: Color = [Color(0.2, 0.75, 1.0), Color(1.0, 0.3, 0.2), Color(0.3, 0.95, 0.35)][clampi(int(fd["kind"]) - 1, 0, 2)]
		c.draw_circle(fp, 7.0, col)
		c.draw_arc(fp, 10.0, 0, TAU, 24, Color(1, 1, 1), 2.0)
		var ftxt: String = ["Rennen → ", "Illegal → ", "Eigenes → "][clampi(int(fd["kind"]) - 1, 0, 2)] + str(fd["finish_name"])
		c.draw_string_outline(f, fp + Vector2(12, 5), ftxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.85))
		c.draw_string(f, fp + Vector2(12, 5), ftxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col.lightened(0.45))
	var fin: Vector2 = _map_project(race.finish)
	if race.is_racing() and box.has_point(fin):
		c.draw_rect(Rect2(fin - Vector2(7, 7), Vector2(14, 14)), Color(1, 1, 1))
		c.draw_rect(Rect2(fin - Vector2(7, 7), Vector2(7, 7)), Color(0, 0, 0))
		c.draw_rect(Rect2(fin, Vector2(7, 7)), Color(0, 0, 0))
		c.draw_string(f, fin + Vector2(10, 5), "Ziel " + race.finish_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1))
	if jobs.active:
		var jp: Vector2 = _map_project(city.stop_pos[jobs.target()])
		c.draw_circle(jp, 9.0, Color(0.75, 0.45, 1.0))
		c.draw_string(f, jp + Vector2(12, 5), "Auftrag: " + jobs._name(jobs.target()), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.8, 1.0))
	if next_stop >= 0 and yards.target < 0 and not walk.walking and not lines.active and not jobs.active and not race.is_racing() and box.has_point(_map_project(city.stop_pos[next_stop])):
		var tp: Vector2 = _map_project(city.stop_pos[next_stop])
		c.draw_circle(tp, 8.0, Color(1.0, 0.85, 0.2))
		c.draw_string(f, tp + Vector2(10, 5), str(city.stop_names[next_stop]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.9, 0.5))
	if net.active:
		for t in net.players:
			var pl: Dictionary = net.players[t]
			var node: Node3D = pl["node"]
			if node and node.visible:
				var pp: Vector2 = _map_project(pl.get("foot_pos", node.global_position))
				_draw_player_arrow(c, pp, pl["heading"] if pl.has("foot_pos") else node.rotation.y, Color(0.3, 0.8, 1.0))
				c.draw_string(f, pp + Vector2(12, -8), str(pl["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.7, 0.9, 1.0))
	if not race.ai.is_empty():
		var an: Node3D = race.ai["node"]
		_draw_player_arrow(c, _map_project(an.global_position), an.rotation.y, Color(0.9, 0.2, 0.2))
	if not race.is_racing():
		yards.draw_route(c, _map_project, false)
		yards.draw_markers(c, _map_project, false)
	if walk.walking:
		var vehicle_pos := _map_project(bus.position)
		_draw_player_arrow(c, vehicle_pos, bus.rotation.y, ACCENT)
		c.draw_string(f, vehicle_pos + Vector2(12, 16), Models.name_of(bus.vehicle), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ACCENT)
	var bpp: Vector2 = _map_project(walk.player().position)
	_draw_player_arrow(c, bpp, walk.player().rotation.y, Color(1.0, 0.3, 0.2))
	c.draw_string(f, bpp + Vector2(12, -8), "Du", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))
	if map_edit > 0:
		var et: String = "Eigenes Rennen: Start anklicken (N = abbrechen)" if map_edit == 1 else "Eigenes Rennen: Ziel anklicken (N = abbrechen)"
		c.draw_string_outline(f, Vector2(16, 30), et, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.9))
		c.draw_string(f, Vector2(16, 30), et, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.5, 1.0, 0.55))
		if map_edit == 2:
			var sv2: Vector2 = _map_project(Vector3(map_edit_start.x, 0, map_edit_start.y))
			c.draw_circle(sv2, 8.0, Color(0.3, 0.95, 0.35))
			c.draw_string(f, sv2 + Vector2(10, 5), "Start", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1))
	# Maßstab
	var step := 100.0
	var px: float = step * c.size.x / map_size
	while px < 60.0:
		step *= 5.0
		px *= 5.0
	c.draw_line(Vector2(16, c.size.y - 18), Vector2(16 + px, c.size.y - 18), Color(1, 1, 1), 3.0)
	c.draw_string(f, Vector2(16, c.size.y - 26), "%d m" % int(step), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1))


func _draw_player_arrow(c: Control, p: Vector2, yaw: float, col: Color) -> void:
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([p + fwd * 12.0, p - fwd * 7.0 + right * 7.0, p - fwd * 3.0, p - fwd * 7.0 - right * 7.0])
	c.draw_colored_polygon(pts, col)
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 1, 1), 1.5, true)


## Rennen-Einladung --------------------------------------------------------------

func on_invite(inv: Dictionary) -> void:
	snd.chime()
	if bot_mode:
		print("EINLADUNG bei %s: von %s, Feld %d" % [net.my_name, str(inv["name"]), int(inv["fid"])])
	if auto_accept:
		call_deferred("_bot_accept")


func _bot_accept() -> void:
	race.accept_invite()


## Nach dem Setzen in ein Rennfeld: Test-Bots bleiben dort stehen
func on_entered_field() -> void:
	if bot_mode:
		bot_drv = AI.new()
		bot_drv.setup(PackedVector2Array(), Vector2(bus.global_position.x, bus.global_position.z), bus.rotation.y, 15.0)
		bot_phase = "to_field"


## Buslinien -------------------------------------------------------------------

func _build_lines_panel() -> Control:
	var root := CenterContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	ui.add_child(root)
	var pc := PanelContainer.new()
	root.add_child(pc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(640, 0)
	vb.add_theme_constant_override("separation", 5)
	pc.add_child(vb)
	var t := Label.new()
	t.text = "Buslinie wählen"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", ACCENT)
	vb.add_child(t)
	var info := Label.new()
	info.text = "Der Bus wird an die Endhaltestelle gesetzt. Halte der Reihe nach anfahren,\nam Ende gibt es %d € Bonus und es geht in Gegenrichtung weiter." % int(ECON.LINE_BONUS)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 15)
	vb.add_child(info)
	for pr in lines.all_dirs():
		var b := Button.new()
		b.text = lines.label(int(pr[0]), int(pr[1]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 30)
		b.add_theme_font_size_override("font_size", 16)   # 5 Linien mit 10 Richtungen passen so auch bei 720 Pixeln Höhe
		b.add_theme_color_override("font_color", lines.color(int(pr[0])).lightened(0.35))
		b.pressed.connect(_start_line.bind(int(pr[0]), int(pr[1])))
		vb.add_child(b)
	var free := Button.new()
	free.text = "Freie Fahrt (zufällige Haltestellen)"
	free.custom_minimum_size = Vector2(0, 40)
	free.pressed.connect(_free_ride)
	vb.add_child(free)
	var back := Button.new()
	back.text = "Zurück (L oder Esc)"
	back.custom_minimum_size = Vector2(0, 40)
	back.pressed.connect(_close_lines)
	vb.add_child(back)
	return root


func _open_lines() -> void:
	state = ST_SHOP
	bus.controlled = false
	line_panel.visible = true


func _close_lines() -> void:
	if state != ST_SHOP:
		return
	state = ST_ROUND
	bus.controlled = true
	line_panel.visible = false


## Bus an eine Stelle setzen (Linienstart, Rennstart)
func place_bus(p: Vector3, yaw: float) -> void:
	bus.position = Vector3(p.x, 0.8, p.z)
	bus.rotation = Vector3(0.0, yaw, 0.0)
	bus.velocity = Vector3.ZERO
	bus.speed = 0.0
	bus.steer = 0.0
	bus.snap_to_ground()
	cam.global_position = bus.global_transform * Vector3(0.0, 5.0, 14.0)
	if bot_drv != null:
		bot_drv.pos = Vector2(p.x, p.z)
		bot_drv.yaw = yaw
		bot_drv.speed = 0.0


func _start_line(i: int, j: int) -> void:
	jobs.cancel()
	lines.start(i, j)
	_line_run_start()
	riders = 0
	var pose: Array = lines.start_pose()
	place_bus(pose[0], float(pose[1]))
	next_stop = -1
	clean = true
	bus.set_destination(lines.display_text())
	_line_beacon()
	traffic.update(0.0, bus.global_position)
	_close_lines()
	var tank_c: float = fuel.depot() if fuel.on else 0.0
	toast("Linie %s nach %s: nächster Halt %s%s" % [lines.ref(), lines.to_name(), lines.next_name(), "   (vollgetankt: %d €)" % int(ceilf(tank_c)) if tank_c >= 1.0 else ""])


## Alle Lackierungen in Reihen auf freiem Feld westlich der Stadt (x -4300, z 2000)
func _build_vehicle_gallery() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.11, 0.13)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(bg)
	var von: int = arg_gallery * 12
	for i in range(von, mini(von + 12, Models.LIST.size())):
		var k: int = i - von
		var tr := TextureRect.new()
		tr.texture = garage_panel.Showroom.thumbnail(self, i, arg_tuning if not arg_tuning.is_empty() else {}, Skins.LIST[(i * 7) % Skins.LIST.size()], Vector2i(312, 218))
		tr.position = Vector2(8 + (k % 4) * 318, 8 + int(k / 4) * 236)
		ui.add_child(tr)
		var lb: Label = _label(ui, 16)
		lb.text = "%s  (%s)" % [Models.name_of(i), Stats.klasse(i, {})]
		lb.position = tr.position + Vector2(8, 4)


## Menü oder Werkstatt für Screenshots öffnen
func _shot_view() -> void:
	match arg_view:
		"menue":
			_show_menu()
		"fahrzeuge":
			_open_garage(false)
		"lack", "lack:gold", "lack:diamant":
			_open_werkstatt()
			garage_panel._seite(4)
			if arg_view.contains(":"):
				garage_panel._skin(Skins.GOLD if arg_view.ends_with("gold") else Skins.DIAMANT)
		"plan":
			garage.save_plan("Mein Umbau")
			_open_werkstatt()
			garage_panel.plaene = true
			garage_panel._neu()
		"geplant":
			for q in [["motor", 7], ["reifen", 1], ["bremse", 2], ["spoiler", 2]]:
				garage.plan_part(bus.vehicle, q[0], q[1])
			_open_werkstatt()
			garage_panel._geplant_auf()
		_:
			_open_werkstatt()
			if arg_view.begins_with("seite"):
				garage_panel._seite(int(arg_view.substr(5)))
			elif arg_view.contains(":"):
				garage_panel._slot(arg_view.get_slice(":", 0))
				garage_panel._vorschau(int(arg_view.get_slice(":", 1)))
	garage_panel.buehne.yaw = garage_panel.buehne.goal_yaw
	garage_panel.buehne.pitch = garage_panel.buehne.goal_pitch


func _build_skin_gallery() -> void:
	for i in range(Skins.LIST.size()):
		var sk: Dictionary = Skins.LIST[i]
		var m: Dictionary = BusModel.make(sk)
		var root: Node3D = m["root"]
		add_child(root)
		root.position = Vector3(-4300.0 + float(i) * 15.0, Terrain.at(-4300.0 + float(i) * 15.0, 2000.0), 2000.0)
		root.rotation.y = PI * 0.5
		var lb := Label3D.new()
		lb.text = str(sk["name"]).replace("Modellreihe: ", "")
		lb.font_size = 48
		lb.pixel_size = 0.01
		lb.outline_size = 10
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = Vector3(0.0, 4.2, 0.0)
		root.add_child(lb)


## --linie=63 oder --linie=63/2 (zweite Richtung)
func _auto_line() -> void:
	var parts: PackedStringArray = arg_line.split("/")
	var want_dir: int = (int(parts[1]) - 1) if parts.size() > 1 else 0
	for pr in lines.all_dirs():
		if lines.ref(int(pr[0])) == parts[0] and int(pr[1]) == want_dir:
			_start_line(int(pr[0]), int(pr[1]))
			if bot_mode and park == Vector3.INF:
				# Bot fährt die Linie mit Halten ab (für Takt-Tests im LAN)
				bot_drv = AI.new()
				var pose: Array = lines.start_pose()
				var p0: Vector3 = pose[0]
				bot_drv.setup(lines.path, Vector2(p0.x, p0.z), float(pose[1]), 13.0)
				bot_drv.halts = lines.stop_xy.slice(1)
				bot_phase = "line"
			return
	print("Linie nicht gefunden: ", arg_line)


## Test: KI fährt eine Linienrichtung komplett ab und hält an jedem Halt (Simulationszeit)
func _sim_line(i: int, j: int) -> String:
	_start_line(i, j)
	var m0: float = money
	var runs0: int = line_runs
	var total: int = lines.total()
	var label: String = lines.label(i, j)
	var shown: String = lines.display_text()
	var drv = AI.new()
	var pose: Array = lines.start_pose()
	var p0: Vector3 = pose[0]
	drv.setup(lines.path, Vector2(p0.x, p0.z), float(pose[1]), 13.0)
	# Wegpunkte vor der Endhaltestelle überspringen
	var bi := 0
	var bd := 1.0e18
	for k in range(lines.path.size()):
		var dd: float = lines.path[k].distance_squared_to(Vector2(p0.x, p0.z))
		if dd < bd:
			bd = dd
			bi = k
	drv.idx = mini(bi + 1, lines.path.size() - 1)
	drv.halts = lines.stop_xy.slice(1)
	var dt := 1.0 / 30.0
	var t := 0.0
	var served := 0
	var idle := 0.0
	var max_off := 0.0
	while t < 5400.0 and line_runs == runs0:
		drv.step(dt)
		bus.global_position = Vector3(drv.pos.x, drv.y, drv.pos.y)
		bus.speed = drv.speed
		var before: int = lines.next
		_update_line(dt)
		if lines.next != before or line_runs != runs0:
			served += 1
		t += dt
		if drv.done:
			idle += dt
			if idle > 10.0:
				break
	var full: bool = line_runs > runs0
	var after: String = lines.display_text() if full else "-"
	if not full:
		print("  offen: nächster Halt %d %s, Abstand %.1f m, KI fertig %s, KI-Halt %d/%d, Weg %d/%d" % [lines.next, lines.next_name(),
			drv.pos.distance_to(lines.next_xy()), str(drv.done), drv.halt_i, drv.halts.size(), drv.idx, lines.path.size()])
	return "LINIE %s: Halte bedient %d von %d, Fahrzeit %.0f min, Geld +%.0f €, ganze Linie %s, Anzeige vorher „%s“, danach „%s“" % [
		label, served, total - 1, t / 60.0, money - m0, str(full), shown, after]


func _free_ride() -> void:
	lines.stop()
	next_stop = -1
	_pick_stop()
	_close_lines()
	toast("Freie Fahrt")


func _line_beacon() -> void:
	var nx: Vector2 = lines.next_xy()
	beacon.position = Vector3(nx.x, Terrain.at(nx.x, nx.y) + 30.0, nx.y)


func _update_line(dt: float) -> void:
	if not line_run.is_empty():
		line_run["el"] = float(line_run["el"]) + dt
	var k: int = lines.update(dt, Vector2(bus.global_position.x, bus.global_position.z), bus.speed)
	if k < 0:
		return
	var bi: Array = _board(1000 + k)
	if traffic.view and traffic.view.platforms:
		traffic.view.platforms.depart(city, lines.stop_xy[k], bi[1])
	var pay: float = _stop_pay(int(bi[1]))
	var tk: Array = _takt_partner()
	if not tk.is_empty():
		pay += ECON.TAKT_BONUS
		takt_count += 1
	money += pay
	stops_done += 1
	stat_add("stops", 1)
	snd.chime()
	clean = true
	var msg := "%s: +%d €  (Halt %d/%d, %d ein, Komfort %d %%)" % [lines.stop_names[k], int(pay), k + 1, lines.total(), int(bi[1]), int(comfort)]
	if not tk.is_empty():
		msg += "  ·  Takt mit %s (%d m): +%d €" % [str(tk[0]), int(tk[1]), int(ECON.TAKT_BONUS)]
		if bot_mode:
			print("TAKT %s: Halt %d, Takt mit %s, Abstand %d m, Bonus %d €" % [net.my_name, k + 1, str(tk[0]), int(tk[1]), int(ECON.TAKT_BONUS)])
	if lines.finished():
		_line_record()
		money += ECON.LINE_BONUS
		stat_add("lines", 1)
		line_runs += 1
		msg = "Linie %s geschafft! +%d € Bonus. Jetzt zurück nach %s." % [lines.ref(), int(ECON.LINE_BONUS), lines.dir_data(lines.li, lines.di)["from"]]
		if str(line_last.get("text", "")) != "":
			msg += "  " + str(line_last["text"])
		lines.turn_around()
		_line_run_start()
		riders = 0
		bus.set_destination(lines.display_text())
	toast(msg)
	_line_beacon()
	if not test_lines:
		save_now()


## Etappe 30: Linienfahrt messen (Zeit, Komfort, Unfälle) und in die Bestenliste
func _line_run_start() -> void:
	var dd: Dictionary = lines.dir_data(lines.li, lines.di)
	var km := 0.0
	for q in range(1, lines.path.size()):
		km += lines.path[q - 1].distance_to(lines.path[q]) / 1000.0
	line_run = {"el": 0.0, "csum": 0.0, "ct": 0.0, "imp": bus.impacts, "km": km,
		"key": "%s %s → %s" % [lines.ref(), str(dd.get("from", "")), lines.to_name()]}


func _line_record() -> void:
	if line_run.is_empty():
		return
	var secs: float = float(line_run["el"])
	var avg: float = float(line_run["csum"]) / float(line_run["ct"]) if float(line_run["ct"]) > 0.0 else comfort
	var safe: float = clampf(avg - 10.0 * float(bus.impacts - int(line_run["imp"])), 0.0, 100.0)
	var score: int = Records.line_score(secs, float(line_run["km"]), safe)
	var e := {"t": snappedf(secs, 0.1), "name": str(acc["name"]).substr(0, 20), "veh": int(bus.vehicle), "vn": str(garage.name_of(bus.vehicle)), "date": Records.today(),
		"score": score, "safe": snappedf(safe, 1.0)}
	var rank := 0
	if not no_save:
		var lkey: String = str(line_run["key"]) + (" (Freie Werkstatt)" if garage.is_free() else "")
		rank = Records.add("line", lkey, e)
		if lan:
			net.broadcast([NetScript.RECORD, "line", lkey, e])
	line_last = {"key": line_run["key"], "secs": secs, "safe": safe, "score": score, "rank": rank}
	print("LINIENWERTUNG %s: %s, Sicherheit %d %%, %d Punkte%s" % [str(line_run["key"]), Records.fmt_time(secs), int(safe), score, (", Platz %d" % rank) if rank > 0 else ""])
	toast("Linienwertung: %d Punkte (Zeit %s, Sicherheit %d %%)%s" % [score, Records.fmt_time(secs), int(safe), ("  ·  Platz %d" % rank) if rank > 0 else ""])
	# Perfekte Linie (Bus, zählt für Diamant): jeder Halt bedient, kein Unfall, Komfort im Schnitt mindestens 90 %
	line_last["perfekt"] = lines.skipped == 0 and bus.impacts == int(line_run["imp"]) and avg >= PERFECT_COMFORT
	if line_last["perfekt"] and Models.is_bus(bus.vehicle) and not garage.is_free():
		line_last["text"] = garage.add_perfect(bus.vehicle)
	line_run = {}


## Zielanzeige der Mitspieler-Busse (Linie aus ihrem Zustand)
func _update_remote_displays() -> void:
	for t in net.players:
		var pl: Dictionary = net.players[t]
		var code: int = int(pl.get("line", 0))
		if int(pl.get("line_shown", -1)) == code or not pl.has("model"):
			continue
		pl["line_shown"] = code
		var lb: Label3D = pl["model"]["display"]
		lb.text = lines.display_for(code) if code > 0 else "Sonderfahrt"


## Hauptschleife ------------------------------------------------------------------

func _process(dt: float) -> void:
	bus.wet = gfx.wetness
	bus.belag = belag.at(bus.global_position)
	run_t += dt
	if state == ST_ROUND or state == ST_PAUSE or state == ST_SHOP:
		if walk.walking or not walk.delivery.is_empty():
			race.field_block = 1.0
		if state == ST_ROUND and not walk.walking:
			yards.update_route(bus.position, traffic)
			_check_hits(dt)
			if fm_test == "":   # die Fahrtests messen ohne Flaschen
				pickups.update(dt, bus)
				fuel.update(dt, bus, race.is_racing() or not testfahrt.is_empty())
			if not testfahrt.is_empty():
				race.field_block = 1.0
			if not race.is_racing() and testfahrt.is_empty() and walk.delivery.is_empty():
				_update_comfort(dt)
				_update_target(dt)
			if bus.speed > 0.0:
				var m: float = bus.speed * dt
				money += ECON.PER_METER * m
				km_acc += m
				if km_acc > 100.0:
					stat_add("km", km_acc / 1000.0)
					km_acc = 0.0
			if bus.life <= 0.0 or (not walk.delivery.is_empty() and bus.motor_power() == 0.0):
				_tow_bus()
		race.update(dt)
	if lan:
		bus.set_meta("money", int(money))
		bus.set_meta("line", lines.code())
		net.poll(dt, bus)
		if net.session_full() and not full_warned:
			full_warned = true
			toast("Das LAN-Spiel ist voll (12 Spieler). Du fährst allein.")
		net.update_remotes(dt)
		_update_remote_displays()
		for h in net.check_bus_hits(bus, dt):
			bus.take_car_hit(float(h[1]), h[2])
			clean = false
			snd.crash(float(h[1]))
			toast("Zusammenstoß mit einem Mitspieler!")
			if bot_mode:
				print("BUSBUS %s (Nr %d) rechnet für beide: Relativtempo %.1f m/s, eigener Schaden %s" % [net.my_name, net.my_number, float(h[1]), str(bus.parts)])
	if bot_mode:
		_bot_update(dt)
		if not bot_custom.is_empty():
			var cf: int = race.add_custom(Vector2(bot_custom[0], bot_custom[1]), Vector2(bot_custom[2], bot_custom[3]), "Start", "Ziel", true)
			bot_custom = []
			print("BOT %s: eigene Strecke angelegt, Feld %d" % [net.my_name, cf])
			if cf > 0:
				race._enter_field(cf)
		if bot_motor_broken:
			bot_motor_broken = false
			bus.parts["motor"] = 95.0
			bus.damage_part("motor", 0.0)
			print("BOT %s: Motor kaputt (95 %%), wartet aufs Abschleppen" % net.my_name)
		if tow_after > 0.0 and run_t >= tow_after and net.player_count() > 1 and fmod(run_t, 1.0) < dt:
			_try_tow()
		if invite_after > 0.0 and run_t >= invite_after and net.player_count() > 1:
			invite_after = -1.0
			race.send_invite()
	var paused: bool = state == ST_PAUSE and not lan
	if not paused:
		if traffic.view and traffic.view.platforms:
			var crowd_limit := mini([6,12,18,22,24][gfx.quality], ceili(traffic.target_peds * 0.2))
			traffic.view.platforms.update(dt, city, walk.player().position, crowd_limit, gfx.wetness > 0.5)
		traffic.update(dt, walk.player().position)
	_update_nitro_fx(dt)
	_update_camera(dt)
	gfx.update(dt, cam.global_position)
	night_t -= dt
	if night_t <= 0.0:
		night_t = 1.0
		bus.set_night(gfx.night, true)
		Veh.set_night(gfx.night)
	snd.update(dt, bus)
	# Vollbild-Menüs verdecken die Stadt: dann muss sie nicht gezeichnet werden
	var voll: bool = menu_panel.visible or garage_panel.visible
	if get_viewport().disable_3d != voll:
		get_viewport().disable_3d = voll
	_update_maps(dt)
	_update_hud(dt)
	save_t -= dt
	if save_t <= 0.0:
		save_t = 20.0
		if state != ST_MENU:
			save_now()
	_bench(dt)
	_stats(dt)


func _update_camera(dt: float) -> void:
	if walk.walking:
		walk.camera(cam)
		return
	if not shot_cam.is_empty():
		if shot_cam.size() > 2:
			cam.global_position = bus.global_transform * (shot_cam[0] as Vector3)
			cam.look_at(bus.global_transform * (shot_cam[1] as Vector3), Vector3.UP)
		else:
			cam.global_position = shot_cam[0]
			cam.look_at(shot_cam[1], Vector3.UP)
		return
	if look_tram and not traffic.trams.is_empty():
		var tn: Node3D = traffic.trams[0]["sections"][1]
		cam.global_position = tn.global_transform * Vector3(14.0, 6.0, 8.0)
		cam.look_at(tn.global_position + Vector3(0, 1.5, 0), Vector3.UP)
		return
	_update_look(dt)
	var bt: Transform3D = bus.global_transform
	var kmh: float = absf(bus.speed) * 3.6
	bus.set_cockpit(cam_mode == 2)
	var kick2: float = nitro_kick * nitro_kick
	if cam_mode == 2:
		# Auge und Cockpit teilen den Aufbau. Auch beim Wanken, bei Steigung
		# und Tieferlegung bleibt der Blick mittig hinter der Lenksäule.
		var cab: Transform3D = bus.model_root.global_transform
		var eye: Vector3 = bus.model["cam_eye"]
		var gaze := Vector3.FORWARD.rotated(Vector3.RIGHT,-deg_to_rad(float(bus.model["cam_pitch"])))
		cam.global_position = cab * (eye + Vector3.BACK*(0.022*nitro_fx + 0.024*kick2))
		cam.look_at(cam.global_position + cab.basis*_look_turn(gaze), cab.basis.y)
		cam.fov = 69.0 + 9.0 * nitro_fx + 5.0 * kick2 + 4.0 * super_k
		cam.near = 0.045
		if bus.cockpit:
			bus.cockpit.update(self,dt,state == ST_PAUSE and not lan)
		_cam_shake(dt, kmh, 0.6)
		return
	cam.near = 0.25
	var cs: float = float(bus.model["chase"])    # Auto: Kamera näher und niedriger
	var off := (Vector3(0.0, 4.4, 13.0) if cam_mode == 0 else Vector3(0.0, 9.0, 24.0)) * cs * cam_zoom
	off.z += kmh * 0.012 + nitro_fx * 2.0 + kick2 * 3.0
	off = _look_orbit(off)
	var target: Vector3 = bt * off
	# Kamera nicht in Hauswände stecken lassen
	var from: Vector3 = bus.global_position + Vector3(0, 2.5 * cs, 0)
	var q := PhysicsRayQueryParameters3D.create(from, target)
	q.exclude = [bus.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		target = from.lerp(hit["position"], 0.9)
	# Kamera nicht unter das Gelände (bergab steigt der Hang hinter dem Bus an)
	target.y = maxf(target.y, Terrain.surface(target.x, target.z, bus.global_position.y + 2.0) + 1.5)
	cam.global_position = cam.global_position.lerp(target, clampf(dt * 6.0, 0.0, 1.0))
	# Blickpunkt vor dem Fahrzeug, beim Kreisen mitgedreht (von vorn schaut man nach hinten)
	var look: Vector3 = bus.global_position + Vector3(0.0, 1.8 * cs, 0.0) - bt.basis.z.rotated(Vector3.UP, look_yaw) * 5.0 * cs
	cam.look_at(look, Vector3.UP)
	fov_base = lerpf(fov_base, 68.0 + clampf(kmh - 60.0, 0.0, 90.0) * 0.12 + nitro_fx * 14.0 + super_k * 6.0, clampf(dt * 2.5, 0.0, 1.0))
	cam.fov = minf(fov_base + kick2 * 9.0, 100.0)
	_cam_shake(dt, kmh, 1.0)


## Freie Kamera (Etappe 19): rechte Maustaste umschauen, Mausrad Abstand.
## Gibt true zurück, wenn das Ereignis hier verbraucht wurde.
func _look_input(event: InputEvent) -> bool:
	var active: bool = state == ST_ROUND and not big_map
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and active:
				look_drag = true
				look_to = Vector2(look_yaw, look_pitch)
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				return true
			if not mb.pressed and look_drag:
				_end_look()
				return true
		elif active and not walk.walking and mb.pressed and cam_mode != 2 and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			cam_zoom = clampf(cam_zoom * (0.9 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.9), ZOOM_MIN, ZOOM_MAX)
			acc["settings"]["cam_zoom"] = cam_zoom
			return true
	elif event is InputEventMouseMotion and look_drag:
		var mm: InputEventMouseMotion = event
		if walk.walking:
			walk.look(mm.screen_relative)
			return true
		# screen_relative: echte Bildpunkte, unabhängig von Fenstergröße und Skalierung
		look_to.x -= mm.screen_relative.x * LOOK_SENS
		look_to.y = clampf(look_to.y - mm.screen_relative.y * LOOK_SENS, deg_to_rad(-50.0), deg_to_rad(35.0))
		if cam_mode == 2:
			look_to.x = clampf(look_to.x, -LOOK_COCKPIT, LOOK_COCKPIT)
		return true
	return false


## Umschauen beenden: Maus wieder frei, die Kamera dreht sanft nach vorn zurück
func _end_look() -> void:
	look_drag = false
	look_to = Vector2.ZERO
	look_yaw = wrapf(look_yaw, -PI, PI)   # nach ganzen Runden um das Fahrzeug den kurzen Weg zurück
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Drehung und Neigung nachführen: der Maus schnell folgen, Q/E und Zurückdrehen sanft
func _update_look(dt: float) -> void:
	if look_fixed != Vector2.INF:
		look_yaw = look_fixed.x
		look_pitch = look_fixed.y
		return
	if look_drag and (state != ST_ROUND or big_map or not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		_end_look()
	var to: Vector2 = look_to
	var rate := 18.0
	if not look_drag:
		var side := 0.0
		if state == ST_ROUND and not chat_open and not big_map:
			side = Input.get_action_strength("look_left") - Input.get_action_strength("look_right")
		to = Vector2(side * LOOK_PEEK, 0.0)
		rate = 7.0 if side != 0.0 else 4.0
	var k: float = clampf(dt * rate, 0.0, 1.0)
	look_yaw = lerpf(look_yaw, to.x, k)
	look_pitch = lerpf(look_pitch, to.y, k)


## Fahrerplatz: Blickrichtung um die Hochachse drehen (Kopf drehen) und neigen
func _look_turn(d: Vector3) -> Vector3:
	if absf(look_yaw) < 0.0001 and absf(look_pitch) < 0.0001:
		return d
	d = d.rotated(Vector3.UP, look_yaw)
	var right: Vector3 = d.cross(Vector3.UP)
	if right.length_squared() > 0.0001:
		d = d.rotated(right.normalized(), look_pitch)
	return d


## Hinter dem Fahrzeug: Kamera um das Fahrzeug kreisen lassen. Neigung nach oben senkt die Kamera.
func _look_orbit(off: Vector3) -> Vector3:
	if absf(look_yaw) < 0.0001 and absf(look_pitch) < 0.0001:
		return off
	var dist: float = Vector2(off.y, off.z).length()
	var elev: float = clampf(atan2(off.y, off.z) - look_pitch, deg_to_rad(4.0), deg_to_rad(70.0))
	return Vector3(0.0, sin(elev) * dist, cos(elev) * dist).rotated(Vector3.UP, look_yaw)


## Leichtes Zittern der Kamera bei Nitro, kräftiger Ruck beim Zünden
func _cam_shake(dt: float, kmh: float, k: float) -> void:
	var amp: float = deg_to_rad(0.35) * nitro_fx * clampf(kmh / 100.0, 0.3, 1.0) + deg_to_rad(1.3) * nitro_kick * nitro_kick
	amp += deg_to_rad(0.09) * bus.rumpeln
	amp *= k
	if amp < 0.0001:
		return
	shake_t += dt
	cam.rotate_object_local(Vector3.RIGHT, amp * (sin(shake_t * 37.0) * 0.6 + sin(shake_t * 61.0 + 1.3) * 0.4))
	cam.rotate_object_local(Vector3.UP, amp * 0.7 * (sin(shake_t * 43.0 + 0.7) * 0.6 + sin(shake_t * 71.0) * 0.4))


func _update_nitro_fx(dt: float) -> void:
	if bus.ignitions != seen_ign:
		seen_ign = bus.ignitions
		nitro_kick = 1.0
		snd.whoosh()
		var ik: float = bus.ignite_kmh
		if bus.supers == seen_supers and ik >= 10.0 and ik <= 30.0:
			toast("Zündung bei %d km/h. Extra-Turbo gibt es bei %d bis %d km/h." % [roundi(ik), roundi(bus.SWEET_LO * 3.6), roundi(bus.SWEET_HI * 3.6)])
	if bus.supers != seen_supers:
		seen_supers = bus.supers
		perfect_t = 2.0
		nitro_kick = 1.0
		snd.super_turbo()
	if force_turbo_fx:
		bus.super_t = 1.0
		perfect_t = 2.0
	perfect_t = maxf(0.0, perfect_t - dt)
	lbl_perfect.visible = perfect_t > 0.0 and state != ST_MENU
	if lbl_perfect.visible:
		lbl_perfect.modulate.a = clampf(perfect_t, 0.0, 1.0)
	super_k = move_toward(super_k, 1.0 if bus.super_t > 0.0 else 0.0, dt * 3.0)
	bus.force_fx = force_nitro_fx
	var goal: float = 1.0 if (bus.boost_on or force_nitro_fx) else 0.0
	nitro_fx = move_toward(nitro_fx, goal, dt * (4.0 if goal > nitro_fx else 1.6))
	nitro_kick = maxf(0.0, nitro_kick - dt * 1.8)
	var on: bool = nitro_fx > 0.01 or nitro_kick > 0.01
	fx_rect.visible = on and not big_map
	if on:
		var spd_k: float = 1.0 if force_nitro_fx else clampf(absf(bus.speed) / 25.0, 0.45, 1.0)
		fx_mat.set_shader_parameter("intensity", nitro_fx * spd_k)
		fx_mat.set_shader_parameter("flash", nitro_kick * nitro_kick)
		var vs: Vector2 = get_viewport().get_visible_rect().size
		fx_mat.set_shader_parameter("aspect", vs.x / maxf(vs.y, 1.0))


func _update_maps(dt: float) -> void:
	var bp: Vector3 = walk.player().position
	mini_cam.global_position = Vector3(bp.x, 400.0, bp.z)
	mini_cam.rotation = Vector3(-PI / 2.0, walk.player().rotation.y, 0.0)
	mini_cam.size = lerpf(mini_cam.size, 90.0 if walk.walking else 260.0 + absf(bus.speed) * 6.0, clampf(dt * 3, 0.0, 1.0))
	mini_over.queue_redraw()
	if big_map:
		if map_dirty:
			map_dirty = false
			_layout_map()
			var px: int = int(clampf(big_rect.size.x, 256.0, 1400.0))
			big_vp.size = Vector2i(px, px)
			big_cam.size = map_size
			big_cam.global_position = Vector3(map_center.x, 3000.0, map_center.y)
			big_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		big_over.queue_redraw()


func _check_hits(dt: float) -> void:
	var inv: Transform3D = bus.global_transform.affine_inverse()
	if bus.impacts != seen_impacts:
		seen_impacts = bus.impacts
		clean = false
	for c in traffic.cars:
		c["cd"] = maxf(0.0, float(c["cd"]) - dt)
		if float(c["cd"]) > 0.0:
			continue
		var lp: Vector3 = inv * c["xf"].origin
		if absf(lp.y) < TrafficScript.LEVEL_GAP and absf(lp.x) < bus.hit_x and absf(lp.z) < bus.hit_z:
			c["cd"] = 2.0
			bus.take_car_hit(bus.speed - float(c["v"]), lp)
			clean = false
			snd.crash(absf(bus.speed - float(c["v"])))
			toast("Autounfall! Dein Fahrzeug ist beschädigt")
	var bxf: Transform3D = bus.global_transform
	for tr in traffic.trams:
		tr["cd"] = maxf(0.0, float(tr["cd"]) - dt)
		if float(tr["cd"]) > 0.0:
			continue
		for sec in tr["sections"]:
			var sn: Node3D = sec
			if absf(sn.global_position.y - bxf.origin.y) >= TrafficScript.LEVEL_GAP or sn.global_position.distance_to(bxf.origin) > 14.0:
				continue
			if net._obb_overlap(bxf, sn.global_transform, bus.half_ext, 0.1, Vector2(1.3, 5.6)):
				tr["cd"] = 2.0
				var rel: float = absf(bus.speed) + float(tr["v"]) * 0.5
				if rel > 1.0:
					bus.take_car_hit(rel * 1.4, inv * sn.global_position)
					clean = false
					snd.crash(rel)
					toast("Zusammenstoß mit der Straßenbahn!")
				break
	traffic.check_ped_hits(inv, bus.ped_x, bus.ped_z, bus.speed)


func _pick_stop() -> void:
	var here := Vector2(bus.global_position.x, bus.global_position.z)
	var cands: Array = []
	for i in range(city.stop_pos.size()):
		var p: Vector3 = city.stop_pos[i]
		var d: float = here.distance_to(Vector2(p.x, p.z))
		if d > 250.0 and d < 1500.0 and i != next_stop:
			cands.append(i)
	if cands.is_empty():
		next_stop = randi() % city.stop_pos.size()
	else:
		next_stop = cands[randi() % cands.size()]
	dwell = 0.0
	var tp: Vector3 = city.stop_pos[next_stop]
	beacon.position = Vector3(tp.x, tp.y + 30.0, tp.z)
	bus.set_destination(str(city.stop_names[next_stop]))


func _job_beacon() -> void:
	if not jobs.active:
		return
	var tp: Vector3 = city.stop_pos[jobs.target()]
	beacon.position = Vector3(tp.x, tp.y + 30.0, tp.z)
	bus.set_destination("Auftrag " + JobsScript.SCHOOL_NAME)


func _update_job(dt: float) -> void:
	var r: Dictionary = jobs.update(dt, bus.global_position, bus.speed, comfort, clean)
	if r.is_empty():
		return
	snd.chime()
	if str(r["event"]) == "pickup":
		riders = mini(jobs.pupils + riders, seats_n)
		clean = true
		_job_beacon()
	else:
		money += float(r["pay"])
		riders = 0
		stat_add("jobs", 1)
		save_now()
		_pick_stop()
	toast(str(r["text"]))


func _update_target(dt: float) -> void:
	if jobs.active:
		_update_job(dt)
		return
	if lines.active:
		_update_line(dt)
		return
	if next_stop < 0:
		_pick_stop()
		return
	var tp: Vector3 = city.stop_pos[next_stop]
	var d: float = Vector2(bus.global_position.x - tp.x, bus.global_position.z - tp.z).length()
	if d < STOP_RADIUS and absf(bus.speed) < STOP_SPEED:
		dwell += dt
		if dwell >= STOP_TIME * float(bus.fx["dwell"]):
			_stop_done()
	else:
		dwell = 0.0


## Fahrgäste am Halt: einige steigen aus, die Wartenden steigen ein (so viele Plätze frei sind)
func _board(key: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + stops_done * 7919
	var out: int = mini(riders, int(round(float(riders) * rng.randf_range(0.15, 0.45))))
	riders -= out
	var wait: int = int(waiting.get(key, rng.randi_range(0, 8)))
	waiting.erase(key)
	var cap: int = seats_n
	var inn: int = mini(wait, cap - riders)
	riders += inn
	return [out, inn]


## Bonus am Halt nach Komfort (ohne Unfall seit dem letzten Halt), dazu Fahrgeld je Einsteiger
func _stop_pay(inn: int) -> float:
	var bonus: float = round(ECON.STOP_BONUS * comfort / 100.0) if clean else 0.0
	return ECON.STOP_PAY + bonus + ECON.FARE * float(inn)


## Komfort aus Bremsen, Kurven, Unfällen und Drift (nur ohne Rennen)
func _update_comfort(dt: float) -> void:
	if dt <= 0.0:
		return
	var pen := 0.0
	var dec: float = -bus.long_acc * signf(bus.speed) if absf(bus.speed) > 0.3 else 0.0
	if dec > COMFORT_BRAKE:
		pen += (dec - COMFORT_BRAKE) * 6.0 * dt
	var lat: float = absf(bus.lat_acc)
	if lat > COMFORT_LAT:
		pen += (lat - COMFORT_LAT) * 8.0 * dt
	if bus.drifting:
		pen += COMFORT_DRIFT * dt
	if bus.belag == Belag.KOPFSTEIN:
		pen += maxf(0.0, absf(bus.speed) * 3.6 - COBBLE_KMH) * COMFORT_COBBLE * dt
	pen *= float(bus.fx["rough"])   # Etappe 35: Sportteile machen die Fahrt unruhiger
	if bus.impacts != comfort_imp:
		pen += COMFORT_HIT * float(bus.impacts - comfort_imp)
		comfort_imp = bus.impacts
	comfort = clampf(comfort - pen + (COMFORT_BACK * dt if pen <= 0.0 else 0.0), 0.0, 100.0)
	if not line_run.is_empty():
		line_run["csum"] = float(line_run["csum"]) + comfort * dt
		line_run["ct"] = float(line_run["ct"]) + dt


func _stop_done() -> void:
	var bi: Array = _board(next_stop)
	if traffic.view and traffic.view.platforms:
		var stop: Vector3 = city.stop_pos[next_stop]
		traffic.view.platforms.depart(city, Vector2(stop.x,stop.z), bi[1])
	var pay: float = _stop_pay(int(bi[1]))
	money += pay
	stops_done += 1
	stat_add("stops", 1)
	snd.chime()
	toast("%s erledigt: +%d €   (%d aus, %d ein, Komfort %d %%)" % [city.stop_names[next_stop], int(pay), int(bi[0]), int(bi[1]), int(comfort)])
	clean = true
	_pick_stop()
	save_now()


func _update_hud(dt: float) -> void:
	var playing: bool = state == ST_ROUND or state == ST_PAUSE or state == ST_SHOP
	for n in [top_box, speedo, dmg_icon, life_bar, mini_rect, mini_over, lbl_street, lbl_hint]:
		(n as CanvasItem).visible = playing
	# Die Anzeigen im Fahrzeug ersetzen in der Frontansicht den großen HUD-Tacho.
	var im_wagen: bool = not walk.walking and cam_mode == 2 and bus.cockpit != null
	if im_wagen:
		speedo.visible = playing and (absf(look_yaw) > 0.52 or absf(look_pitch) > 0.28)
		lbl_hint.visible = false
		lbl_street.visible = false
	# Die Karte bleibt links vom Lenkrad. Beim Umschauen braucht der HUD-Tacho diesen Platz.
	var map_left := im_wagen and playing and not speedo.visible
	if (mini_rect.anchor_left == 0.0) != map_left:
		for item in [mini_rect,mini_over]:
			if map_left:
				_anchor(item,0,1,0,1,14,-222,222,-14)
			else:
				_anchor(item,1,1,1,1,-254,-254,-14,-14)
	beacon.visible = playing and (next_stop >= 0 or lines.active) and not race.is_racing() and yards.target < 0 and not walk.walking
	toast_t = maxf(0.0, toast_t - dt)
	lbl_toast.modulate.a = clampf(toast_t, 0.0, 1.0)
	lbl_money.text = "%s €" % _fmt_money(money)
	var s: Dictionary = acc["stats"]
	lbl_stops.text = "Haltestellen heute: %d   gesamt: %d   Fahrgäste %d   Komfort %d %%" % [stops_done, int(s["stops"]), riders, int(comfort)]
	lbl_stops.text += "   Klasse %s%s" % [my_klasse, "  (Freie Werkstatt)" if garage.is_free() else ""]
	if lan:
		lbl_stops.text += "   LAN: %d Spieler%s" % [net.player_count(), ("  Nr. %d" % net.my_number) if net.my_number > 0 else ""]
	if race.is_racing():
		lbl_target.text = "Rennen: Ziel " + race.finish_name
	elif state != ST_MENU and jobs.active:
		lbl_target.text = jobs.hud_text(bus.global_position)
	elif state != ST_MENU and lines.active:
		var bp2 := Vector2(bus.global_position.x, bus.global_position.z)
		if lines.holding(bp2, bus.speed):
			lbl_target.text = "Halten ... %.1f s" % maxf(0.0, lines.TIME - lines.dwell)
		else:
			lbl_target.text = "Linie %s → %s   Halt %d/%d: %s  (%s)" % [lines.ref(), lines.to_name(), lines.next + 1, lines.total(),
				lines.next_name(), _fmt_dist(bp2.distance_to(lines.next_xy()))]
	elif state != ST_MENU and next_stop >= 0:
		var tp: Vector3 = city.stop_pos[next_stop]
		var d: float = Vector2(bus.global_position.x - tp.x, bus.global_position.z - tp.z).length()
		lbl_target.text = "Ziel: %s  (%s)" % [city.stop_names[next_stop], _fmt_dist(d)]
		if d < STOP_RADIUS and absf(bus.speed) < STOP_SPEED:
			lbl_target.text = "Halten ... %.1f s" % maxf(0.0, STOP_TIME - dwell)
	lbl_race.text = race.hud_text() if playing else ""
	if playing and lbl_race.text == "":
		if not testfahrt.is_empty():
			lbl_race.text = "PROBEFAHRT   T oder Esc = zurück in die Werkstatt"
		elif fuel.filling:
			lbl_race.text = "%s ... %d %%   %d €" % ["Lädt" if fuel.strom else "Tankt", int(fuel.level * 100.0), int(ceilf(fuel.paid))]
		elif fuel.near >= 0 and (int(fuel.orte[fuel.near][1]) == 1) == fuel.strom and fuel.level < 0.98:
			lbl_race.text = "%s: anhalten und F drücken (voll: %d €)" % ["Ladesäule" if fuel.strom else "Tankstelle", int(ceilf(fuel.price_full()))]
	if playing:
		_street_hud()
	lbl_fps.visible = fps_on
	if fps_on:
		lbl_fps.text = "%d FPS   %d Autos   %d Fußgänger" % [Engine.get_frames_per_second(), traffic.cars.size(), traffic.peds.size()]
		if lan:
			lbl_fps.text += "   Netz %.1f / %.1f kB/s" % [net.kbps_out, net.kbps_in]
	dmg_icon.queue_redraw()
	life_bar.value = bus.life
	var fill: StyleBoxFlat = life_bar.get_theme_stylebox("fill")
	fill.bg_color = Color(0.3, 0.85, 0.4).lerp(Color(0.9, 0.25, 0.2), clampf((100.0 - bus.life) / 70.0, 0.0, 1.0))
	if speedo.visible:
		speedo.queue_redraw()
	street_t -= dt
	if street_t <= 0.0:
		street_t = 0.4
		lbl_street.text = city.street_at(walk.player().position)
	var now := Time.get_ticks_msec()
	var txt := ""
	for l in chat_lines:
		if now - int(l[0]) < 15000 or chat_open:
			txt += str(l[1]) + "\n"
	lbl_chat.text = txt
	player_list.visible = list_open and lan
	if player_list.visible:
		var pt := "Spieler im LAN\n\n%d  %s (du)  %s €\n" % [net.my_number, net.my_name, _fmt_money(money)]
		var arr: Array = []
		for t in net.players:
			arr.append(net.players[t])
		arr.sort_custom(func(a, b): return int(a["number"]) < int(b["number"]))
		for pl in arr:
			pt += "%d  %s  %s €\n" % [int(pl["number"]), str(pl["name"]), _fmt_money(float(pl["money"]))]
		player_list.text = pt


func _street_hud() -> void:
	lbl_hint.text = "G Aussteigen   T Werkstatt   V Werkstatt suchen   M Karte   L Linie   C Kamera   Esc Menü"
	if walk.walking:
		speedo.hide()
		dmg_icon.hide()
		life_bar.hide()
		lbl_hint.text = "WASD Gehen   Shift Rennen   Q/E oder rechte Maus Drehen   G Fahrzeug   R Zurück"
		lbl_race.text = ""
		lbl_stops.text = "Zu Fuß   ·   %s in %s" % [Models.name_of(bus.vehicle), _fmt_dist(walk.position.distance_to(bus.position))]
		var car := walk.nearest_car(120.0)
		if not car.is_empty():
			var dist := Vector2(walk.position.x, walk.position.z).distance_to(car[1])
			var title := Models.name_of(walk.car_model(car))
			lbl_target.text = "G   %s klauen" % title if dist < walk.RANGE else "%s · %s   (weißer Punkt)" % [title, _fmt_dist(dist)]
			if walk.near_own() and dist > walk.RANGE:
				lbl_target.text += "   ·   G Einsteigen"
		else:
			lbl_target.text = "G   Einsteigen" if walk.near_own() else "Gelber Punkt · Dein Fahrzeug"
		return
	if race.is_racing() or not testfahrt.is_empty():
		return
	if not walk.delivery.is_empty():
		lbl_stops.text = "Überführung   ·   " + Models.name_of(bus.vehicle)
		lbl_hint.text = "T Einlagern   M Karte   V Nächste Werkstatt   G Aussteigen   R Überführung abbrechen"
	if yards.target >= 0:
		var site: Array = yards.SITES[yards.target]
		lbl_target.text = "Werkstatt · %s  (%s)" % [site[3], _fmt_dist(bus.position.distance_to(yards.road_points[yards.target]))]
	if yards.at_site(bus.position) and not fuel.filling:
		lbl_target.text = "T   Auto einlagern" if not walk.delivery.is_empty() else "T   Werkstatt und Garage"
		if absf(bus.speed) > 0.3:
			lbl_target.text = "Werkstatt · Zum Öffnen anhalten"


func _fmt_money(v: float) -> String:
	var n: int = int(v)
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _fmt_dist(d: float) -> String:
	if d >= 1000.0:
		return "%.1f km" % (d / 1000.0)
	return "%d m" % int(d)


## Bots und Messungen (Etappe 13) ----------------------------------------------------

func _bot_start() -> void:
	bus.set_physics_process(false)
	var nm: String = arg_name if arg_name != "" else "Bot %d" % (randi() % 900 + 100)
	acc["name"] = nm
	money = 5000.0
	var err: String = net.start(nm, Skins.pack(Skins.LIST[randi() % Skins.LIST.size()]))
	if err != "":
		print("BOT Fehler: ", err)
		_finish_game()
		return
	lan = true
	state = ST_ROUND
	bus.controlled = false
	var sp: Array = city.spawn_point(randi())
	bus.global_position = sp[0]
	bus.rotation.y = float(sp[1])
	if at_field:
		var f: Vector3 = race.fields[clampi(arg_field - 1, 0, race.fields.size() - 1)]["pos"]
		bus.global_position = f + (Vector3.ZERO if no_jitter else Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0)))
	bot_phase = "to_field"
	_bot_route_to_field()
	get_tree().create_timer(6.0).timeout.connect(func(): net.send_chat("Hallo von %s" % nm))
	print("BOT %s gestartet, Spielport %d, Suchport %d" % [nm, net.game_port, net.disc_port])


func _bot_route_to_field() -> void:
	var f: Vector3 = race.fields[clampi(arg_field - 1, 0, race.fields.size() - 1)]["pos"]
	var jitter := Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))
	var from := Vector2(bus.global_position.x, bus.global_position.z)
	var path: PackedVector2Array = AI.find_path(traffic, from, Vector2(f.x, f.z), 1)
	path.append(Vector2(f.x, f.z) + jitter)
	bot_drv = AI.new()
	bot_drv.setup(path, from, bus.rotation.y, 18.0)


func _bot_update(dt: float) -> void:
	if park != Vector3.INF:
		bus.global_position = park
		bus.rotation.y = 0.6
		bus.speed = 0.0
		return
	if bot_drv == null:
		return
	match bot_phase:
		"to_field":
			if bot_drv.done and absf(bot_drv.speed) < 0.1:
				bot_phase = "wait"
				print("BOT %s wartet im Feld %d" % [net.my_name, arg_field])
		"wait":
			if race.state == race.RUN:
				bot_phase = "race"
				bot_drv = AI.new()
				bot_drv.setup(race.route, Vector2(bus.global_position.x, bus.global_position.z), bus.rotation.y, randf_range(15.0, 19.0))
		"race":
			if not race.is_racing():
				bot_phase = "to_field"
				_bot_route_to_field()
	if race.state == race.RUN and not race.race.is_empty():
		var t_run: float = float(net.now_ms() - race._local_start_ms()) / 1000.0
		var am_host: bool = int(race.race.get("host", 0)) == net.my_token
		if (leave_host >= 0.0 and am_host and t_run > leave_host) or (leave_race >= 0.0 and not am_host and t_run > leave_race):
			print("BOT %s verlässt das Spiel mitten im Rennen (Rennhost: %s)" % [net.my_name, str(am_host)])
			_stats_print()
			net.stop()
			_finish_game()
			bot_drv = null
			return
	if race.state == race.COUNT or race.state == race.SYNC:
		bot_drv.speed = 0.0
	else:
		bot_drv.step(dt)
	bus.global_position = Vector3(bot_drv.pos.x, bot_drv.y, bot_drv.pos.y)
	bus.rotation.y = bot_drv.yaw
	bus.speed = bot_drv.speed
	bus.steer = bot_drv.steer


func _stats(dt: float) -> void:
	frame_times.append(dt)
	if arg_quit > 0.0 and run_t >= arg_quit:
		_stats_print()
		net.stop()
		_finish_game()
		arg_quit = 0.0
		return
	if stats_every <= 0.0:
		return
	stats_t += dt
	if stats_t >= stats_every:
		stats_t = 0.0
		_stats_print()


func _stats_print() -> void:
	var n: int = frame_times.size()
	var avg := 0.0
	var mx := 0.0
	for t in frame_times:
		avg += t
		mx = maxf(mx, t)
	avg /= maxf(1.0, float(n))
	frame_times.clear()
	print("STATS %s t=%.0f s  Spieler=%d  Nr=%d  Bild Ø %.1f ms max %.1f ms  Netz aus %.2f kB/s ein %.2f kB/s  Rennen=%d  Feld=%d  Geld=%d  Pos=(%.0f,%.0f)" % [
		net.my_name if lan else "-", run_t, net.player_count() if lan else 1, net.my_number, avg * 1000.0, mx * 1000.0,
		net.kbps_out, net.kbps_in, race.state, race.my_field, int(money), bus.global_position.x, bus.global_position.z])
	if lan:
		var seen: Array = []
		for t in net.players:
			var pl: Dictionary = net.players[t]
			if pl.has("model"):
				seen.append("%s: %s (Fahrzeug %d, Box z %.1f)" % [pl["name"], (pl["model"]["display"] as Label3D).text, int(pl.get("veh", 0)), (pl["model"]["box"] as Vector3).z])
		print("ANZEIGEN bei %s (eigene: %s): %s" % [net.my_name, bus.display.text if bus.display else "", ", ".join(seen)])


## Tests (Simulationszeit) --------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if fm_test == "":
		return
	if fm_test == "build_start":
		fm_test = ""
		var btest := preload("res://test_baukasten.gd").new()
		_finish_game(btest.run(self))
		return
	if fm_test == "belag_start":
		fm_test = ""
		var gtest := preload("res://test_belag.gd").new()
		_finish_game(gtest.run(self))
		return
	if fm_test == "walk_start":
		fm_test = ""
		var test := preload("res://test_freilauf.gd").new()
		var result = await test.run(self)
		_finish_game(int(result) if result is int else 1)
		return
	if fm_test == "shop_start":
		fm_test = ""
		var stest := preload("res://test_werkstatt.gd").new()
		var sr = await stest.run(self)
		_finish_game(int(sr) if sr is int else 1)
		return
	if fm_test == "pickups_start":
		fm_test = ""
		var ptest := preload("res://test_pickups.gd").new()
		_finish_game(ptest.run(self))
		return
	if fm_test == "traffic_start":
		fm_test = ""
		var test := preload("res://test_traffic.gd").new()
		_finish_game(test.run(self))
		return
	if fm_test == "dmg_start":
		_start_round()
		bus.global_position = Vector3(-4200.0, 0.5, 0.0)
		bus.rotation.y = 0.0
		bus.speed = 0.0
		bus.take_car_hit(10.0, Vector3(0.0, 0.0, -4.0))
		print("SCHADEN Auffahrunfall von vorn (Relativtempo 10 m/s): %s, Leben %.1f" % [str(bus.parts), bus.life])
		bus.damage_part("heck", 60.0)
		print("SCHADEN Heck zusätzlich -60: Bremsfaktor %.2f, Motorleistung %.2f, Lenkfaktor %.2f" % [bus.brake_factor(), bus.motor_power(), bus.steer_factor()])
		bus.speed = 13.89
		Input.action_press("brake")
		_fm_next("dmg_brake")
		return
	if fm_test == "start":
		_start_round()
		bus.global_position = Vector3(-4200.0, 0.5, 0.0)
		bus.rotation.y = 0.0
		bus.speed = 0.0
		Input.action_press("gas")
		_fm_next("accel")
		return
	if fm_test == "geld_start":
		_start_round()
		bus.global_position = Vector3(-4200.0, 0.5, 0.0)
		bus.rotation.y = 0.0
		bus.speed = 13.89
		Input.action_press("gas")
		fm_money0 = money
		_fm_next("geld_go")
		return
	if fm_test == "fields_start":
		# Alle Rennfelder: Lage, Weg zum Ziel, KI fährt ihn ab (Simulationszeit, ohne Physik)
		_start_round()
		for fd in race.fields:
			var t0: int = Time.get_ticks_msec()
			race.prepare_field(int(fd["id"]))
			var ms: int = Time.get_ticks_msec() - t0
			var rt: PackedVector2Array = fd["route"]
			var plen := 0.0
			for k in range(rt.size() - 1):
				plen += rt[k].distance_to(rt[k + 1])
			var fp: Vector3 = fd["pos"]
			var fin: Vector3 = fd["finish"]
			var hint: Vector2 = race.FIELD_DEFS[int(fd["id"]) - 1][1]
			var near_fin := 1.0e9
			for o in race.fields:
				near_fin = minf(near_fin, Vector2(fp.x, fp.z).distance_to(Vector2((o["finish"] as Vector3).x, (o["finish"] as Vector3).z)))
			var drv = AI.new()
			drv.setup(rt, Vector2(fp.x, fp.z), float(fd["yaw"]), 17.0)
			var steps := 0
			var dbg: bool = OS.get_environment("FELD_DEBUG") == str(fd["id"])
			while not drv.done and steps < 60 * 900:
				drv.step(1.0 / 60.0)
				steps += 1
				if dbg and steps % 300 == 0:
					print("  t %3d s  pos (%.0f, %.0f)  y %.1f  Gelände %.1f  Steigung %.1f°  %.0f km/h" % [steps / 60, drv.pos.x, drv.pos.y, drv.y, Terrain.at(drv.pos.x, drv.pos.y), rad_to_deg(drv.pitch), drv.speed * 3.6])
			var gap: float = drv.pos.distance_to(Vector2(fin.x, fin.z))
			print("RENNFELD %d %-45s Abstand zum Wunschpunkt %4.0f m, Weg %5.0f m (Luftlinie %5.0f m), Suche %4d ms, KI %3.0f s, Abstand KI-Ziel %3.0f m, nächstes Ziel %4.0f m" % [
				int(fd["id"]), str(fd["name"]), Vector2(fp.x, fp.z).distance_to(hint), plen, Vector2(fp.x, fp.z).distance_to(Vector2(fin.x, fin.z)), ms, float(steps) / 60.0, gap, near_fin])
		_finish_game()
		fm_test = ""
		return
	if fm_test == "sweet_start":
		_start_round()
		fm_cases = [[20.0], [17.0], [23.0], [35.0], [0.0]]
		fm_case = 0
		_sweet_setup()
		return
	if fm_test == "slope_start":
		_start_round()
		_slope_test()
		_finish_game()
		fm_test = ""
		return
	if fm_test == "job_start":
		_start_round()
		fm_case = 0
		_job_setup()
		return
	if fm_test == "tune_start":
		_start_round()
		# Modelle aller Fahrzeuge und Tuning-Optik
		for k in range(Models.LIST.size()):
			var mm: Dictionary = BusModel.make(Skins.LIST[3], k)
			Tuning.decorate(mm, {"spoiler": 3, "felgen": 3, "fahrwerk": 2})
			var tn: Node = (mm["root"] as Node).get_node_or_null("Tuning")
			if mm.has("joint"):
				tn = (mm["joint"] as Node).get_node_or_null("TuningHeck")
			print("TUNING Modell %-26s Kollisionsbox %s, Räder %d, Spoiler-Teile %d, tiefer %.2f m, Gelenk %s" % [Models.name_of(k), str(mm["box"]), (mm["wheels"] as Array).size(), tn.get_child_count() if tn else 0, float(mm.get("tune_low", 0.0)), str(mm.has("joint"))])
			(mm["root"] as Node).queue_free()
		# Kauf in der Garage: zu wenig Geld, dann genug
		money = 1000.0
		var err1: String = garage.buy_part(0, "motor", 3)
		var after_poor: String = garage.part_source(0, "motor", 3)
		money = 10000.0
		garage.buy_part(0, "motor", 3)
		garage.set_part(0, "motor", 3)
		print("TUNING Kauf Motor Stufe 3 (7.000 €): mit 1.000 € „%s“ (%s); mit 10.000 € eingebaut %d, Geld danach %d €, gekauft %s, Bauplan %s" % [err1, "nicht gekauft" if after_poor == "" else "FEHLER", Tuning.level(acc["tuning"], "motor"), int(money), str(acc["parts"]), Tuning.code(0, acc["tuning"])])
		garage.set_part(0, "motor", 0)
		garage.buy_part(0, "motor", 3)
		garage.set_part(0, "motor", 3)
		print("TUNING zurück auf Serie und wieder Stufe 3: Geld %d € (soll gleich, schon gekauft)" % int(money))
		fm_cases = [["Serie", {}, true], ["Motor 3, Bremse 2", {"motor": 3, "bremse": 2}, true], ["Motor 3, Bremse 2, organisiertes Rennen", {"motor": 3, "bremse": 2}, false]]
		fm_case = 0
		_tune_setup()
		return
	if fm_test == "komf_start":
		_start_round()
		fm_cases = [["Betriebsbremse aus 50 km/h", "brake", ""], ["Handbremse aus 50 km/h", "handbrake", ""],
			["Kurve 50 km/h, 3 s voll links", "", "steer_left"], ["ruhig 50 km/h geradeaus", "", ""]]
		fm_case = 0
		_komf_setup()
		return
	if fm_test == "board_start":
		_start_round()
		_board_test()
		_finish_game()
		fm_test = ""
		return
	if fm_test == "drift_start":
		_start_round()
		fm_cases = [["Drift trocken", 0.0, true, true], ["Drift nass", 1.0, true, true], ["Handbremse geradeaus", 0.0, true, false], ["Kurve ohne Leertaste trocken", 0.0, false, true], ["Kurve ohne Leertaste nass", 1.0, false, true]]
		fm_case = 0
		_drift_setup()
		return
	if fm_test == "lenk_start":
		_start_round()
		fm_cases = []
		for lv in range(BusScript.HANDLING.size()):
			for kmh in [30.0, 50.0, 100.0]:
				fm_cases.append([lv, kmh])
		fm_case = 0
		_lenk_setup()
		return
	if fm_test == "lines_start":
		_start_round()
		test_lines = true
		print("LINIEN geladen: %d Linien, %d Richtungen" % [lines.lines.size(), lines.all_dirs().size()])
		for pr in lines.all_dirs():
			print(_sim_line(int(pr[0]), int(pr[1])))
		_finish_game()
		fm_test = ""
		return
	if fm_test == "rflame_start":
		# Mitspieler mit Nitro: Zustand mit Bit 1 einspielen und prüfen, ob seine Flammen erscheinen
		_start_round()
		var tok := 777
		net.players[tok] = {"peer": null, "name": "Test", "skin": 0, "number": 2, "buf": [], "node": null,
			"field": 0, "money": 0, "last_ms": net.now_ms()}
		net._make_remote(tok)
		var pl: Dictionary = net.players[tok]
		var parts := [0.0, 0.0, 0.0, 0.0]
		pl["buf"] = [[net.now_ms(), Vector3(-3000, 0, 20), 0.0, 30.0, 0.0, parts, 1]]
		for i in range(10):
			net.update_remotes(1.0 / 60.0)
		var fm: Dictionary = pl["model"]
		var on1: bool = fm["flames"].visible
		var len1: float = (fm["flame_groups"][0] as Node3D).scale.z
		pl["buf"] = [[net.now_ms(), Vector3(-3000, 0, 20), 0.0, 30.0, 0.0, parts, 0]]
		for i in range(60):
			net.update_remotes(1.0 / 60.0)
		print("NETZ-FLAMMEN Mitspieler mit Nitro: Flammen sichtbar %s (Länge %.2f); 1 s nach Nitro-Ende: sichtbar %s" % [str(on1), len1, str(fm["flames"].visible)])
		net.players.erase(tok)
		_finish_game()
		fm_test = ""
		return
	if fm_test == "nitro_start":
		_start_round()
		bus.nitro = 100.0   # der Test misst mit vollem Tank
		bus.global_position = Vector3(-4200.0, 0.5, 0.0)
		bus.rotation.y = 0.0
		bus.speed = 0.0
		Input.action_press("gas")
		Input.action_press("nitro")
		_fm_next("nitro_go")
		return
	if fm_test == "path_start":
		# Weg vom Rennfeld zum Ziel suchen und von der KI abfahren lassen (Simulationszeit)
		var f0: Vector3 = race.fields[0]["pos"]
		var t0 := Time.get_ticks_msec()
		var path: PackedVector2Array = AI.find_path(traffic, Vector2(f0.x, f0.z), Vector2(race.finish.x, race.finish.z), 1)
		var plen := 0.0
		for i in range(path.size() - 1):
			plen += path[i].distance_to(path[i + 1])
		print("WEG HBF -> %s: %d Punkte, %.0f m, Luftlinie %.0f m, Suche %d ms" % [race.finish_name, path.size(), plen, Vector2(f0.x, f0.z).distance_to(Vector2(race.finish.x, race.finish.z)), Time.get_ticks_msec() - t0])
		bot_drv = AI.new()
		bot_drv.setup(path, Vector2(f0.x, f0.z), 0.0, 19.0)
		_fm_next("path_drive")
		return
	if fm_test == "kam_start":
		# Freie Kamera: echte Maus- und Tastenereignisse, gemessen wird die Lage der Kamera am stehenden Bus
		_start_round()
		bus.global_position = Vector3(-4200.0, 0.5, 0.0)
		bus.rotation.y = 0.0
		bus.speed = 0.0
		cam_mode = 0
		cam_zoom = 1.0
		_fm_next("kam_rest")
		return
	if fm_test == "konto_start":
		var a1: Dictionary = Account.fresh("Test")
		a1["money"] = 1234.5
		a1["skins"].append("gold")
		a1["skin"] = "gold"
		Account.path = "user://konto_test.dat"
		Account.save_account(a1)
		var a2: Dictionary = Account.load_account("X")
		print("KONTO gespeichert und geladen: Geld %.1f (soll 1234.5), Skins %s, aktiv %s, Name %s" % [float(a2["money"]), str(a2["skins"]), str(a2["skin"]), str(a2["name"])])
		var raw: PackedByteArray = FileAccess.get_file_as_bytes(Account.path)
		print("KONTO Datei nicht lesbar: Text \"1234\" darin %s, \"gold\" darin %s (soll beide false)" % [str(raw.get_string_from_ascii().contains("1234")), str(raw.get_string_from_ascii().contains("gold"))])
		# Ein Byte ändern (wie beim Bearbeiten von Hand): Prüfsumme passt nicht mehr
		raw[raw.size() - 3] = raw[raw.size() - 3] ^ 0x55
		var fh := FileAccess.open(Account.path, FileAccess.WRITE)
		fh.store_buffer(raw)
		fh.close()
		Account.notice = ""
		var a3: Dictionary = Account.load_account("Neu")
		var bad_kept: bool = FileAccess.file_exists("user://konto_ungueltig.dat")
		print("KONTO veränderte Datei: neues Konto mit %.0f € (soll %.0f), Name %s, alte Datei als konto_ungueltig.dat %s, Meldung %s" % [float(a3["money"]), ECON.START_MONEY, str(a3["name"]), str(bad_kept), str(Account.notice != "")])
		fh = FileAccess.open(Account.path, FileAccess.WRITE)
		fh.store_string("{kaputt")
		fh.close()
		var a3b: Dictionary = Account.load_account("Neu")
		print("KONTO kaputte Datei: neues Konto mit %.0f € (soll %.0f)" % [float(a3b["money"]), ECON.START_MONEY])
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://konto_ungueltig.dat"))
		# Speicherort: Ordner wird angelegt, altes konto.json übernommen und gelöscht, danach dort gespeichert und geladen
		var tdir: String = ProjectSettings.globalize_path("user://speicher_test")
		var tdir2: String = tdir.path_join("BusSim")
		var told: String = ProjectSettings.globalize_path("user://speicher_alt")
		for fp in [tdir2.path_join("spielstand.dat"), tdir2.path_join("spielstand.dat.tmp"), tdir2.path_join("konto.json"), told.path_join("konto.json"), told.path_join("spielstand.dat")]:
			if FileAccess.file_exists(fp):
				DirAccess.remove_absolute(fp)
		for dp in [tdir2, tdir, told]:
			DirAccess.remove_absolute(dp)
		DirAccess.make_dir_recursive_absolute(told)
		var a4: Dictionary = Account.fresh("Alt")
		a4["money"] = 777.0
		fh = FileAccess.open(told.path_join("konto.json"), FileAccess.WRITE)
		fh.store_string(JSON.stringify(a4))
		fh.close()
		Account.old_path = told.path_join("spielstand.dat")
		Account.notice = ""
		Account.choose_path(tdir2)
		var a5: Dictionary = Account.load_account("X")
		print("KONTO Speicherort: Ordner angelegt %s, Datei %s, altes konto.json übernommen: Geld %.0f (soll 777), Name %s, konto.json gelöscht %s" % [str(DirAccess.dir_exists_absolute(tdir2)), Account.path.get_file(), float(a5["money"]), str(a5["name"]), str(not FileAccess.file_exists(told.path_join("konto.json")))])
		a5["money"] = 888.0
		var ok_save: bool = Account.save_account(a5)
		print("KONTO im neuen Ordner gespeichert %s, wieder geladen: Geld %.0f (soll 888), keine Reste .tmp: %s" % [str(ok_save), float(Account.load_account("X")["money"]), str(not FileAccess.file_exists(Account.path + ".tmp"))])
		DirAccess.remove_absolute(Account.path)
		for dp in [tdir2, tdir, told]:
			DirAccess.remove_absolute(dp)
		Account.old_path = "user://spielstand.dat"
		Account.path = "user://konto_test.dat"
		_finish_game()
		fm_test = ""
		return
	fm_t += dt
	fm_dist += Vector2(bus.global_position.x - fm_prev.x, bus.global_position.z - fm_prev.z).length()
	fm_prev = bus.global_position
	fm_max_lat = maxf(fm_max_lat, absf(bus.lat_acc))
	if fm_test == "accel":
		if not fm_m50 and bus.speed >= 13.89:
			fm_m50 = true
			print("FAHRMODELL 50 km/h nach %.1f s (Ziel ca. 14 s), Strecke %.0f m" % [fm_t, fm_dist])
		if not fm_m100 and bus.speed >= 27.78:
			fm_m100 = true
			print("FAHRMODELL 100 km/h nach %.1f s, Strecke %.0f m" % [fm_t, fm_dist])
		if bus.speed >= 32.0:
			print("FAHRMODELL 115 km/h nach %.1f s, Strecke %.0f m (Höchsttempo 120 km/h, Annäherung dauert)" % [fm_t, fm_dist])
			Input.action_release("gas")
			Input.action_press("brake")
			_fm_next("brake_hi")
	elif fm_test == "brake_hi" and bus.speed <= 0.5:
		print("FAHRMODELL Bremsweg aus 115 km/h bis 0,5 m/s: %.1f m in %.1f s (Rechnung mit Bremsrampe ca. 107 m)" % [fm_dist, fm_t])
		bus.speed = 13.89
		_fm_next("brake")
	elif fm_test == "brake" and bus.speed <= 0.5:
		print("FAHRMODELL Bremsweg aus 50 km/h bis 0,5 m/s: %.1f m in %.1f s (Ziel ca. 27,5 m)" % [fm_dist, fm_t])
		Input.action_release("brake")
		bus.speed = 13.89
		Input.action_press("steer_left")
		_fm_next("curve")
	elif fm_test == "dmg_brake" and bus.speed <= 0.5:
		print("SCHADEN Bremsweg aus 50 km/h mit beschädigtem Heck: %.1f m (ohne Schaden 27,5 m)" % fm_dist)
		Input.action_release("brake")
		bus.repair_all()
		print("SCHADEN nach Reparatur: %s, Leben %.1f" % [str(bus.parts), bus.life])
		bus.speed = 0.0
		bus.damage_part("motor", 100.0)
		print("MOTOR 100 %%: Motorleistung %.2f, Gas wird gehalten" % bus.motor_power())
		Input.action_press("gas")
		_fm_next("motor_gas")
	elif fm_test == "motor_gas" and fm_t >= 2.0:
		print("MOTOR 100 %%: Tempo nach 2 s Gas %.2f m/s (soll 0,00)" % bus.speed)
		Input.action_release("gas")
		bus.repair_all()
		bus.speed = 0.0
		Input.action_press("steer_left")
		_fm_next("lenk_stand")
	elif fm_test == "lenk_stand":
		var turned: float = absf(angle_difference(fm_rot0, bus.rotation.y))
		if turned >= deg_to_rad(175.0) or fm_t >= 10.0:
			print("LENKUNG Wende im Stand: %.0f° in %.1f s (Ziel 180° in ca. 5 s), Tempo %.2f m/s" % [rad_to_deg(turned), fm_t, bus.speed])
			Input.action_release("steer_left")
			bus.repair_all()
			bus.steer = 0.0
			bus.take_car_hit(10.0, Vector3(0.0, 0.0, -4.0))
			Input.action_press("steer_left")
			_fm_next("lock")
	elif fm_test == "lock" and fm_t >= 0.5:
		print("LENKSPERRE Frontaufprall: Lenkwinkel nach 0,5 s %.2f (soll 0), Sperre noch %.1f s, Lenkfaktor %.2f" % [bus.steer, bus.steer_lock, bus.steer_factor()])
		Input.action_release("steer_left")
		bus.repair_all()
		_finish_game()
		fm_test = ""
	elif fm_test == "geld_go" and fm_t >= 10.0:
		var gain: float = money - fm_money0
		print("GELD 10 s Fahrt: Strecke %.0f m, Einnahme %.2f € (Rechnung %.2f €)" % [fm_dist, gain, ECON.PER_METER * fm_dist])
		Input.action_release("gas")
		bus.damage_part("heck", 40.0)
		var before: float = money
		_repair_part("heck")
		print("GELD Reparatur Heck 40 %%: Kosten %.2f € (Rechnung %.2f €), Geld danach %.2f €" % [before - money, ECON.REPAIR_PER_PERCENT * 40.0, money])
		var skin: Dictionary = Skins.LIST[1]
		var m0: float = money
		garage.buy_skin(0, skin["id"])
		garage.set_skin(0, skin["id"])
		print("SKIN Kauf %s: Preis %d €, Geld vorher %.0f, nachher %.0f, gekauft %s, aktiv %s" % [skin["name"], int(skin["price"]), m0, money, str(garage.skins_of(0)), str(acc["skin"])])
		var m1: float = money
		var err2: String = garage.buy_skin(0, "gold")
		print("SKIN Kauf ohne genug Geld (Goldstück 8000 €): „%s“, Geld bleibt %.0f (vorher %.0f), aktiv %s" % [err2, money, m1, str(acc["skin"])])
		_finish_game()
		fm_test = ""
	elif fm_test == "sweet_go":
		if fm_t >= 5.0:
			var c3: Array = fm_cases[fm_case]
			print("TURBO Zündung bei %2.0f km/h: Extra-Turbo %s, nach 5 s %5.1f km/h (+%4.1f), Tank %3.0f %%, Strecke %3.0f m" % [
				float(c3[0]), "JA  " if bus.supers > int(fm_rot0) else "nein", bus.speed * 3.6, bus.speed * 3.6 - float(c3[0]), bus.nitro, fm_dist])
			Input.action_release("nitro")
			Input.action_release("gas")
			fm_case += 1
			if fm_case >= fm_cases.size():
				_finish_game()
				fm_test = ""
			else:
				_sweet_setup()
	elif fm_test == "job_go":
		bus.speed = 0.0
		if jobs.active and jobs.phase == 2 and not tune_rec.has("picked"):
			tune_rec["picked"] = fm_t
			if fm_case == 1:
				jobs.time_left = -5.0   # zweiter Fall: zu spät
			var dp: Vector3 = city.stop_pos[jobs.drop]
			place_bus(dp, 0.0)
		if not jobs.active:
			print("AUFTRAG Fall %d: abgeholt nach %.1f s Halten, abgeliefert, Geld %+d €, Fahrgäste danach %d, Meldung: %s" % [fm_case + 1, float(tune_rec.get("picked", -1.0)), int(money - float(tune_rec["m0"])), riders, jobs.last_text])
			fm_case += 1
			if fm_case >= 2:
				get_tree().quit()
				fm_test = ""
			else:
				_job_setup()
		elif fm_t > 30.0:
			print("AUFTRAG Fall %d: nicht fertig geworden (Phase %d)" % [fm_case + 1, jobs.phase])
			get_tree().quit()
			fm_test = ""
	elif fm_test == "tune_go":
		var tc: Array = fm_cases[fm_case]
		if not tune_rec.has("t50") and bus.speed >= 50.0 / 3.6:
			tune_rec["t50"] = fm_t
		if not tune_rec.has("t100") and bus.speed >= 100.0 / 3.6:
			tune_rec["t100"] = fm_t
			Input.action_release("gas")
			Input.action_press("brake")
			tune_rec["p100"] = bus.global_position
		if tune_rec.has("t100") and not tune_rec.has("stop") and bus.speed <= 0.5:
			tune_rec["stop"] = bus.global_position.distance_to(tune_rec["p100"])
		if tune_rec.has("stop") or fm_t > 90.0:
			Input.action_release("brake")
			Input.action_release("gas")
			print("TUNING %-40s 0–50 km/h %.1f s, 0–100 km/h %.1f s, Bremsweg 100 → 0 km/h %.0f m" % [str(tc[0]), float(tune_rec.get("t50", -1.0)), float(tune_rec.get("t100", -1.0)), float(tune_rec.get("stop", -1.0))])
			fm_case += 1
			if fm_case >= fm_cases.size():
				# Gelenkbus: Knickwinkel in einer Kurve
				bus.set_tuning({})
				bus.set_tune_perf(true)
				bus.set_vehicle(3)
				bus.global_position = Vector3(-6000.0, 0.5, 2000.0)
				bus.rotation.y = 0.0
				bus.snap_to_ground()
				bus.speed = 30.0 / 3.6
				Input.action_press("steer_left")
				_fm_next("tune_art")
			else:
				_tune_setup()
	elif fm_test == "tune_art":
		bus.speed = 30.0 / 3.6
		tune_rec["art"] = maxf(float(tune_rec.get("art", 0.0)), absf(rad_to_deg(bus.art)))
		if fm_t >= 4.0 and not tune_rec.has("art4"):
			tune_rec["art4"] = rad_to_deg(bus.art)
			Input.action_release("steer_left")
		if fm_t >= 9.0:
			print("TUNING Gelenkbus 30 km/h, 4 s voll links: Knickwinkel höchstens %.0f° (Grenze 50°), danach 5 s geradeaus: %.1f°" % [float(tune_rec["art"]), rad_to_deg(bus.art)])
			bus.set_vehicle(0)
			get_tree().quit()
			fm_test = ""
	elif fm_test == "komf_go":
		var kc: Array = fm_cases[fm_case]
		if str(kc[1]) == "":
			bus.speed = 50.0 / 3.6
		if fm_t >= 3.0:
			print("KOMFORT %-30s nach 3 s: %.0f %%" % [str(kc[0]), comfort])
			for a in ["brake", "handbrake", "steer_left"]:
				Input.action_release(a)
			fm_case += 1
			if fm_case >= fm_cases.size():
				comfort = 40.0
				var c0: float = comfort
				for i in range(60):
					_update_comfort(1.0 / 60.0)
				print("KOMFORT erholt sich: 40 %% → %.1f %% nach 1 s ruhiger Fahrt" % comfort)
				comfort = 100.0
				var imp0: int = bus.impacts
				bus.impacts += 1
				_update_comfort(1.0 / 60.0)
				print("KOMFORT Unfall: 100 %% → %.0f %%" % comfort)
				bus.impacts = imp0
				comfort_imp = imp0
				riders = 0
				var log := ""
				for i in range(5):
					var b: Array = _board(i)
					log += " Halt %d: %d aus, %d ein, an Bord %d;" % [i + 1, int(b[0]), int(b[1]), riders]
				print("FAHRGÄSTE%s" % log)
				clean = true
				comfort = 100.0
				var p100: float = _stop_pay(5)
				comfort = 50.0
				var p50: float = _stop_pay(5)
				clean = false
				var pu: float = _stop_pay(5)
				print("FAHRGÄSTE Bezahlung mit 5 Einsteigern: Komfort 100 %% %d €, Komfort 50 %% %d €, nach Unfall %d €" % [int(p100), int(p50), int(pu)])
				_finish_game()
				fm_test = ""
			else:
				_komf_setup()
	elif fm_test == "drift_go":
		var dc: Array = fm_cases[fm_case]   # [Name, Nässe, Leertaste, Lenken]
		bus.wet = float(dc[1])
		if fm_t < 1.5:
			drift_rec["slip"] = maxf(float(drift_rec["slip"]), absf(rad_to_deg(bus.slip)))
		elif not drift_rec.has("rot"):
			drift_rec["rot"] = rad_to_deg(bus.rotation.y)
			drift_rec["v"] = bus.speed * 3.6
			Input.action_release("handbrake")
			Input.action_release("steer_left")
		if fm_t >= 4.0:
			if bool(dc[2]) and bool(dc[3]):
				print("DRIFT %-26s 60 km/h, 1,5 s Leertaste und links: Driftwinkel max %.0f°, gedreht %.0f°, Tempo danach %.0f km/h; 2,5 s nach dem Loslassen: Driftwinkel %.1f°, Drift vorbei %s" % [
					str(dc[0]), float(drift_rec["slip"]), float(drift_rec["rot"]), float(drift_rec["v"]), rad_to_deg(bus.slip), str(not bus.drifting)])
			elif bool(dc[2]):
				print("DRIFT %-26s 60 km/h, 1,5 s Leertaste: Tempo danach %.0f km/h (Handbremse 9 m/s² ergibt ca. 11 km/h), Drifts %d" % [str(dc[0]), float(drift_rec["v"]), bus.drifts])
			else:
				print("DRIFT %-26s 60 km/h, 1,5 s links: gedreht %.0f°, Driftwinkel %.0f°" % [str(dc[0]), float(drift_rec["rot"]), float(drift_rec["slip"])])
			fm_case += 1
			if fm_case >= fm_cases.size():
				bus.wet = 0.0
				_finish_game()
				fm_test = ""
			else:
				_drift_setup()
	elif fm_test == "lenk_go":
		var c2: Array = fm_cases[fm_case]
		bus.speed = float(c2[1]) / 3.6   # Tempo halten
		if fm_t >= 1.0 and not fm_m50:
			fm_m50 = true
			fm_rot0 = bus.rotation.y
		if fm_t >= 3.0:
			var yaw: float = (bus.rotation.y - fm_rot0) / 2.0
			var rr: float = absf(bus.speed) / maxf(absf(yaw), 0.0001)
			print("LENKUNG %-11s %3.0f km/h: Kurvenradius %4.0f m, 90°-Kurve in %4.1f s, Querbeschleunigung %.1f m/s², Wankwinkel %.1f°" % [
				str(BusScript.HANDLING[int(c2[0])][0]), float(c2[1]), rr, (PI * 0.5) / maxf(absf(yaw), 0.0001), absf(bus.lat_acc), absf(rad_to_deg(bus.model_root.rotation.z))])
			Input.action_release("steer_left")
			fm_case += 1
			if fm_case >= fm_cases.size():
				bus.set_handling(1)
				_finish_game()
				fm_test = ""
			else:
				_lenk_setup()
	elif fm_test == "nitro_go":
		if fm_fx_step == 0 and fm_t >= 0.15:
			fm_fx_step = 1
			print("EFFEKT 0,15 s nach Zündung: Zündungen %d, Wusch-Ton %d, Stoß %.2f, Flammenlänge %.2f, Flammen sichtbar %s, Bildwinkel %.1f°" % [bus.ignitions, snd.whooshes, nitro_kick, _flame_len(), str(bus.model["flames"].visible), cam.fov])
		elif fm_fx_step == 1 and fm_t >= 3.0:
			fm_fx_step = 2
			print("EFFEKT nach 3 s Nitro: Stärke %.2f, Stoß %.2f, Flammenlänge %.2f, Bildwinkel %.1f° (ohne Nitro bei diesem Tempo %.1f°), Overlay sichtbar %s, Tempo %.0f km/h" % [nitro_fx, nitro_kick, _flame_len(), cam.fov, 68.0 + clampf(bus.speed * 3.6 - 60.0, 0.0, 90.0) * 0.12, str(fx_rect.visible), bus.speed * 3.6])
		if not fm_m50 and bus.nitro <= 0.0:
			fm_m50 = true
			print("NITRO Tank leer nach %.1f s: Tempo %.1f km/h, Strecke %.0f m (soll ca. 5 s, Tank 10 s)" % [fm_t, bus.speed * 3.6, fm_dist])
		if fm_t >= 12.0:
			print("NITRO nach 12 s (Shift gehalten, Tank leer): Tempo %.1f km/h, Tank %.0f %%" % [bus.speed * 3.6, bus.nitro])
			print("EFFEKT bei leerem Tank: Stärke %.2f, Flammen sichtbar %s, Overlay sichtbar %s, Bildwinkel %.1f°, Zündungen %d" % [nitro_fx, str(bus.model["flames"].visible), str(fx_rect.visible), cam.fov, bus.ignitions])
			Input.action_release("nitro")
			_fm_next("nitro_off")
	elif fm_test == "nitro_off" and fm_t >= 6.0:
		print("NITRO aus: Tempo %.1f km/h nach 6 s ohne Nitro (soll 120), Tank %.0f %% (soll 0 bleiben)" % [bus.speed * 3.6, bus.nitro])
		Input.action_release("gas")
		bus.speed = 41.7
		Input.action_press("handbrake")
		_fm_next("nitro_brake")
	elif fm_test == "nitro_brake":
		if not fm_m50 and bus.speed <= 33.3:
			fm_m50 = true
			print("HANDBREMSE von 150 km/h auf 120 km/h: %.0f m in %.1f s" % [fm_dist, fm_t])
		if bus.speed <= 0.5:
			print("HANDBREMSE Stillstand aus 150 km/h nach %.0f m (Rechnung 9 m/s²: ca. 97 m)" % fm_dist)
			Input.action_release("handbrake")
			_finish_game()
			fm_test = ""
	elif fm_test == "curve" and fm_t >= 3.0:
		var yaw: float = (bus.rotation.y - fm_rot0) / fm_t
		var radius: float = absf(bus.speed) / maxf(absf(yaw), 0.0001)
		print("FAHRMODELL Kurve links bei 50 km/h, 3 s: Tempo %.1f m/s, Radius ca. %.0f m, max. Querbeschleunigung %.2f m/s² (Grenze %.1f), Wankwinkel %.1f° (negativ = links hoch)" % [bus.speed, radius, fm_max_lat, bus.a_lat_max, rad_to_deg(bus.model_root.rotation.z)])
		Input.action_release("steer_left")
		_finish_game()
		fm_test = ""
	elif fm_test.begins_with("kam_"):
		_kam_step()
	elif fm_test == "path_drive":
		# Fahrt in Simulationsschritten (1/60 s) auf einmal durchrechnen
		var steps := 0
		while not bot_drv.done and steps < 36000:
			bot_drv.step(1.0 / 60.0)
			steps += 1
		fm_t = float(steps) / 60.0
		if true:
			var gap: float = bot_drv.pos.distance_to(Vector2(race.finish.x, race.finish.z))
			print("KI-FAHRT zum Ziel: %.0f s, Abstand zum Ziel am Ende %.0f m" % [fm_t, gap])
			_finish_game()
			fm_test = ""


## --test-kamera: ein Schritt nach dem anderen (Etappe 19)
func _kam_step() -> void:
	var soll_rechts: float = -rad_to_deg(400.0 * LOOK_SENS)
	if fm_test == "kam_rest" and fm_t >= 1.5:
		kam_ref = _cam_local()
		print("KAMERA in Ruhe hinter dem Fahrzeug: x %.1f, y %.1f, z %.1f m (Abstand %.1f m)" % [kam_ref.x, kam_ref.y, kam_ref.z, kam_ref.length()])
		_fake_mouse(MOUSE_BUTTON_RIGHT, true)
		_fake_move(Vector2(400.0, 0.0))
		_fm_next("kam_drag")
	elif fm_test == "kam_drag" and fm_t >= 1.0:
		var p: Vector3 = _cam_local()
		print("KAMERA rechte Maus, 400 Bildpunkte nach rechts: Umschauen %s, Drehung %.0f° (soll %.0f°), Kamera x %.1f m, z %.1f m (links vom Fahrzeug heißt x negativ)" % [str(look_drag), rad_to_deg(look_yaw), soll_rechts, p.x, p.z])
		_fake_mouse(MOUSE_BUTTON_RIGHT, false)
		_fm_next("kam_back")
	elif fm_test == "kam_back" and fm_t >= 2.0:
		var p: Vector3 = _cam_local()
		print("KAMERA 2 s nach dem Loslassen: Umschauen %s, Drehung %.1f°, Kamera x %.1f m, z %.1f m (in Ruhe x %.1f, z %.1f)" % [str(look_drag), rad_to_deg(look_yaw), p.x, p.z, kam_ref.x, kam_ref.z])
		for _i in range(3):
			_fake_mouse(MOUSE_BUTTON_WHEEL_DOWN, true)
			_fake_mouse(MOUSE_BUTTON_WHEEL_DOWN, false)
		_fm_next("kam_zoom")
	elif fm_test == "kam_zoom" and fm_t >= 2.0:
		var p: Vector3 = _cam_local()
		print("KAMERA Mausrad 3 Rasten zurück: Faktor %.2f (soll %.2f), Abstand %.1f m statt %.1f m, im Konto %.2f" % [cam_zoom, pow(1.0 / 0.9, 3.0), p.length(), kam_ref.length(), float(acc["settings"].get("cam_zoom", -1.0))])
		for _i in range(3):
			_fake_mouse(MOUSE_BUTTON_WHEEL_UP, true)
			_fake_mouse(MOUSE_BUTTON_WHEEL_UP, false)
		Input.action_press("look_left")
		_fm_next("kam_q")
	elif fm_test == "kam_q" and fm_t >= 1.5:
		var p: Vector3 = _cam_local()
		print("KAMERA Q gehalten: Drehung %.0f° (soll %.0f°), Kamera x %.1f m, z %.1f m (rechts vom Fahrzeug, Blick nach links), Mausrad wieder vor: Faktor %.2f" % [rad_to_deg(look_yaw), rad_to_deg(LOOK_PEEK), p.x, p.z, cam_zoom])
		Input.action_release("look_left")
		_fm_next("kam_q_back")
	elif fm_test == "kam_q_back" and fm_t >= 2.0:
		print("KAMERA 2 s nach Q: Drehung %.1f°" % rad_to_deg(look_yaw))
		cam_mode = 2
		_fm_next("kam_cp0")
	elif fm_test == "kam_cp0" and fm_t >= 0.5:
		kam_ang0 = _cam_angles()
		_fake_mouse(MOUSE_BUTTON_RIGHT, true)
		_fake_move(Vector2(-200.0, -100.0))
		_fm_next("kam_cp")
	elif fm_test == "kam_cp" and fm_t >= 1.0:
		var a: Vector2 = _cam_angles() - kam_ang0
		var eye_gap: float = _cam_local().distance_to(bus.model["cam_eye"])
		print("KAMERA Fahrerplatz, Maus 200 nach links und 100 nach oben: Kopf %.0f° nach links (soll %.0f°), %.0f° nach oben (soll %.0f°), Abstand zum Fahrerplatz %.2f m" % [a.x, rad_to_deg(200.0 * LOOK_SENS), a.y, rad_to_deg(100.0 * LOOK_SENS), eye_gap])
		_fake_move(Vector2(-2000.0, 0.0))
		_fm_next("kam_cp_max")
	elif fm_test == "kam_cp_max" and fm_t >= 1.0:
		var a: Vector2 = _cam_angles() - kam_ang0
		print("KAMERA Fahrerplatz, Maus weit nach links: Kopf %.0f° (Grenze %.0f°)" % [a.x, rad_to_deg(LOOK_COCKPIT)])
		_fake_mouse(MOUSE_BUTTON_RIGHT, false)
		_fm_next("kam_cp_back")
	elif fm_test == "kam_cp_back" and fm_t >= 2.5:
		var a: Vector2 = _cam_angles() - kam_ang0
		print("KAMERA Fahrerplatz 2,5 s nach dem Loslassen: Kopf %.1f°, Neigung %.1f° (soll beide 0)" % [a.x, a.y])
		_pause()
		_fake_mouse(MOUSE_BUTTON_RIGHT, true)
		_fm_next("kam_pause")
	elif fm_test == "kam_pause" and fm_t >= 0.3:
		print("KAMERA rechte Maus im Pausenmenü: Umschauen %s (soll false)" % str(look_drag))
		_fake_mouse(MOUSE_BUTTON_RIGHT, false)
		_finish_game()
		fm_test = ""


## Kamera in Fahrzeug-Koordinaten (x rechts, y hoch, z nach hinten)
func _cam_local() -> Vector3:
	return bus.global_transform.affine_inverse() * cam.global_position


## Blickrichtung der Kamera zum Fahrzeug: Drehung (+ = links) und Neigung (+ = oben) in Grad
func _cam_angles() -> Vector2:
	var f: Vector3 = bus.global_transform.basis.inverse() * (-cam.global_transform.basis.z)
	return Vector2(rad_to_deg(atan2(-f.x, -f.z)), rad_to_deg(asin(clampf(f.y, -1.0, 1.0))))


## Maustaste wie vom Spieler gedrückt (geht durch die Oberfläche bis zu _unhandled_input)
func _fake_mouse(button: MouseButton, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.position = get_viewport().get_visible_rect().size * 0.5
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _fake_move(rel: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.relative = rel
	ev.screen_relative = rel
	ev.position = get_viewport().get_visible_rect().size * 0.5
	ev.global_position = ev.position
	ev.button_mask = MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(ev)


func _sweet_setup() -> void:
	var c: Array = fm_cases[fm_case]
	bus.global_position = Vector3(-4200.0 - 400.0 * float(fm_case), 0.5, 2000.0)
	bus.rotation.y = 0.0
	bus.steer = 0.0
	bus.nitro = 100.0
	bus.boost_locked = false
	bus.speed = float(c[0]) / 3.6
	Input.action_press("gas")
	Input.action_press("nitro")
	_fm_next("sweet_go")
	fm_rot0 = float(bus.supers)   # Zähler vor der Zündung merken


func _lenk_setup() -> void:
	var c: Array = fm_cases[fm_case]
	bus.set_handling(int(c[0]))
	bus.global_position = Vector3(-4200.0 - 400.0 * float(fm_case), 0.5, 2000.0)
	bus.rotation.y = 0.0
	bus.steer = 0.0
	bus.speed = float(c[1]) / 3.6
	Input.action_press("steer_left")
	_fm_next("lenk_go")


## --test-bestenliste: Bestenliste speichern, laden, schützen; eigenes Rennen anlegen (Etappe 28)
func _board_test() -> void:
	Records.file_override = "user://bestenliste_test.dat"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.file_override))
	Records.loaded = false
	var r1: int = Records.add("race", "F4/C", {"t": 140.0, "name": "Anna", "veh": 0, "date": "21.12.2026"})
	var r2: int = Records.add("race", "F4/C", {"t": 131.5, "name": "Ben", "veh": 1, "date": "21.12.2026"})
	var r3: int = Records.add("race", "F4/C", {"t": 150.0, "name": "Anna", "veh": 0, "date": "21.12.2026"})
	var r4: int = Records.add("race", "F4/C", {"t": 129.0, "name": "Anna", "veh": 0, "date": "21.12.2026"})
	print("BESTENLISTE Plätze: Anna 140 s → %d (soll 1), Ben 131,5 s → %d (soll 1), Anna 150 s → %d (soll 0, schlechter als ihr Eintrag), Anna 129 s → %d (soll 1)" % [r1, r2, r3, r4])
	Records.loaded = false
	var lst: Array = Records.top("race", "F4/C")
	print("BESTENLISTE nach dem Neuladen: %d Einträge, 1. %s %s, 2. %s %s (soll Anna 2:09.0, Ben 2:11.5)" % [lst.size(), str(lst[0]["name"]), Records.fmt_time(float(lst[0]["t"])), str(lst[1]["name"]), Records.fmt_time(float(lst[1]["t"]))])
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(Records.file_override)
	print("BESTENLISTE Datei nicht lesbar: \"Anna\" darin %s (soll false)" % str(raw.get_string_from_ascii().contains("Anna")))
	raw[raw.size() - 2] = raw[raw.size() - 2] ^ 0x33
	var fh := FileAccess.open(Records.file_override, FileAccess.WRITE)
	fh.store_buffer(raw)
	fh.close()
	Records.loaded = false
	print("BESTENLISTE veränderte Datei: Einträge danach %d (soll 0)" % Records.top("race", "F4/C").size())
	var s1: int = Records.line_score(29.0 * 60.0, 16.3, 100.0)
	var s2: int = Records.line_score(29.0 * 60.0, 16.3, 60.0)
	var s3: int = Records.line_score(20.0 * 60.0, 16.3, 60.0)
	print("BESTENLISTE Linienpunkte 63 (16,3 km): 29 min sicher %d, 29 min Sicherheit 60 %% %d, 20 min Sicherheit 60 %% %d" % [s1, s2, s3])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.file_override))
	Records.file_override = ""
	Records.loaded = false
	# Eigenes Rennen: Postplatz → Großer Garten (Glacisstraße liegt zu nah: Fehler), Weg und Feld
	var n0: int = race.fields.size()
	var bad: int = race.add_custom(Vector2(-460.0, 116.0), Vector2(-300.0, 200.0), "A", "B", true)
	var fid: int = race.add_custom(Vector2(-300.0, 300.0), Vector2(900.0, 1300.0), "Altmarkt-Süd", "Großer Garten", true)
	var fd: Dictionary = race.field_of(fid)
	print("RENNEN eigenes: zu kurz abgelehnt %s, angelegt Feld %d (Art %d), Felder %d → %d, Weg %.0f m, Schlüssel %s, gleiche Strecke noch einmal → Feld %d" % [
		str(bad == 0), fid, int(fd.get("kind", 0)), n0, race.fields.size(), race.route_length(fid), race.rkey(fid),
		race.add_custom(Vector2(-300.0, 300.0), Vector2(900.0, 1300.0), "x", "y", true)])
	race.ai_auto = false
	place_bus(fd["pos"], float(fd["yaw"]))
	race.in_field = fid
	race.my_field = fid
	var ok_ai: bool = race.start_ai_wanted()
	print("RENNEN eigenes gegen KI mit K: gestartet %s, Topf %d € (soll 0), Ziel %s" % [str(ok_ai), int(race.race.get("pot", -1)), race.finish_name])
	race._end_race()


func _job_setup() -> void:
	tune_rec = {"m0": money}
	comfort = 100.0
	clean = true
	var txt: String = jobs.start(bus.global_position, 7 + fm_case)
	print("AUFTRAG Fall %d: %s (Abholen %s, Ziel %s, Zeit %.0f s)" % [fm_case + 1, txt, str(city.stop_names[jobs.pick]), str(city.stop_names[jobs.drop]), jobs.limit])
	place_bus(city.stop_pos[jobs.pick], 0.0)
	bus.speed = 0.0
	_fm_next("job_go")
	tune_rec["m0"] = money


func _tune_setup() -> void:
	var c: Array = fm_cases[fm_case]
	var t: Dictionary = Tuning.fresh()
	for k in (c[1] as Dictionary):
		t[k] = c[1][k]
	bus.set_tune_perf(bool(c[2]))
	bus.set_tuning(t)
	bus.global_position = Vector3(-4200.0 - 400.0 * float(fm_case), 0.5, 2000.0)
	bus.rotation.y = 0.0
	bus.snap_to_ground()
	bus.speed = 0.0
	bus.steer = 0.0
	tune_rec = {}
	Input.action_press("gas")
	_fm_next("tune_go")


func _komf_setup() -> void:
	var c: Array = fm_cases[fm_case]
	bus.global_position = Vector3(-4200.0 - 400.0 * float(fm_case), 0.5, 2000.0)
	bus.rotation.y = 0.0
	bus.snap_to_ground()
	bus.speed = 50.0 / 3.6
	comfort_v = bus.speed
	comfort = 100.0
	for a in [str(c[1]), str(c[2])]:
		if a != "":
			Input.action_press(a)
	_fm_next("komf_go")


func _drift_setup() -> void:
	var c: Array = fm_cases[fm_case]
	bus.set_handling(1)
	bus.global_position = Vector3(-4200.0 - 400.0 * float(fm_case), 0.5, 2000.0)
	bus.rotation.y = 0.0
	bus.snap_to_ground()
	bus.steer = 0.0
	bus.speed = 60.0 / 3.6
	bus.drifts = 0
	drift_rec = {"slip": 0.0}
	if bool(c[2]):
		Input.action_press("handbrake")
	if bool(c[3]):
		Input.action_press("steer_left")
	_fm_next("drift_go")


func _flame_len() -> float:
	return (bus.model["flame_groups"][0] as Node3D).scale.z if bus.model["flames"].visible else 0.0


func _fm_next(phase: String) -> void:
	fm_test = phase
	fm_t = 0.0
	fm_dist = 0.0
	fm_prev = bus.global_position
	fm_max_lat = 0.0
	fm_rot0 = bus.rotation.y
	fm_m50 = false
	fm_m100 = false


func _bench(dt: float) -> void:
	if bench_s <= 0.0:
		return
	bench_t += dt
	bench_frames += 1
	bench_max_dt = maxf(bench_max_dt, dt)
	if dt > 0.0:
		bench_min_fps = minf(bench_min_fps, 1.0 / dt)
	if bench_t >= bench_s:
		print("BENCH: %.0f s, %d Frames, Ø %.1f FPS, min %.1f FPS, längste Frame-Zeit %.1f ms" % [bench_t, bench_frames, bench_frames / bench_t, bench_min_fps, bench_max_dt * 1000.0])
		_finish_game()
		bench_s = 0.0


func _test_shop() -> void:
	_start_round()
	bus.take_car_hit(12.0, Vector3(1.3, 0.0, -1.0))
	bus.take_car_hit(10.0, Vector3(0.0, 0.0, -4.0))
	bus.damage_part("heck", 35.0)
	bus.damage_part("motor", 40.0)
	if not OS.get_cmdline_user_args().has("--dmg"):
		_open_shop()


func _test_near_stop() -> void:
	var tp: Vector3 = city.stop_pos[next_stop]
	bus.position = Vector3(tp.x + 4.0, 0.5, tp.z)
	bus.speed = 0.0


## Test Etappe 23: Bus am Hang (Radeberger Landstraße, etwa 6 %) und Brücken (Deck oder darunter).
## Läuft in Simulationszeit: der Bus-Physikschritt wird direkt aufgerufen.
func _slope_test() -> void:
	var dt := 1.0 / 60.0
	var a := Vector3(3797.0, 0.0, -2558.0)
	var b := Vector3(4176.0, 0.0, -2840.0)
	var yaw_up: float = atan2(-(b.x - a.x), -(b.z - a.z))
	var rise: float = Terrain.at(b.x, b.z) - Terrain.at(a.x, a.z)
	print("STEIGUNG Strecke Radeberger Landstraße: %.0f m lang, %.1f m Höhenunterschied (%.1f %%)" % [
		Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)), rise, 100.0 * rise / Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))])
	for c in [["bergauf, Vollgas", a, yaw_up, true], ["bergab, Vollgas", b, yaw_up + PI, true], ["bergab, ohne Gas ab 30 km/h", b, yaw_up + PI, false],
			["bergauf, anhalten am Hang", a.lerp(b, 0.5), yaw_up, false]]:
		place_bus(c[1], c[2])
		var y0: float = bus.global_position.y
		var p0: Vector3 = bus.global_position
		if c[3]:
			Input.action_press("gas")
		if str(c[0]).contains("ab 30"):
			bus.speed = 30.0 / 3.6
		var v10 := 0.0
		var v20 := 0.0
		var maxdev := 0.0
		for i in range(int(20.0 / dt)):
			bus._physics_process(dt)
			var gp: Vector3 = bus.global_position
			maxdev = maxf(maxdev, absf(gp.y - Terrain.surface(gp.x, gp.z, gp.y)))
			if i == int(10.0 / dt):
				v10 = bus.speed * 3.6
		v20 = bus.speed * 3.6
		Input.action_release("gas")
		var p1: Vector3 = bus.global_position
		print("STEIGUNG %s: nach 10 s %.1f km/h, nach 20 s %.1f km/h, Weg %.0f m, Höhe %+.1f m, Neigung zuletzt %.1f°, Abstand zum Boden max %.2f m" % [
			c[0], v10, v20, Vector2(p0.x, p0.z).distance_to(Vector2(p1.x, p1.z)), p1.y - y0, rad_to_deg(bus.pitch), maxdev])
	# Brücken: längste Kette ablaufen, einmal oben (vom Ende her) und einmal unten (vom Gelände her)
	var longest := -1
	var best_len := 0.0
	var ch_start := []
	var best_gap := 0.0
	for br in city.data.get("bridges", []):
		var fl: Array = br[1]
		if float(br[0]) < 5.0:
			continue
		var l: float = Vector2(fl[0], fl[1]).distance_to(Vector2(fl[fl.size() - 3], fl[fl.size() - 2]))
		var gap := 0.0
		for i in range(0, fl.size(), 3):
			gap = maxf(gap, float(fl[i + 2]) - Terrain.at(float(fl[i]), float(fl[i + 1])))
		if gap > best_gap:
			best_gap = gap
			best_len = l
			ch_start = fl
	if ch_start.is_empty():
		print("BRÜCKE keine Brückenketten")
		return
	var fl2: Array = ch_start
	var pa := Vector2(fl2[0], fl2[1])
	var pb := Vector2(fl2[fl2.size() - 3], fl2[fl2.size() - 2])
	var y_on: float = float(fl2[2])
	var max_gap := 0.0
	var y_under: float = Terrain.at(pa.x, pa.y)
	var n := int(pa.distance_to(pb) / 2.0)
	for i in range(n + 1):
		var q: Vector2 = pa.lerp(pb, float(i) / float(n))
		y_on = Terrain.surface(q.x, q.y, y_on)
		max_gap = maxf(max_gap, y_on - Terrain.at(q.x, q.y))
	var mid: Vector2 = pa.lerp(pb, 0.5)
	y_under = Terrain.surface(mid.x, mid.y, Terrain.at(mid.x, mid.y))
	print("BRÜCKE höchste Straßenbrücke %.0f m bei (%.0f, %.0f): oben fahrend bis %.1f m über dem Gelände; in der Mitte von unten: %.1f m (Gelände %.1f m, Deck %.1f m), Straße darunter: %s" % [
		best_len, mid.x, mid.y, max_gap, y_under, Terrain.at(mid.x, mid.y), Terrain.top(mid.x, mid.y), str(city.bridge_road_at(mid.x, mid.y))])
