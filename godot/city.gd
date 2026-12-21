extends Node3D
## Baut die Stadt aus den vorbereiteten Daten (res://data/city.json und res://data/chunks/*.glb).
## Die Geometrie (Fassaden, Dächer, Straßen, Gehwege, Wasser, Markierungen) kommt fertig aus
## dem Python-Werkzeug osm2/build_city.py. Hier werden nur Materialien zugewiesen, Kollisionen
## erzeugt und Bäume, Laternen, Ampeln, Bänke und Haltestellen als Instanzen gesetzt.

const TreeKit = preload("res://props.gd")
const Terrain = preload("res://terrain.gd")

const LAYER_WORLD := 1
const LAYER_DETAIL := 2
const HALF_W := [2.2, 3.5, 3.0, 3.8, 4.5, 3.5, 5.5, 3.5, 6.5, 4.0, 7.5, 4.0, 9.0, 4.5, 3.5]

var data: Dictionary = {}
var stop_pos: Array = []          # Vector3 je Haltestelle
var stop_names: Array = []        # Name je Haltestelle
var stop_yaw: Array = []
var spawn := Vector3.ZERO         # Startpunkt: nächste Hauptstraße am Altmarkt
var spawn_yaw := 0.0
var road_hash: Dictionary = {}    # Zelle (20 m) -> Array [Vector2 Punkt, Straßenindex]
var lamp_heads := PackedVector3Array()
var mats: Dictionary = {}
var detail_nodes: Array = []      # Nodes, deren Sichtweite von der Grafikstufe abhängt
var far_nodes: Array = []         # Gebäude-Meshes je Kachel (Sichtweite nach Grafikstufe)
var tree_dist := 1200.0
var night := 0.0


func build(quality: int = 2, lite: bool = false) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	Terrain.load_data(data)
	tree_dist = [350.0, 700.0, 1200.0, 2000.0, 3500.0][clampi(quality, 0, 4)]
	_make_materials()
	_index_roads()
	_find_spawn()
	_build_outer_ground()
	if lite:
		# Nur Daten (für Test-Bots ohne Grafik): Haltestellen ohne Modelle
		for s in data["stops"]:
			stop_pos.append(Vector3(float(s[1]), Terrain.at(float(s[1]), float(s[2])), float(s[2])))
			stop_names.append(s[0])
			stop_yaw.append(float(s[4]) if s.size() > 4 else 0.0)
		return
	_load_chunks(quality)
	_build_props(quality)
	_build_stops()


func _shader_mat(path: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _make_materials() -> void:
	var g := "res://shaders/ground.gdshader"
	mats["walls"] = _shader_mat("res://shaders/facade.gdshader")
	mats["roofs"] = _shader_mat("res://shaders/roof.gdshader")
	mats["base"] = _shader_mat(g, {"kind": 3})
	mats["green"] = _shader_mat(g, {"kind": 2})
	mats["roads"] = _shader_mat(g, {"kind": 0})
	mats["pave"] = _shader_mat(g, {"kind": 1})
	mats["curbs"] = _shader_mat(g, {"kind": 4})
	mats["marks"] = _shader_mat(g, {"kind": 5})
	mats["ballast"] = _shader_mat(g, {"kind": 6})
	mats["rails"] = _shader_mat(g, {"kind": 7})
	mats["banks"] = _shader_mat(g, {"kind": 8})
	mats["bridges"] = _shader_mat(g, {"kind": 9})
	mats["water"] = _shader_mat("res://shaders/water.gdshader")


## Tageszeit und Wetter an alle Stadt-Materialien weitergeben (0 = Tag, 1 = Nacht)
func set_ambience(night_k: float, wet: float) -> void:
	night = night_k
	for k in mats:
		var m: ShaderMaterial = mats[k]
		m.set_shader_parameter("night", night_k)
		m.set_shader_parameter("wetness", wet)
	TreeKit.set_night(night_k)


func _index_roads() -> void:
	var ri := 0
	for r in data["roads"]:
		var flat: Array = r[2]
		for i in range(0, flat.size() - 1, 2):
			var k := Vector2i(floori(flat[i] / 20.0), floori(flat[i + 1] / 20.0))
			if not road_hash.has(k):
				road_hash[k] = []
			road_hash[k].append([Vector2(flat[i], flat[i + 1]), ri])
		ri += 1


## Name der Straße, die am nächsten an p liegt (leer, wenn keine in 25 m)
func street_at(p: Vector3) -> String:
	var q := Vector2(p.x, p.z)
	var cx: int = floori(q.x / 20.0)
	var cz: int = floori(q.y / 20.0)
	var best := 25.0
	var bi := -1
	for ix in range(cx - 1, cx + 2):
		for iz in range(cz - 1, cz + 2):
			var k := Vector2i(ix, iz)
			if road_hash.has(k):
				for e in road_hash[k]:
					var d: float = q.distance_to(e[0])
					if d < best:
						best = d
						bi = e[1]
	if bi < 0:
		return ""
	var r: Array = data["roads"][bi]
	if r.size() > 6:
		return str(data["names"][int(r[6])])
	return ""


func near_road(p: Vector2, r: float) -> bool:
	var cx: int = floori(p.x / 20.0)
	var cz: int = floori(p.y / 20.0)
	for ix in range(cx - 1, cx + 2):
		for iz in range(cz - 1, cz + 2):
			var k := Vector2i(ix, iz)
			if road_hash.has(k):
				for e in road_hash[k]:
					if p.distance_to(e[0]) < r:
						return true
	return false


func _find_spawn() -> void:
	var best := 1.0e9
	for r in data["roads"]:
		if int(r[0]) < 3:
			continue
		var flat: Array = r[2]
		for i in range(0, flat.size() - 3, 2):
			var a := Vector2(flat[i], flat[i + 1])
			var b := Vector2(flat[i + 2], flat[i + 3])
			var d: float = a.length()
			if d < best and a.distance_to(b) > 0.5:
				best = d
				var dir: Vector2 = (b - a).normalized()
				spawn = Vector3(a.x, 0.0, a.y)
				spawn_yaw = atan2(-dir.x, -dir.y)


## Startpunkt: k = 0 der feste Punkt am Altmarkt, sonst ein Punkt auf einer Hauptstraße in der Nähe
var spawn_list: Array = []


func spawn_point(k: int) -> Array:
	if k == 0:
		return [spawn, spawn_yaw]
	if spawn_list.is_empty():
		for r in data["roads"]:
			if int(r[0]) < 4:
				continue
			var flat: Array = r[2]
			for i in range(0, flat.size() - 3, 6):
				var a := Vector2(flat[i], flat[i + 1])
				var b := Vector2(flat[i + 2], flat[i + 3])
				if a.length() < 700.0 and a.distance_to(b) > 2.0:
					var dir: Vector2 = (b - a).normalized()
					spawn_list.append([Vector3(a.x, 0.0, a.y), atan2(-dir.x, -dir.y)])
	if spawn_list.is_empty():
		return [spawn, spawn_yaw]
	return spawn_list[absi(k) % spawn_list.size()]


func _build_outer_ground() -> void:
	# Boden außerhalb des Stadtausschnitts, folgt dem Gelände (Etappe 23). Innen liegt das Kachelraster
	# der Stadt mit eigenem Boden. Der Außenboden reicht 40 m unter die Kacheln und liegt 0,4 m tiefer,
	# damit an der Grenze keine Spalten entstehen. Keine Kollision: Fahrzeuge folgen terrain.gd.
	var g: Rect2 = grid_rect().grow(-40.0)
	var far := 16000.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near := Rect2(Terrain.x0, Terrain.z0, float(Terrain.nx - 1) * Terrain.g, float(Terrain.nz - 1) * Terrain.g)
	if Terrain.flat or Terrain.h.is_empty():
		near = Rect2(-8000.0, -8000.0, 16000.0, 16000.0)
	_ground_grid(st, near, 40.0, g, Rect2())
	_ground_grid(st, Rect2(-far, -far, 2.0 * far, 2.0 * far), 400.0, near, near)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mats["base"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Gitter aus Vierecken über r (Kantenlänge step), ohne Zellen, die ganz in hole liegen
func _ground_grid(st: SurfaceTool, r: Rect2, step: float, hole: Rect2, clamp_to: Rect2) -> void:
	var nx: int = int(ceil(r.size.x / step))
	var nz: int = int(ceil(r.size.y / step))
	for j in range(nz):
		for i in range(nx):
			var x0: float = r.position.x + float(i) * step
			var z0: float = r.position.y + float(j) * step
			var x1: float = minf(x0 + step, r.end.x)
			var z1: float = minf(z0 + step, r.end.y)
			var cell := Rect2(x0, z0, x1 - x0, z1 - z0)
			if hole.size.x > 0.0 and hole.encloses(cell):
				continue
			var vs := [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]
			for k in range(4):
				var v: Vector3 = vs[k]
				var qx: float = v.x
				var qz: float = v.z
				if clamp_to.size.x > 0.0:
					qx = clampf(qx, clamp_to.position.x, clamp_to.end.x)
					qz = clampf(qz, clamp_to.position.y, clamp_to.end.y)
				v.y = Terrain.at(qx, qz) - 0.4
				vs[k] = v
			for v in [vs[0], vs[1], vs[2], vs[0], vs[2], vs[3]]:
				st.set_normal(Terrain.normal(v.x, v.z))
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)


## Fläche, die das Kachelraster abdeckt (x, z)
func grid_rect() -> Rect2:
	var chunk: float = float(data.get("chunk", 600.0))
	var i0 := 1 << 20
	var i1 := -(1 << 20)
	var j0 := 1 << 20
	var j1 := -(1 << 20)
	for ch in data["chunks"]:
		i0 = mini(i0, int(ch[1]))
		i1 = maxi(i1, int(ch[1]))
		j0 = mini(j0, int(ch[2]))
		j1 = maxi(j1, int(ch[2]))
	return Rect2(i0 * chunk, j0 * chunk, (i1 - i0 + 1) * chunk, (j1 - j0 + 1) * chunk)


## Spielbereich laut city.json (x0, z0, x1, z1)
func bounds() -> Rect2:
	if data.has("bounds"):
		var b: Array = data["bounds"]
		return Rect2(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
	var h: float = float(data.get("half", 2800.0))
	return Rect2(-h, -h, 2.0 * h, 2.0 * h)


func _load_chunks(quality: int) -> void:
	for ch in data["chunks"]:
		var path: String = "res://data/chunks/" + str(ch[0])
		var ps: PackedScene = load(path)
		if ps == null:
			push_warning("Kachel fehlt: " + path)
			continue
		var root: Node3D = ps.instantiate()
		add_child(root)
		for c in root.get_children():
			if not (c is MeshInstance3D):
				continue
			var mi: MeshInstance3D = c
			var nm: String = str(mi.name)
			if nm.begins_with("col"):
				var body := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				var shape := ConcavePolygonShape3D.new()
				shape.set_faces(mi.mesh.get_faces())
				shape.backface_collision = true
				cs.shape = shape
				body.add_child(cs)
				add_child(body)
				mi.queue_free()
				continue
			var key := nm
			for k in mats:
				if nm.begins_with(k):
					key = k
					break
			if mats.has(key):
				mi.material_override = mats[key]
			mi.layers = LAYER_WORLD
			if key in ["walls", "roofs", "bridges"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				far_nodes.append(mi)
			else:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if key in ["marks", "rails", "curbs"]:
				mi.visibility_range_end = [250.0, 450.0, 700.0, 1100.0, 1800.0][clampi(quality, 0, 4)]
				mi.visibility_range_end_margin = 40.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				mi.layers = LAYER_WORLD | LAYER_DETAIL
				detail_nodes.append(mi)
	set_far_range(quality)


## Weit entfernte Gebäude (im Dunst) nicht zeichnen; Ultra und Maximal zeichnen alles
func set_far_range(quality: int) -> void:
	var far_end: float = [1700.0, 2500.0, 3500.0, 0.0, 0.0][clampi(quality, 0, 4)]
	for n in far_nodes:
		var mi: MeshInstance3D = n
		mi.visibility_range_end = far_end
		mi.visibility_range_end_margin = 150.0 if far_end > 0.0 else 0.0


func _build_props(quality: int) -> void:
	var chunk: float = float(data.get("chunk", 600.0))
	var dens: float = [0.35, 0.7, 1.0, 1.0, 1.0][clampi(quality, 0, 4)]
	# Bäume je Kachel und Art sammeln
	var groups: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for t in data["trees"]:
		if rng.randf() > dens:
			continue
		var key := Vector3i(floori(float(t[0]) / chunk), floori(float(t[1]) / chunk), int(t[3]))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	for key in groups:
		var arr: Array = groups[key]
		var kind: int = key.z
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = TreeKit.tree_mesh(kind)
		mm.instance_count = arr.size()
		for i in range(arr.size()):
			var t: Array = arr[i]
			var h: float = float(t[2])
			var s: float = clampf(h / 11.0, 0.55, 1.9) * rng.randf_range(0.9, 1.1)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.85, 1.15), s, s * rng.randf_range(0.85, 1.15)))
			mm.set_instance_transform(i, Transform3D(b, Vector3(float(t[0]), Terrain.at(float(t[0]), float(t[1])) - 0.1, float(t[1]))))
			mm.set_instance_color(i, Color(rng.randf(), rng.randf(), rng.randf(), 1.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.layers = LAYER_DETAIL
		mmi.visibility_range_end = tree_dist
		mmi.visibility_range_end_margin = 60.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality >= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		detail_nodes.append(mmi)
	# Büsche in Parks
	if quality >= 1 and data.has("bushes"):
		var bgroups: Dictionary = {}
		for bsh in data["bushes"]:
			var key := Vector2i(floori(float(bsh[0]) / chunk), floori(float(bsh[1]) / chunk))
			if not bgroups.has(key):
				bgroups[key] = []
			bgroups[key].append(bsh)
		for key in bgroups:
			var arr: Array = bgroups[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = TreeKit.bush_mesh()
			mm.instance_count = arr.size()
			for i in range(arr.size()):
				var bsh: Array = arr[i]
				var s: float = float(bsh[2])
				var bb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.8, 1.3), s * rng.randf_range(0.7, 1.0), s))
				mm.set_instance_transform(i, Transform3D(bb, Vector3(float(bsh[0]), Terrain.at(float(bsh[0]), float(bsh[1])) - 0.05, float(bsh[1]))))
				mm.set_instance_color(i, Color(rng.randf() * 0.7, rng.randf() * 0.5, rng.randf(), 1.0))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.layers = LAYER_DETAIL
			mmi.visibility_range_end = [150.0, 300.0, 450.0, 700.0, 1200.0][clampi(quality, 0, 4)]
			mmi.visibility_range_end_margin = 30.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
	# Laternen
	var lamp_groups: Dictionary = {}
	for l in data["lamps"]:
		var key := Vector2i(floori(float(l[0]) / chunk), floori(float(l[1]) / chunk))
		if not lamp_groups.has(key):
			lamp_groups[key] = []
		lamp_groups[key].append(l)
	for key in lamp_groups:
		var arr: Array = lamp_groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = TreeKit.lamp_mesh()
		mm.instance_count = arr.size()
		for i in range(arr.size()):
			var l: Array = arr[i]
			var yaw: float = float(l[2])
			if int(l[3]) == 0:
				yaw = _yaw_to_road(Vector2(float(l[0]), float(l[1])))
			var ly: float = float(l[4]) if l.size() > 4 else Terrain.at(float(l[0]), float(l[1]))
			var pos := Vector3(float(l[0]), ly, float(l[1]))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), pos))
			lamp_heads.append(pos + Basis(Vector3.UP, yaw) * Vector3(0.0, 6.3, -1.2))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.layers = LAYER_DETAIL
		mmi.visibility_range_end = [200.0, 400.0, 700.0, 1000.0, 1600.0][clampi(quality, 0, 4)]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		detail_nodes.append(mmi)
	# Ampeln
	if data["signals"].size() > 0:
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.use_custom_data = true
		mm2.mesh = TreeKit.signal_mesh()
		mm2.instance_count = data["signals"].size()
		for i in range(data["signals"].size()):
			var s: Array = data["signals"][i]
			mm2.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(s[2])), Vector3(float(s[0]), Terrain.at(float(s[0]), float(s[1])), float(s[1]))))
			# Phase je Kreuzung: Querrichtung um eine halbe Periode versetzt
			var ph: float = fposmod(float(s[0]) * 0.013 + float(s[1]) * 0.007, 1.0)
			if absf(sin(float(s[2]))) > 0.7:
				ph = fposmod(ph + 0.5, 1.0)
			mm2.set_instance_custom_data(i, Color(ph, 0.0, 0.0, 0.0))
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.multimesh = mm2
		mmi2.layers = LAYER_DETAIL
		mmi2.visibility_range_end = 500.0
		mmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi2)
	# Bänke (nur ab mittlerer Stufe)
	if quality >= 1 and data["benches"].size() > 0:
		var mm3 := MultiMesh.new()
		mm3.transform_format = MultiMesh.TRANSFORM_3D
		mm3.mesh = TreeKit.bench_mesh()
		mm3.instance_count = data["benches"].size()
		for i in range(data["benches"].size()):
			var bn: Array = data["benches"][i]
			var yaw2: float = _yaw_to_road(Vector2(float(bn[0]), float(bn[1])))
			mm3.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw2), Vector3(float(bn[0]), Terrain.at(float(bn[0]), float(bn[1])) + 0.15, float(bn[1]))))
		var mmi3 := MultiMeshInstance3D.new()
		mmi3.multimesh = mm3
		mmi3.layers = LAYER_DETAIL
		mmi3.visibility_range_end = 180.0
		mmi3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi3)


## Richtung von p zur nächsten Straße (für Laternen ohne Richtung und Bänke)
func _yaw_to_road(p: Vector2) -> float:
	var cx: int = floori(p.x / 20.0)
	var cz: int = floori(p.y / 20.0)
	var best := 1.0e9
	var bq := p + Vector2(0.0, -1.0)
	for ix in range(cx - 1, cx + 2):
		for iz in range(cz - 1, cz + 2):
			var k := Vector2i(ix, iz)
			if road_hash.has(k):
				for e in road_hash[k]:
					var d: float = p.distance_squared_to(e[0])
					if d < best:
						best = d
						bq = e[0]
	var dir: Vector2 = bq - p
	if dir.length() < 0.01:
		return 0.0
	return atan2(-dir.x, -dir.y)


func _build_stops() -> void:
	var shelter_mesh: Mesh = TreeKit.shelter_mesh()
	var sign_mesh: Mesh = TreeKit.stop_sign_mesh()
	for s in data["stops"]:
		var p := Vector3(float(s[1]), Terrain.at(float(s[1]), float(s[2])), float(s[2]))
		stop_pos.append(p)
		stop_names.append(s[0])
		var yaw: float = float(s[4]) if s.size() > 4 else 0.0
		stop_yaw.append(yaw)
		var root := Node3D.new()
		root.position = p
		root.rotation.y = yaw
		add_child(root)
		var sign := MeshInstance3D.new()
		sign.mesh = sign_mesh
		sign.position = Vector3(-1.8, 0.15, 0.0)
		sign.layers = LAYER_DETAIL
		sign.visibility_range_end = 350.0
		root.add_child(sign)
		var lbl := Label3D.new()
		lbl.text = "H"
		lbl.font_size = 64
		lbl.pixel_size = 0.006
		lbl.modulate = Color(0.05, 0.45, 0.2)
		lbl.outline_size = 0
		lbl.position = Vector3(-1.8, 2.78, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.visibility_range_end = 150.0
		lbl.double_sided = true
		root.add_child(lbl)
		var name_lbl := Label3D.new()
		name_lbl.text = str(s[0])
		name_lbl.font_size = 40
		name_lbl.pixel_size = 0.005
		name_lbl.modulate = Color(0.1, 0.1, 0.1)
		name_lbl.outline_size = 0
		name_lbl.position = Vector3(-1.8, 2.3, 0.0)
		name_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		name_lbl.visibility_range_end = 60.0
		root.add_child(name_lbl)
		if int(s[3]) == 1 or hash(str(s[0])) % 3 == 0:
			var sh := MeshInstance3D.new()
			sh.mesh = shelter_mesh
			sh.position = Vector3(1.5, 0.15, 1.0)
			sh.layers = LAYER_DETAIL
			sh.visibility_range_end = 450.0
			root.add_child(sh)


## Steht man an (x, z) auf einer Brücke? Ja, wenn dort ein Brückendeck ist und keine normale
## Straße (Knoten bis 15 m) daneben liegt. Wird nur nach dem Versetzen eines Fahrzeugs gebraucht.
func bridge_road_at(x: float, z: float) -> bool:
	if Terrain.decks(x, z).is_empty():
		return false
	var q := Vector2(x, z)
	var cx: int = floori(x / 20.0)
	var cz: int = floori(z / 20.0)
	for ix in range(cx - 1, cx + 2):
		for iz in range(cz - 1, cz + 2):
			var k := Vector2i(ix, iz)
			if road_hash.has(k):
				for e in road_hash[k]:
					var r: Array = data["roads"][e[1]]
					var br: bool = r.size() > 5 and (int(r[5]) & 1) != 0
					if not br and q.distance_to(e[0]) < 15.0:
						return false
	return true
