extends CharacterBody3D
## Zu Fuß bleibt das eigene Fahrzeug als Kollisionskörper stehen. Während
## der Überführung fährt derselbe Controller einen temporären Wagen. Erst
## die Abgabe am Werkstatthof erzeugt einen Eintrag im Spielstand.
const Terrain = preload("res://terrain.gd")
const Models = preload("res://models.gd")
const Tuning = preload("res://tuning.gd")
const Vehicles = preload("res://vehicles.gd")
const Streets = preload("res://streets.gd")
const RANGE := 3.6
const SMALL := ["kleinwagen", "stadtflitzer", "kompakt", "kompaktsport", "ekompakt", "roadster"]
const LARGE := ["limousine", "oberklasse", "suv", "coupe", "musclecar", "driftcoupe"]
var main
var walking := false
var delivery := {}
var original := {}
var claimed := Vector2.INF
var pitch := 0.0
var step := 0.0
var collider := CollisionShape3D.new()


func setup(game) -> void:
	main = game
	# Nur die Person fragt Kollisionen ab. Sie blockiert kein Fahrzeug.
	collision_layer = 0
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.76
	collider.shape = capsule
	collider.position.y = 0.91
	add_child(collider)


func player() -> Node3D:
	return self if walking else main.bus


func _physics_process(dt: float) -> void:
	if not walking or main.state != main.ST_ROUND or main.big_map or main.chat_open:
		return
	rotation.y += Input.get_axis("look_right", "look_left") * 2.45 * dt
	var input := Input.get_vector("steer_left", "steer_right", "gas", "brake")
	var speed := 6.4 if Input.is_action_pressed("nitro") else 3.3
	velocity = basis * Vector3(input.x, 0, input.y) * speed
	var before := position
	move_and_slide()
	position.y = Terrain.surface(position.x, position.z, before.y)
	# Die geparkten Autos sind MultiMeshes ohne Physikkörper.
	if _inside_car(position) or not main.city.bounds().has_point(Vector2(position.x, position.z)):
		position = before
	step += before.distance_to(position) * 2.8


func _inside_car(p: Vector3) -> bool:
	if not main.city.streets:
		return false
	for row in main.city.streets.parked:
		var delta: Vector2 = Vector2(p.x, p.z) - row[1]
		if delta.length_squared() > 8.0:
			continue
		var local := delta.rotated(row[2])
		if absf(local.x) < 1.04 and absf(local.y) < 2.23 and absf(p.y - row[4].origin.y) < 2.0:
			return true
	return false


func look(motion: Vector2) -> void:
	rotation.y -= motion.x * main.LOOK_SENS
	pitch = clampf(pitch - motion.y * main.LOOK_SENS, -1.32, 1.25)


func camera(cam: Camera3D) -> void:
	cam.near = 0.05
	cam.fov = 76.0
	cam.global_position = global_position + Vector3.UP * (1.7 + 0.025 * sin(step * 2.0))
	cam.rotation = Vector3(pitch, rotation.y, 0)


func _exit_point() -> Vector3:
	var bus = main.bus
	var half: Vector3 = bus.model["box"] * 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	var side := 1.0 if Models.is_bus(bus.vehicle) else -1.0
	for x in [side, -side]:
		for z in [-half.z * 0.57, 0.0, half.z * 0.57]:
			var p: Vector3 = bus.global_transform * Vector3(x * (half.x + 0.8), 0, z)
			p.y = Terrain.surface(p.x, p.z, bus.position.y)
			query.transform = Transform3D(Basis.IDENTITY, p + collider.position)
			if not _inside_car(p) and get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				return p
	return Vector3.INF


func near_own() -> bool:
	var local: Vector3 = main.bus.to_local(position)
	var half: Vector3 = main.bus.model["box"] * 0.5
	return absf(local.y) < 2.0 and absf(local.x) < half.x + 1.85 and absf(local.z) < half.z + 1.85


func can_steal() -> bool:
	return delivery.is_empty() and not main.garage.is_free() and not main.lines.active and not main.jobs.active


func nearest_car(dist: float) -> Array:
	var row: Array = []
	if not main.city.streets or not can_steal():
		return row
	var here := Vector2(position.x, position.z)
	for car in main.city.streets.parked:
		var length := here.distance_to(car[1])
		if length >= dist or absf(position.y - car[4].origin.y) >= 2.0:
			continue
		if length < RANGE:
			var eye := Vector3.UP * 1.15
			var query := PhysicsRayQueryParameters3D.create(position + eye, car[4].origin + eye)
			if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				continue
		row = car
		dist = length
	return row


static func car_model(car: Array) -> int:
	var group: Array = LARGE if car[0] == Streets.WAGON else SMALL
	return Models.by_id(group[absi(hash(car[1])) % group.size()])


static func _donor(car: Array) -> Dictionary:
	var m := car_model(car)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(car[1])
	var tuning := Tuning.fresh()
	# Verschiedene Ausstattungen desselben Modells. Die Teile wirken bereits auf der Fahrt.
	var keys := ["bremse", "fahrwerk", "nitro", "spoiler", "felgen", "getriebe", "reifen", "aufladung", "auspuff"]
	for i in range(3):
		var key: String = keys.pop_at(rng.randi_range(0, keys.size() - 1))
		var options: Array = Tuning.part(key)["teile"]
		var lv := rng.randi_range(1, options.size() - 1)
		if options[lv]["preis"] > 0 and Tuning.fits(m, key, lv):
			tuning[key] = lv
	var color: Color = Vehicles.CAR_COLS[int(car[3]) % Vehicles.CAR_COLS.size()]
	var skin := {"a": color, "b": color, "c": color, "pattern": 0, "metal": 0.42, "rough": 0.29}
	return {"model": m, "tuning": tuning, "skin": skin, "fuel": 0.65}


func interact() -> void:
	var bus = main.bus
	if walking:
		var car := nearest_car(RANGE)
		if not car.is_empty():
			_steal(car)
		elif near_own():
			enter()
		elif main.lines.active or main.jobs.active:
			main.toast("Autos kannst du in der freien Fahrt klauen.")
		elif main.garage.is_free():
			main.toast("Schalte die Freie Werkstatt aus, um Autos zu klauen.")
		else:
			main.toast("G direkt am Fahrzeug drücken")
		return
	if absf(bus.speed) > 0.3:
		main.toast("Zum Aussteigen anhalten")
		return
	if main.race.is_racing() or not main.testfahrt.is_empty() or main.fuel.filling:
		main.toast("Erst Rennen, Probefahrt oder Tankvorgang beenden")
		return
	var p := _exit_point()
	if p == Vector3.INF:
		main.toast("Hier ist zu wenig Platz zum Aussteigen")
		return
	position = p
	rotation.y = bus.rotation.y
	pitch = -0.10
	walking = true
	main._end_look()
	bus.controlled = false
	bus.speed = 0.0
	bus.velocity = Vector3.ZERO
	bus.set_cockpit(false)
	bus.set_physics_process(false)
	main.dwell = 0.0
	if main.city.streets:
		main.city.streets.refresh(p)


func enter() -> void:
	walking = false
	main._end_look()
	main.bus.set_physics_process(true)
	main.bus.controlled = main.state == main.ST_ROUND
	main.cam.global_position = main.bus.global_transform * Vector3(0, 5, 14)


func _steal(car: Array) -> void:
	var bus = main.bus
	main.garage.store_build()
	main.fuel.store()
	original = {"parts": bus.parts.duplicate(), "nitro": bus.nitro, "pos": bus.position, "yaw": bus.rotation.y}
	delivery = _donor(car)
	claimed = car[1]
	main.city.streets.take_car(claimed)
	if main.lan:
		main.net.broadcast([main.NetScript.PARKING, PackedVector2Array([claimed])])
	main.riders = 0
	bus.repair_all()
	bus.nitro = bus.NITRO_START
	bus.set_vehicle(delivery["model"])
	bus.set_tuning(delivery["tuning"])
	bus.set_skin(delivery["skin"])
	main._vehicle_changed()
	var p: Vector2 = car[1]
	main.place_bus(Vector3(p.x, 0, p.y), car[2])
	enter()
	main.city.streets.refresh(bus.position)
	main.yards.navigate(main.yards.nearest(bus.position), bus.position, main.traffic)
	main.toast("%s geklaut · Bring den Wagen zur Werkstatt" % Models.name_of(bus.vehicle))


func restore(delivered: bool) -> void:
	if walking:
		enter()
	main.yards.navigate(-1, main.bus.position, main.traffic)
	if delivery.is_empty():
		return
	var bus = main.bus
	main.fuel.filling = false
	main.fuel.store()
	if delivered:
		main.acc["donors"].push_front(delivery)
	else:
		main.place_bus(original["pos"], original["yaw"])
	# Wieder auf das eigene Fahrzeug wechseln, bevor sein Tank gespeichert wird.
	delivery = {}
	claimed = Vector2.INF
	bus.parts = original["parts"]
	bus.nitro = original["nitro"]
	bus.set_vehicle(main.acc["vehicle"])
	bus.set_tuning(main.acc["tuning"])
	bus.set_skin(main.Skins.by_id(main.acc["skin"]))
	bus.damage_part("motor", 0.0)
	main._vehicle_changed()
	original = {}


func workshop() -> void:
	var bus = main.bus
	if walking and not near_own():
		main.toast("Bring dein Fahrzeug zur Werkstatt")
		return
	if main.fuel.filling:
		main.toast("Beende zuerst den Tankvorgang mit F")
		return
	if absf(bus.speed) > 0.3:
		main.toast("Vor der Werkstatt anhalten")
		return
	if not main.yards.at_site(bus.position):
		main.toast("Bring den Wagen zum türkis markierten W.")
		return
	var arriving := not delivery.is_empty()
	if main.big_map:
		main._toggle_map()
	var site: int = main.yards.nearest(bus.position)
	if arriving:
		# Auf der Straße parallel zur Halle ist auch Platz für das eigene Fahrzeug.
		main.place_bus(main.yards.road_points[site], main.yards.SITES[site][1] + PI / 2.0)
	restore(true)
	main.save_now()
	main.state = main.ST_SHOP
	bus.controlled = false
	main.garage_panel.open(true, true)
	if arriving:
		main.garage_panel.open_depot()
		main.toast("Auto eingelagert · " + main.yards.SITES[site][3])


func on_message(kind: int, sender: int, message: Array) -> void:
	if kind != main.NetScript.PARKING or not main.city.streets or message.size() != 2 or not message[1] is PackedVector2Array:
		return
	for p in message[1]:
		main.city.streets.take_car(p)
		# Bei gleichzeitigem Zugriff gewinnt die kleinere Spielerkennung.
		if p == claimed and sender < main.net.my_token:
			restore(false)
			main.toast("Ein Mitspieler hat diesen Wagen übernommen.")
