extends Node3D
## Stadtmobiliar, parkende Fahrzeuge, Bänke und Ampeln. Die Plätze sind fest,
## aber nur die nächste Umgebung belegt Instanzen auf der Grafikkarte.
const Models = preload("res://street_models.gd")
const Terrain = preload("res://terrain.gd")
const Vehicles = preload("res://vehicles.gd")
const Props = preload("res://props.gd")
const CELL := 100.0
const SIGNAL := 6
const BENCH := 7
const WAGON := 8
const PALETTE := [Color("c44139"),Color("13818a"),Color("e8931e"),Color("4165a0"),Color("a22c59"),Color("438862")]
# Reihenfolge: Kleinwagen, Blumenkästen, Rad, Café, Markt, Banner, Ampeln, Bänke, Kombi
const LIMITS := [
	[22,20,7,10,8,7,76,0,10], [46,38,19,24,16,14,120,40,22],
	[75,68,34,40,28,28,160,65,41], [99,88,42,52,40,38,210,90,54],
	[128,120,60,72,48,50,256,140,72]]
const RANGE := [115.0,170.0,220.0,270.0,320.0]
const FACTOR := [1.0,0.68,0.53,1.05,1.12,1.0,1.55,0.72,1.0]
var cells := {}
var batches: Array[MultiMesh] = []
var nodes: Array[MultiMeshInstance3D] = []
var cloth := ShaderMaterial.new()
var quality := 0
var last := Vector2.INF
var seats: Array = []
var parked: Array = []       # nur tatsächlich eingeblendete Wagen
var taken := {}              # leere Stellplätze dieser Runde
var signs: Array[Label3D] = []
var city_map
var radius_sq := PackedFloat32Array()
var search := 0


func setup(city, q: int) -> void:
	city_map = city
	cloth.shader = preload("res://shaders/streets.gdshader")
	for k in range(LIMITS[0].size()):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = k == 0 or k == WAGON
		mm.use_custom_data = not mm.use_colors and k != BENCH
		if mm.use_colors:
			# Getrennte Scheinwerfer-Materialien: geparkte Autos leuchten nachts nicht.
			mm.mesh = Vehicles.car_mesh(0 if k == 0 else 2).duplicate()
			var lights := StandardMaterial3D.new()
			lights.albedo_color = Color("b6babd")
			mm.mesh.surface_set_material(3, lights)
		elif k == SIGNAL:
			mm.mesh = Props.signal_mesh()
		elif k == BENCH:
			mm.mesh = Props.bench_mesh()
		else:
			mm.mesh = Models.new().build(k, cloth)
		mm.instance_count = LIMITS[-1][k]
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.layers = 2
		add_child(node)
		nodes.append(node)
		batches.append(mm)
	if FileAccess.file_exists("res://data/streetlife.json"):
		var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/streetlife.json"))
		for r in rows:
			var kind := int(r[0])
			if kind == 0 and int(r[4]) % 3 == 1:
				kind = WAGON
			_add(kind, Vector2(r[1], r[2]), r[3], int(r[4]))
	# Am Start liegen die nächsten großen Parkplätze mehrere Straßen entfernt.
	# Zusätzliche Stellplätze an freien Straßenrändern nahe dem Altmarkt.
	_add(0, Vector2(-51.33, 63.22), 7.62718, 12)
	_add(WAGON, Vector2(-8.70, 73.98), 7.63084, 19)
	_add(0, Vector2(-35.38, 98.69), 4.55679, 32)
	_add(WAGON, Vector2(-46.45, 96.65), 4.50418, 40)
	_add(0, Vector2(23.35, 91.08), 4.49945, 8)
	for s in city.data["signals"]:
		_add(SIGNAL, Vector2(s[0],s[1]), s[2], 0)
	for b in city.data["benches"]:
		var p := Vector2(b[0], b[1])
		_add(BENCH, p, city._yaw_to_road(p), 0)
	configure(q)


func _add(k: int, p: Vector2, yaw: float, tint: int) -> void:
	var cell := Vector2i((p / CELL).floor())
	if not cells.has(cell):
		cells[cell] = []
	cells[cell].append([k,p,yaw,tint,null])


func configure(q: int) -> void:
	quality = clampi(q, 0, 4)
	radius_sq.clear()
	for k in range(batches.size()):
		var r: float = RANGE[quality] * FACTOR[k]
		radius_sq.append(r*r)
		nodes[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality >= 1 and k in [0,3,4,WAGON] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	search = ceili(sqrt(radius_sq[SIGNAL]) / CELL)
	last = Vector2.INF


func _transform(row: Array) -> Transform3D:
	# Beim ersten Besuch der Zelle berechnen, danach auch bei Rückfahrt wiederverwenden.
	if row[4] != null:
		return row[4]
	var p: Vector2 = row[1]
	var k: int = row[0]
	var y := 0.15
	if k == SIGNAL:
		y = 0.0
	elif k == 0 or k == WAGON:
		y = 0.04
	var b := Basis(Vector3.UP, row[2])
	if k != SIGNAL and k != BENCH and k != 5:
		b = Basis(Quaternion(Vector3.UP, Terrain.normal(p.x, p.y))) * b
	row[4] = Transform3D(b, Vector3(p.x, Terrain.at(p.x,p.y)+y, p.y))
	return row[4]


func refresh(pos: Vector3) -> void:
	var p := Vector2(pos.x, pos.z)
	if last.distance_squared_to(p) < 144.0:
		return
	last = p
	seats.clear()
	parked.clear()
	var sign_count := 0
	var labelled := {}
	var cell := Vector2i((p / CELL).floor())
	var nearby: Array = []
	for k in range(batches.size()):
		nearby.append([])
	for x in range(cell.x-search, cell.x+search+1):
		for z in range(cell.y-search, cell.y+search+1):
			var group = cells.get(Vector2i(x,z))
			if group == null:
				continue
			for r in group:
				var k: int = r[0]
				if (k == 0 or k == WAGON) and taken.has(r[1]):
					continue
				if p.distance_squared_to(r[1]) <= radius_sq[k]:
					nearby[k].append(r)
	for k in range(batches.size()):
		var arr: Array = nearby[k]
		var mm := batches[k]
		var count := mini(arr.size(), LIMITS[quality][k])
		if count > 0 and count < arr.size():
			arr.sort_custom(func(a,b): return p.distance_squared_to(a[1]) < p.distance_squared_to(b[1]))
		for i in range(count):
			var r: Array = arr[i]
			var t: int = r[3]
			var xf := _transform(r)
			mm.set_instance_transform(i, xf)
			if k == 3 and p.distance_squared_to(r[1]) < 72.0*72.0:
				_terrace(xf, r[1])
			if mm.use_colors:
				parked.append(r)
				mm.set_instance_color(i, Vehicles.CAR_COLS[t % Vehicles.CAR_COLS.size()])
			elif k == SIGNAL:
				var xy: Vector2 = r[1]
				if sign_count < 12 and xy.distance_squared_to(p) < 105.0 * 105.0:
					var street: String = city_map.street_at(xf.origin)
					if street != "" and not labelled.has(street):
						_sign(sign_count, xf, street)
						labelled[street] = true
						sign_count += 1
				var phase := xy.x * 0.013 + xy.y * 0.007
				if absf(sin(r[2])) > 0.7:
					phase += 0.5
				mm.set_instance_custom_data(i, Color(fposmod(phase,1.0),0,0,0))
			elif mm.use_custom_data:
				mm.set_instance_custom_data(i, PALETTE[t % PALETTE.size()].srgb_to_linear())
		mm.visible_instance_count = count
	for i in range(sign_count, signs.size()):
		signs[i].hide()


func _sign(i: int, xf: Transform3D, street: String) -> void:
	if signs.size() <= i:
		var label := Label3D.new()
		label.font = ThemeDB.fallback_font
		label.font_size = 48
		label.pixel_size = 0.0045
		label.outline_size = 8
		label.outline_modulate = Color("122440")
		label.layers = 2
		var board := MeshInstance3D.new()
		board.mesh = BoxMesh.new()
		board.layers = 2
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("124580")
		board.material_override = material
		board.position.z = -0.035
		label.add_child(board)
		add_child(label)
		signs.append(label)
	var sign := signs[i]
	sign.text = street
	var width := sign.font.get_string_size(street, HORIZONTAL_ALIGNMENT_LEFT, -1, sign.font_size).x * sign.pixel_size + 0.22
	(sign.get_child(0).mesh as BoxMesh).size = Vector3(width, 0.39, 0.05)
	sign.transform = xf.translated_local(Vector3(0, 3.71, -0.12)).rotated_local(Vector3.UP, PI)
	sign.show()


func take_car(p: Vector2) -> void:
	taken[p] = true
	last = Vector2.INF


func reset_cars() -> void:
	taken.clear()
	last = Vector2.INF


## Gäste nur an sichtbaren Tischen. Derselbe Platz hat bei Rückkehr dieselben Gäste.
func _terrace(table: Transform3D, xy: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(xy)
	if rng.randf() < 0.30:
		return
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	for j in range(rng.randi_range(1,2)):
		var pos := Vector3(side*0.41, -0.365, 0.78 if j == 0 else -0.78)
		var xf := table.translated_local(pos).rotated_local(Vector3.UP, PI*j)
		seats.append([xf,Vehicles.outfit(rng),rng.randf()*TAU])
