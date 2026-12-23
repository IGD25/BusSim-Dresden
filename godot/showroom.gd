extends Control
## 3D-Bühne für Werkstatt und Hauptmenü (Etappen 38 und 40): zeigt das echte Fahrzeugmodell in eigener kleiner Welt.
## Ziehen dreht, Mausrad zoomt. Bildpunkte eines Modellpunkts liefert project() (für die Linien zu den Teilen).

const BusModel = preload("res://bus_model.gd")
const Tuning = preload("res://tuning.gd")

var vp: SubViewport
var rect: TextureRect
var cam: Camera3D
var holder: Node3D
var m: Dictionary = {}
var model := -1
var look: Dictionary = {}
var yaw := 0.6
var pitch := 0.22
var zoom := 1.0
var weit := 1.0               # weiter weg, wenn links und rechts Leisten offen sind
var _weit := 1.0
var goal_yaw := 0.6
var goal_pitch := 0.22
var auto := true               # langsam drehen, bis jemand die Maus benutzt
var shift := Vector2.ZERO      # Bildmitte verschieben (Anteil der Breite und Höhe), damit Leisten nichts verdecken
var drag := false
var center := Vector3.ZERO
var radius := 5.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	build_world(vp)
	holder = Node3D.new()
	vp.add_child(holder)
	cam = Camera3D.new()
	cam.fov = 34.0
	vp.add_child(cam)
	cam.current = true
	rect = TextureRect.new()
	rect.texture = vp.get_texture()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	resized.connect(_fit)
	_fit()


## Licht, Boden und Hintergrund (auch für die kleinen Vorschaubilder)
static func build_world(p: Node) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.05, 0.07, 0.11)
	sm.sky_horizon_color = Color(0.24, 0.29, 0.37)
	sm.ground_bottom_color = Color(0.05, 0.055, 0.07)
	sm.ground_horizon_color = Color(0.24, 0.29, 0.37)
	sm.sun_angle_max = 1.0
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.78, 0.9)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.fog_enabled = true
	e.fog_light_color = Color(0.2, 0.245, 0.315)
	e.fog_density = 0.006
	env.environment = e
	p.add_child(env)
	for d in [[Vector3(-42, -35, 0), 1.7, true, Color(1.0, 0.96, 0.9)], [Vector3(-18, 145, 0), 0.7, false, Color(0.7, 0.82, 1.0)], [Vector3(-10, 60, 0), 0.35, false, Color(1.0, 0.85, 0.65)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = d[0]
		l.light_energy = d[1]
		l.shadow_enabled = d[2]
		l.light_color = d[3]
		l.directional_shadow_max_distance = 60.0
		p.add_child(l)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400.0, 400.0)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.13, 0.145, 0.17)
	fm.roughness = 0.62
	fm.metallic_specular = 0.25
	floor_mi.material_override = fm
	p.add_child(floor_mi)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.985
	tm.outer_radius = 1.0
	tm.rings = 96
	tm.ring_segments = 6
	ring.mesh = tm
	ring.name = "Ring"
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.78, 0.15)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.72, 0.1)
	rm.emission_energy_multiplier = 0.8
	ring.material_override = rm
	p.add_child(ring)


func _fit() -> void:
	var k: Vector2 = get_viewport().get_final_transform().get_scale() if is_inside_tree() else Vector2.ONE
	var s: Vector2 = size * k
	vp.size = Vector2i(maxi(64, int(s.x)), maxi(64, int(s.y)))


func set_active(on: bool) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if on:
		_fit()


## Modell zeigen. Nur wenn sich Modell oder Karosserie ändern, wird neu gebaut.
func show_model(mod: int, tuning: Dictionary, skin: Dictionary) -> void:
	var lk: Dictionary = Tuning.look(tuning)
	if mod != model or lk != look or m.is_empty():
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
		m = BusModel.make(skin, mod, lk)
		if mod != model:
			zoom = 1.0
		model = mod
		look = lk
		holder.add_child(m["root"])
		var z0: float = m["front_z"]
		var z1: float = m["rear_z"]
		if m.has("joint2"):
			z1 += 7.1
		var h: float = maxf(float(m["wing_y"]), float(m["roof"].y))
		center = Vector3(0.0, h * 0.42, (z0 + z1) * 0.5)
		radius = Vector3(float(m["half_w"]) * 2.0, h, z1 - z0).length() * 0.5
		var ring: Node3D = vp.get_node("Ring")
		ring.scale = Vector3(radius * 1.12, 1.0, radius * 1.12)
		ring.position = Vector3(0.0, 0.01, center.z)
	else:
		BusModel.apply_skin(m["visuals"]["paint"], skin)
		for k in ["rear_paint", "rear_paint2"]:
			if m.has(k):
				BusModel.apply_skin(m[k], skin)
	Tuning.decorate(m, tuning)
	var low: float = float(m.get("tune_low", 0.0))
	(m["root"] as Node3D).position.y = -low
	for w in m["wheels"]:      # Fahrwerk: der Aufbau sinkt, die Räder bleiben auf dem Boden
		var piv: Node3D = (w as Node3D).get_parent()
		if not piv.has_meta("y0"):
			piv.set_meta("y0", piv.position.y)
		piv.position.y = float(piv.get_meta("y0")) + low


func turn_to(y: float, p := 0.22) -> void:
	auto = false
	goal_yaw = yaw + wrapf(y - yaw, -PI, PI)
	goal_pitch = p


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			drag = ev.pressed
			if drag:
				auto = false
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom * 0.92, 0.45, 1.6)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom * 1.08, 0.45, 1.6)
	elif ev is InputEventMouseMotion and drag:
		goal_yaw += ev.relative.x * 0.008
		goal_pitch = clampf(goal_pitch + ev.relative.y * 0.005, 0.03, 1.2)
		yaw = goal_yaw
		pitch = goal_pitch


func _process(dt: float) -> void:
	if vp.render_target_update_mode == SubViewport.UPDATE_DISABLED or not is_visible_in_tree():
		return
	if auto:
		goal_yaw += dt * 0.25
	yaw = lerpf(yaw, goal_yaw, minf(1.0, dt * 6.0))
	pitch = lerpf(pitch, goal_pitch, minf(1.0, dt * 6.0))
	_weit = lerpf(_weit, weit, minf(1.0, dt * 6.0))
	place_cam()


func place_cam() -> void:
	var asp: float = size.x / maxf(size.y, 1.0)
	var d: float = radius / sin(deg_to_rad(cam.fov * 0.5)) * (1.05 if asp > 1.5 else 1.3) * zoom * _weit
	cam.position = center + Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)) * d
	cam.look_at(center, Vector3.UP)
	# Bildmitte verschieben
	var vh: float = 2.0 * d * tan(deg_to_rad(cam.fov * 0.5))
	cam.h_offset = -shift.x * vh * asp
	cam.v_offset = shift.y * vh


## Punkt im Fahrzeugrahmen -> Bildpunkt in diesem Control
func project(p: Vector3) -> Vector2:
	var q: Vector3 = p + Vector3(0.0, (m["root"] as Node3D).position.y, 0.0)
	return cam.unproject_position(q) * (size / Vector2(vp.size))


## Kleines Standbild eines Modells (für die Auswahl unten im Fahrzeug-Menü)
static func thumbnail(parent: Node, mod: int, tuning: Dictionary, skin: Dictionary, px: Vector2i) -> Texture2D:
	var t := SubViewport.new()
	t.size = px
	t.own_world_3d = true
	t.msaa_3d = Viewport.MSAA_4X
	t.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(t)
	build_world(t)
	(t.get_node("Ring") as Node3D).visible = false
	var md: Dictionary = BusModel.make(skin, mod, Tuning.look(tuning))
	Tuning.decorate(md, tuning)
	t.add_child(md["root"])
	var z0: float = md["front_z"]
	var z1: float = float(md["rear_z"]) + (7.1 if md.has("joint2") else 0.0)
	var h: float = maxf(float(md["wing_y"]), float(md["roof"].y))
	var c := Vector3(0.0, h * 0.45, (z0 + z1) * 0.5)
	var r: float = Vector3(float(md["half_w"]) * 2.0, h, z1 - z0).length() * 0.5
	var k := Camera3D.new()
	k.fov = 28.0
	t.add_child(k)
	k.current = true
	k.look_at_from_position(c + Vector3(sin(0.95) * 0.97, 0.24, -cos(0.95) * 0.97) * (r / sin(deg_to_rad(14.0)) * 0.76), c, Vector3.UP)
	return t.get_texture()
