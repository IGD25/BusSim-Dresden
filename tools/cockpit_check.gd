extends SceneTree
## Aufruf aus dem Repository mit --path godot --script "$PWD/tools/cockpit_check.gd"
## und -- --start --bench=5000. Ohne Bildschirm zusätzlich --lite verwenden.
var game
var failed := false
var images := false


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)


func _test() -> void:
	images = DisplayServer.get_name() != "headless"
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.cam_mode = 2
	var bus = game.bus
	bus.set_physics_process(false)
	var pose: Transform3D = bus.global_transform
	print("Fenster ", root.size," Ansicht ",root.get_visible_rect().size)
	var arten: Array = range(load("res://models.gd").LIST.size())
	for arg in OS.get_cmdline_user_args():      # --modelle=0,4,22: nur diese
		if arg.begins_with("--modelle="):
			arten = Array(arg.substr(10).split(",")).map(func(x): return int(x))
	for kind in arten:
		bus.set_vehicle(kind)
		bus.global_transform = pose
		bus.controlled = true
		game._update_camera(0.1)
		var view = bus.cockpit
		if bus.cockpit_old != null:      # Quad, Panzer, Formelwagen: einfacher Fahrerplatz, HUD-Tacho bleibt
			_check(bus.cockpit_old.visible and view == null, "Einfacher Fahrerplatz fehlt")
			game._update_hud(0.1)
			_check(game.speedo.visible, "Tacho fehlt")
			print("COCKPIT ",kind," einfach")
			if images:
				await _photo("fahrer%d" % kind,0.0)
			continue
		_check(view != null and view.visible, "Fahrerplatz fehlt")
		var axis: Vector3 = view.wheel.global_basis.z
		_check(axis.dot(game.cam.global_position-view.wheel.global_position) > 0.3, "Nabe zeigt vom Fahrer weg")
		for direction in [1,-1]:
			var action := "steer_left" if direction == 1 else "steer_right"
			for velocity in [5.0,-2.0]:
				bus.global_transform = pose
				bus.speed = velocity
				bus.steer = 0.0
				Input.action_press(action)
				for step in range(7):
					bus._physics_process(1.0/60)
				Input.action_release(action)
				game._update_camera(0.1)
				_check(view.instruments.gear == ("D" if velocity > 0 else "R"), "Falsche Fahrstufe")
				_check(view.instruments.kmh == roundi(absf(bus.speed)*3.6), "Falscher Tachowert")
				var marker: Vector2 = game.cam.unproject_position(view.twelve.global_position)
				var center: Vector2 = game.cam.unproject_position(view.wheel.global_position)
				_check((marker.x-center.x)*direction < -4.0, "Falsche Lenkrichtung im Kamerabild")
				_check(view.wheel.rotation.z*direction > 0, "Lenkrad verdreht")
				for pivot in bus.front_pivots:
					_check(pivot.rotation.y*direction > 0, "Vorderachse verdreht")
				_check(wrapf(bus.rotation.y-pose.basis.get_euler().y,-PI,PI)*direction*velocity > 0, "Falsche Gierbewegung")
				for step in range(24):
					bus._physics_process(1.0/60)
				_check(is_zero_approx(view.wheel.rotation.z), "Fehlerhafte Rückstellung")
		bus.global_transform = pose
		bus.speed = 0
		game._update_camera(0.1)
		var top: Vector2 = game.cam.unproject_position(view.twelve.global_position)
		var hub: Vector2 = game.cam.unproject_position(view.wheel.global_position)
		_check(view.instruments.gear == "N" and view.instruments.kmh == 0, "Stillstand fehlt")
		_check(absf(top.x-hub.x) < 1 and top.y < hub.y, "Mittelmarkierung steht schief")
		_check(hub.y < root.get_visible_rect().size.y*0.91, "Nabe unter Bildrand")
		game.cam_mode = 0
		game._update_camera(0.1)
		_check(not view.visible, "Cockpit bei Außenkamera sichtbar")
		game.cam_mode = 2
		game._update_camera(0.1)
		_check(bus.cockpit == view and view.visible, "Fahrerplatz beim Wechsel verloren")
		print("COCKPIT ",kind," A/D vorwärts + rückwärts, Mitte, Kamera ",top," / ",hub)
		if images:
			if kind > 3:
				await _photo("fahrer%d" % kind,0.0)
				continue
			game.hud.visible = kind == 0
			bus.speed = 12.5
			bus.nitro = 73.0
			game._update_hud(0.1)
			if kind == 3:
				game.gfx.set_time_mode(2)
				game.gfx.set_wetness(1.0)
				view.sweep = 0.29
				bus.set_night(1.0,true)
			await _photo("fahrer%d" % kind,0.0)
			game.hud.visible = false
			if kind == 0:
				await _photo("links",0.30)
				await _photo("rechts",-0.30)
				game.look_fixed = Vector2(-1.38,-0.09)
				await _photo("einstieg",0.0)
				game.look_fixed = Vector2.ZERO
			if kind == 1:
				game.look_fixed = Vector2(-0.74,-0.20)
				await _photo("konsole",0.0)
				game.look_fixed = Vector2.ZERO
			if kind == 3:
				game.gfx.set_time_mode(0)
				game.gfx.set_wetness(0.0)
				bus.set_night(0.0,true)
			bus.speed = 0.0
			bus.set_cockpit(false)
			game.cam_mode = 0
			if kind in [0,3]:
				game.shot_cam = [Vector3(-6.3,3.8,12.7),Vector3(0,1.35,2.7),true] if kind == 0 else [Vector3(-13.0,5.1,-13.1),Vector3(0,1.33,1.7),true]
			else:
				game.shot_cam = [Vector3(-3.9,1.8,5.75),Vector3(0,0.76,0),true]
			await _photo("aussen%d" % kind,0.0)
			game.shot_cam = []
			game.cam_mode = 2
	print("FAHRERTEST ", "FEHLER" if failed else "OK")
	game._finish_game(1 if failed else 0)


func _photo(label: String, angle: float) -> void:
	game.bus._apply_steering(angle)
	game._update_camera(0.15)
	for step in range(3):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var ordner: String = OS.get_environment("BUSSIM_BILDER")
	if ordner == "":
		ordner = ProjectSettings.globalize_path("res://").path_join("../bilder")
	_check(pic.save_png(ordner.path_join(label+".png")) == OK, "Bild fehlt")
	print("FOTO ",label)
