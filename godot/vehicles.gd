extends RefCounted
## Modelle für den KI-Verkehr: vier Autotypen und Fußgänger mit einfacher Laufbewegung.
## Autos: ein Mesh je Typ mit Oberflächen 0 Lack, 1 Glas, 2 Schwarz (Räder, Stoßfänger), 3 Lichter.

const CAR_COLS := [Color(0.75, 0.08, 0.07), Color(0.92, 0.92, 0.93), Color(0.12, 0.13, 0.15),
		Color(0.12, 0.3, 0.62), Color(0.55, 0.56, 0.58), Color(0.86, 0.8, 0.62), Color(0.22, 0.34, 0.24),
		Color(0.35, 0.36, 0.4), Color(0.95, 0.6, 0.12), Color(0.45, 0.12, 0.2)]

static var _meshes: Array = []
static var _paints: Array = []
static var _shared: Dictionary = {}


static func _std(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func paint(i: int) -> StandardMaterial3D:
	if _paints.is_empty():
		for c in CAR_COLS:
			var m := _std(c, 0.28, 0.35)
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.1
			_paints.append(m)
	return _paints[i % _paints.size()]


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n: Vector3 = (b - a).cross(c - a).normalized()
	for v in [a, c, b, a, d, c]:
		st.set_normal(n)
		st.add_vertex(v)


## Quader mit abgeschrägten oberen Kanten (für Karosserie)
static func _slab(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, bevel: float) -> void:
	var b := bevel
	# Seiten
	_quad(st, Vector3(x1, y0, z0), Vector3(x1, y1 - b, z0), Vector3(x1, y1 - b, z1), Vector3(x1, y0, z1))
	_quad(st, Vector3(x0, y0, z1), Vector3(x0, y1 - b, z1), Vector3(x0, y1 - b, z0), Vector3(x0, y0, z0))
	# Schrägen oben links/rechts
	_quad(st, Vector3(x1, y1 - b, z0), Vector3(x1 - b, y1, z0 + b), Vector3(x1 - b, y1, z1 - b), Vector3(x1, y1 - b, z1))
	_quad(st, Vector3(x0, y1 - b, z1), Vector3(x0 + b, y1, z1 - b), Vector3(x0 + b, y1, z0 + b), Vector3(x0, y1 - b, z0))
	# Oberseite
	_quad(st, Vector3(x0 + b, y1, z0 + b), Vector3(x0 + b, y1, z1 - b), Vector3(x1 - b, y1, z1 - b), Vector3(x1 - b, y1, z0 + b))
	# Front und Heck (mit Schräge)
	_quad(st, Vector3(x0, y0, z0), Vector3(x0, y1 - b, z0), Vector3(x1, y1 - b, z0), Vector3(x1, y0, z0))
	_quad(st, Vector3(x0, y1 - b, z0), Vector3(x0 + b, y1, z0 + b), Vector3(x1 - b, y1, z0 + b), Vector3(x1, y1 - b, z0))
	_quad(st, Vector3(x1, y0, z1), Vector3(x1, y1 - b, z1), Vector3(x0, y1 - b, z1), Vector3(x0, y0, z1))
	_quad(st, Vector3(x1, y1 - b, z1), Vector3(x1 - b, y1, z1 - b), Vector3(x0 + b, y1, z1 - b), Vector3(x0, y1 - b, z1))


## Kabine: Seitenprofil (z, y) als Trapez, in der Breite w
static func _cabin(glass: SurfaceTool, roof: SurfaceTool, w: float, y0: float, top: float, z0: float, z1: float, front_run: float, rear_run: float) -> void:
	var h := w * 0.5
	var r := h - 0.08
	var a := Vector3(-h, y0, z0)
	var b := Vector3(-r, top, z0 + front_run)
	var c := Vector3(-r, top, z1 - rear_run)
	var d := Vector3(-h, y0, z1)
	var a2 := Vector3(h, y0, z0)
	var b2 := Vector3(r, top, z0 + front_run)
	var c2 := Vector3(r, top, z1 - rear_run)
	var d2 := Vector3(h, y0, z1)
	_quad(glass, a2, b2, b, a)       # Frontscheibe
	_quad(glass, d, c, c2, d2)       # Heckscheibe
	_quad(glass, a, b, c, d)         # links
	_quad(glass, d2, c2, b2, a2)     # rechts
	_quad(roof, b, b2, c2, c)        # Dach


static func car_mesh(kind: int) -> ArrayMesh:
	if _meshes.size() > kind and _meshes[kind] != null:
		return _meshes[kind]
	while _meshes.size() <= kind:
		_meshes.append(null)
	# Maße je Typ: Länge, Breite, Unterkante, Karosseriehöhe, Kabine z0, z1, Dachhöhe, Schrägen
	var spec: Array = [
		[4.1, 1.78, 0.28, 0.98, -0.75, 1.75, 1.48, 0.75, 0.35],   # Kleinwagen
		[4.7, 1.82, 0.28, 0.95, -0.9, 1.35, 1.45, 0.9, 0.65],     # Limousine
		[4.65, 1.9, 0.36, 1.12, -0.85, 1.95, 1.75, 0.7, 0.25],    # SUV
		[5.1, 1.98, 0.34, 1.05, -1.6, 2.5, 2.05, 0.55, 0.05],     # Transporter
	][kind]
	var L: float = spec[0]
	var Wd: float = spec[1]
	var y0: float = spec[2]
	var y1: float = spec[3]
	var cz0: float = spec[4]
	var cz1: float = spec[5]
	var top: float = spec[6]
	var paint_st := SurfaceTool.new()
	paint_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var black_st := SurfaceTool.new()
	black_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var light_st := SurfaceTool.new()
	light_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := Wd * 0.5
	_slab(paint_st, -hw, hw, y0, y1, -L * 0.5, L * 0.5, 0.12)
	_cabin(glass_st, paint_st, Wd * 0.92, y1 - 0.02, top, cz0, cz1, spec[7], spec[8])
	# Stoßfänger
	_slab(black_st, -hw - 0.01, hw + 0.01, y0 - 0.02, y0 + 0.22, -L * 0.5 - 0.04, -L * 0.5 + 0.25, 0.02)
	_slab(black_st, -hw - 0.01, hw + 0.01, y0 - 0.02, y0 + 0.22, L * 0.5 - 0.25, L * 0.5 + 0.04, 0.02)
	# Räder
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.33
	cyl.bottom_radius = 0.33
	cyl.height = 0.24
	cyl.radial_segments = 12
	cyl.rings = 1
	var arr: Array = cyl.get_mesh_arrays()
	var wz := L * 0.5 - 0.85
	for pz in [-wz, wz]:
		for px in [-hw + 0.1, hw - 0.1]:
			var xf := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(px, 0.33, pz))
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for k in idx:
				black_st.set_normal(xf.basis * n[k])
				black_st.add_vertex(xf * v[k])
	# Scheinwerfer vorn, Rücklichter hinten
	for sx in [-hw + 0.3, hw - 0.3]:
		_slab(light_st, sx - 0.2, sx + 0.2, y1 - 0.3, y1 - 0.12, -L * 0.5 - 0.02, -L * 0.5 + 0.02, 0.0)
		_slab(light_st, sx - 0.2, sx + 0.2, y1 - 0.3, y1 - 0.12, L * 0.5 - 0.02, L * 0.5 + 0.02, 0.0)
	var mesh := ArrayMesh.new()
	paint_st.commit(mesh)
	glass_st.commit(mesh)
	black_st.commit(mesh)
	light_st.commit(mesh)
	mesh.surface_set_material(0, paint(0))
	mesh.surface_set_material(1, _glass())
	mesh.surface_set_material(2, _std(Color(0.04, 0.04, 0.045), 0.7))
	mesh.surface_set_material(3, light_mat())
	_meshes[kind] = mesh
	return mesh


static func _glass() -> StandardMaterial3D:
	if not _shared.has("glass"):
		var g := _std(Color(0.05, 0.07, 0.09), 0.05, 0.2)
		g.metallic_specular = 0.9
		_shared["glass"] = g
	return _shared["glass"]


static func light_mat() -> StandardMaterial3D:
	if not _shared.has("light"):
		var m := _std(Color(1.0, 0.95, 0.85), 0.2)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.85, 0.6)
		m.emission_energy_multiplier = 0.3
		_shared["light"] = m
	return _shared["light"]


static func set_night(k: float) -> void:
	light_mat().emission_energy_multiplier = 0.3 + 4.0 * k


## Fußgänger: Knoten mit Beinen und Armen an Gelenken (für die Laufbewegung)
static func make_ped(rng: RandomNumberGenerator) -> Dictionary:
	if not _shared.has("limb"):
		var limb := CapsuleMesh.new()
		limb.radius = 0.075
		limb.height = 0.85
		limb.radial_segments = 6
		limb.rings = 2
		_shared["limb"] = limb
		var arm := CapsuleMesh.new()
		arm.radius = 0.055
		arm.height = 0.68
		arm.radial_segments = 6
		arm.rings = 2
		_shared["arm"] = arm
		var torso := CapsuleMesh.new()
		torso.radius = 0.19
		torso.height = 0.72
		torso.radial_segments = 8
		torso.rings = 2
		_shared["torso"] = torso
		var head := SphereMesh.new()
		head.radius = 0.11
		head.height = 0.24
		head.radial_segments = 8
		head.rings = 5
		_shared["head"] = head
	var skins := [Color(0.95, 0.78, 0.65), Color(0.85, 0.65, 0.5), Color(0.6, 0.42, 0.3), Color(0.4, 0.28, 0.2)]
	var tops := [Color(0.7, 0.1, 0.1), Color(0.1, 0.2, 0.45), Color(0.9, 0.9, 0.88), Color(0.15, 0.15, 0.16),
		Color(0.2, 0.45, 0.3), Color(0.85, 0.6, 0.2), Color(0.5, 0.5, 0.55), Color(0.45, 0.25, 0.45)]
	var pants := [Color(0.15, 0.17, 0.25), Color(0.1, 0.1, 0.1), Color(0.35, 0.3, 0.25), Color(0.3, 0.32, 0.38)]
	var skin_m := _std(skins[rng.randi() % skins.size()], 0.7)
	var top_m := _std(tops[rng.randi() % tops.size()], 0.85)
	var pant_m := _std(pants[rng.randi() % pants.size()], 0.85)
	var root := Node3D.new()
	var s: float = rng.randf_range(0.92, 1.08)
	root.scale = Vector3(s, s, s)
	var legs: Array = []
	for sx in [-0.1, 0.1]:
		var hip := Node3D.new()
		hip.position = Vector3(sx, 0.9, 0.0)
		root.add_child(hip)
		var leg := MeshInstance3D.new()
		leg.mesh = _shared["limb"]
		leg.position = Vector3(0.0, -0.43, 0.0)
		leg.material_override = pant_m
		hip.add_child(leg)
		legs.append(hip)
	var torso := MeshInstance3D.new()
	torso.mesh = _shared["torso"]
	torso.position = Vector3(0.0, 1.25, 0.0)
	torso.scale = Vector3(1.0, 1.0, 0.7)
	torso.material_override = top_m
	root.add_child(torso)
	var arms: Array = []
	for sx in [-0.24, 0.24]:
		var sh := Node3D.new()
		sh.position = Vector3(sx, 1.5, 0.0)
		root.add_child(sh)
		var arm := MeshInstance3D.new()
		arm.mesh = _shared["arm"]
		arm.position = Vector3(0.0, -0.32, 0.0)
		arm.material_override = top_m
		sh.add_child(arm)
		arms.append(sh)
	var head := MeshInstance3D.new()
	head.mesh = _shared["head"]
	head.position = Vector3(0.0, 1.73, 0.0)
	head.material_override = skin_m
	root.add_child(head)
	var hair := MeshInstance3D.new()
	hair.mesh = _shared["head"]
	hair.position = Vector3(0.0, 1.77, 0.02)
	hair.scale = Vector3(1.05, 0.75, 1.05)
	hair.material_override = _std([Color(0.1, 0.07, 0.05), Color(0.35, 0.22, 0.1), Color(0.75, 0.6, 0.35), Color(0.5, 0.5, 0.5)][rng.randi() % 4], 0.9)
	root.add_child(hair)
	return {"root": root, "legs": legs, "arms": arms}


## Straßenbahn-Abschnitt (10 m): gelb, dunkles Fensterband, helles Dach. front = mit Kopf
static func tram_section(front: bool) -> ArrayMesh:
	var key := "tram_f" if front else "tram_m"
	if _shared.has(key):
		return _shared[key]
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 1.15
	var z0 := -5.0
	var z1 := 5.0
	# Unterteil und Dach in Lack, Fensterband in Glas
	_slab(body, -hw, hw, 0.35, 1.25, z0, z1, 0.05)
	_slab(body, -hw, hw, 2.6, 3.3, z0, z1, 0.18)
	_slab(glass, -hw + 0.02, hw - 0.02, 1.25, 2.6, z0 + 0.05, z1 - 0.05, 0.0)
	# Holme zwischen den Fenstern
	var zz := z0 + 0.6
	while zz < z1 - 0.4:
		_slab(body, -hw - 0.01, hw + 0.01, 1.25, 2.6, zz, zz + 0.12, 0.0)
		zz += 1.6
	# Fahrwerk
	_slab(dark, -hw + 0.15, hw - 0.15, 0.05, 0.4, -2.8, -1.2, 0.0)
	_slab(dark, -hw + 0.15, hw - 0.15, 0.05, 0.4, 1.2, 2.8, 0.0)
	if front:
		# Kopf: schräge Frontscheibe
		_slab(body, -hw, hw, 0.35, 1.25, z0 - 0.9, z0, 0.2)
		_quad(glass, Vector3(-hw + 0.05, 1.25, z0 - 0.9), Vector3(-hw + 0.1, 2.6, z0 - 0.2), Vector3(hw - 0.1, 2.6, z0 - 0.2), Vector3(hw - 0.05, 1.25, z0 - 0.9))
		_quad(body, Vector3(-hw + 0.1, 2.6, z0 - 0.2), Vector3(-hw + 0.1, 3.2, z0), Vector3(hw - 0.1, 3.2, z0), Vector3(hw - 0.1, 2.6, z0 - 0.2))
	var mesh := ArrayMesh.new()
	body.commit(mesh)
	glass.commit(mesh)
	dark.commit(mesh)
	var paint_m := _std(Color(0.98, 0.76, 0.05), 0.3, 0.15)
	paint_m.clearcoat_enabled = true
	paint_m.clearcoat = 0.6
	mesh.surface_set_material(0, paint_m)
	mesh.surface_set_material(1, _glass())
	mesh.surface_set_material(2, _std(Color(0.06, 0.06, 0.07), 0.7))
	_shared[key] = mesh
	return mesh
