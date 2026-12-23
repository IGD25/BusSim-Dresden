extends RefCounted
## Prozedurale Modelle für Stadtdetails: Bäume, Laternen, Ampeln, Bänke, Wartehäuschen, Haltestellenschild.
## Alle Modelle werden einmal gebaut und von MultiMeshes geteilt.

static var _cache: Dictionary = {}
static var _lamp_glow: StandardMaterial3D
static var _shelter_glow: StandardMaterial3D
static var _foliage: ShaderMaterial


static func set_night(k: float) -> void:
	if _lamp_glow:
		_lamp_glow.emission_energy_multiplier = 0.2 + 6.0 * k
	if _shelter_glow:
		_shelter_glow.emission_energy_multiplier = 0.1 + 2.5 * k
	if _foliage:
		_foliage.set_shader_parameter("night", k)


static func _mat(col: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


## Fügt ein Primitiv-Mesh mit Transformation in einen SurfaceTool ein (Normale mitdrehen)
static func _append(st: SurfaceTool, prim: PrimitiveMesh, xf: Transform3D, jitter: float = 0.0, seed: int = 0) -> void:
	var arr: Array = prim.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var vj := PackedVector3Array()
	vj.resize(v.size())
	# Gleiche Positionen gleich verschieben (sonst entstehen Risse an den Nähten)
	var moved: Dictionary = {}
	for i in range(v.size()):
		var p: Vector3 = v[i]
		if jitter > 0.0:
			var key := Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))
			if not moved.has(key):
				moved[key] = p * (1.0 + rng.randf_range(-jitter, jitter))
			p = moved[key]
		vj[i] = p
	for k in idx:
		st.set_normal((xf.basis * n[k]).normalized())
		if uv.size() > k:
			st.set_uv(uv[k])
		st.add_vertex(xf * vj[k])


static func tree_mesh(kind: int) -> ArrayMesh:
	var key := "tree%d" % kind
	if _cache.has(key):
		return _cache[key]
	var mesh := ArrayMesh.new()
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 7
	cyl.rings = 1
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == 0:
		# Laubbaum: Stamm, zwei Äste, Krone aus mehreren verbeulten Kugeln
		cyl.top_radius = 0.14
		cyl.bottom_radius = 0.24
		cyl.height = 4.2
		_append(trunk, cyl, Transform3D(Basis(), Vector3(0, 2.1, 0)))
		var br := CylinderMesh.new()
		br.radial_segments = 5
		br.rings = 1
		br.top_radius = 0.05
		br.bottom_radius = 0.1
		br.height = 2.2
		_append(trunk, br, Transform3D(Basis(Vector3(0, 0, 1), 0.6), Vector3(-0.5, 4.4, 0)))
		_append(trunk, br, Transform3D(Basis(Vector3(1, 0, 0), 0.55), Vector3(0, 4.6, 0.55)))
		var sph := SphereMesh.new()
		sph.radial_segments = 9
		sph.rings = 5
		var blobs := [
			[Vector3(0, 7.2, 0), 3.1], [Vector3(1.4, 6.4, 0.6), 2.3], [Vector3(-1.3, 6.6, -0.5), 2.4],
			[Vector3(0.3, 8.6, -0.4), 2.2], [Vector3(-0.4, 6.1, 1.4), 2.0], [Vector3(0.6, 5.8, -1.4), 1.9],
		]
		var s := 0
		for b in blobs:
			var r: float = b[1]
			sph.radius = r
			sph.height = r * 1.7
			_append(crown, sph, Transform3D(Basis(), b[0]), 0.16, 11 + s)
			s += 1
	else:
		# Nadelbaum: dünner Stamm, gestapelte Kegel
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.2
		cyl.height = 3.0
		_append(trunk, cyl, Transform3D(Basis(), Vector3(0, 1.5, 0)))
		var cone := CylinderMesh.new()
		cone.radial_segments = 9
		cone.rings = 1
		cone.top_radius = 0.0
		var y := 2.2
		var rr := 2.6
		for i in range(4):
			cone.bottom_radius = rr
			cone.height = rr * 1.6
			_append(crown, cone, Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(0, y + rr * 0.8, 0)), 0.08, 30 + i)
			y += rr * 0.95
			rr *= 0.75
	trunk.commit(mesh)
	crown.commit(mesh)
	mesh.surface_set_material(0, _mat(Color(0.25, 0.19, 0.14), 0.95))
	if _foliage == null:
		_foliage = ShaderMaterial.new()
		_foliage.shader = load("res://shaders/foliage.gdshader")
	mesh.surface_set_material(1, _foliage)
	_cache[key] = mesh
	return mesh


static func bush_mesh() -> ArrayMesh:
	if _cache.has("bush"):
		return _cache["bush"]
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sph := SphereMesh.new()
	sph.radial_segments = 8
	sph.rings = 5
	var blobs := [[Vector3(0, 0.55, 0), 0.8], [Vector3(0.55, 0.45, 0.2), 0.6], [Vector3(-0.45, 0.4, -0.25), 0.65]]
	var s := 0
	for b in blobs:
		sph.radius = b[1]
		sph.height = float(b[1]) * 1.6
		_append(st, sph, Transform3D(Basis(), b[0]), 0.18, 70 + s)
		s += 1
	st.commit(mesh)
	if _foliage == null:
		_foliage = ShaderMaterial.new()
		_foliage.shader = load("res://shaders/foliage.gdshader")
	mesh.surface_set_material(0, _foliage)
	_cache["bush"] = mesh
	return mesh


static func lamp_mesh() -> ArrayMesh:
	if _cache.has("lamp"):
		return _cache["lamp"]
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole := CylinderMesh.new()
	pole.radial_segments = 8
	pole.rings = 1
	pole.top_radius = 0.06
	pole.bottom_radius = 0.1
	pole.height = 6.4
	_append(st, pole, Transform3D(Basis(), Vector3(0, 3.2, 0)))
	var base := CylinderMesh.new()
	base.radial_segments = 8
	base.rings = 1
	base.top_radius = 0.13
	base.bottom_radius = 0.16
	base.height = 0.9
	_append(st, base, Transform3D(Basis(), Vector3(0, 0.45, 0)))
	var arm := BoxMesh.new()
	arm.size = Vector3(0.07, 0.07, 1.4)
	_append(st, arm, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 6.35, -0.65)))
	var hood := BoxMesh.new()
	hood.size = Vector3(0.36, 0.12, 0.62)
	_append(st, hood, Transform3D(Basis(), Vector3(0, 6.38, -1.25)))
	st.commit(mesh)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lens := BoxMesh.new()
	lens.size = Vector3(0.28, 0.04, 0.5)
	_append(glow, lens, Transform3D(Basis(), Vector3(0, 6.3, -1.25)))
	glow.commit(mesh)
	mesh.surface_set_material(0, _mat(Color(0.2, 0.22, 0.22), 0.5, 0.6))
	_lamp_glow = _mat(Color(1.0, 0.95, 0.85), 0.3)
	_lamp_glow.emission_enabled = true
	_lamp_glow.emission = Color(1.0, 0.82, 0.55)
	_lamp_glow.emission_energy_multiplier = 0.2
	mesh.surface_set_material(1, _lamp_glow)
	_cache["lamp"] = mesh
	return mesh


static func signal_mesh() -> ArrayMesh:
	if _cache.has("signal"):
		return _cache["signal"]
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole := CylinderMesh.new()
	pole.radial_segments = 8
	pole.rings = 1
	pole.top_radius = 0.06
	pole.bottom_radius = 0.07
	pole.height = 3.4
	_append(st, pole, Transform3D(Basis(), Vector3(0, 1.7, 0)))
	var head := BoxMesh.new()
	head.size = Vector3(0.36, 1.05, 0.26)
	_append(st, head, Transform3D(Basis(), Vector3(0, 3.0, -0.12)))
	var visor := BoxMesh.new()
	visor.size = Vector3(0.3, 0.03, 0.18)
	for i in range(3):
		_append(st, visor, Transform3D(Basis(), Vector3(0, 3.4 - i * 0.32, -0.32)))
	st.commit(mesh)
	# Lichtfläche: ein Rechteck vorn, der Shader wählt Rot/Gelb/Grün nach Zeit
	var lt := SurfaceTool.new()
	lt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.92)
	_append(lt, q, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 3.0, -0.272)))
	lt.commit(mesh)
	mesh.surface_set_material(0, _mat(Color(0.12, 0.12, 0.12), 0.6, 0.3))
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/signal.gdshader")
	mesh.surface_set_material(1, sm)
	_cache["signal"] = mesh
	return mesh


static func bench_mesh() -> ArrayMesh:
	if _cache.has("bench"):
		return _cache["bench"]
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seat := BoxMesh.new()
	seat.size = Vector3(1.8, 0.06, 0.42)
	_append(st, seat, Transform3D(Basis(), Vector3(0, 0.45, 0)))
	var back := BoxMesh.new()
	back.size = Vector3(1.8, 0.4, 0.05)
	_append(st, back, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.75, 0.22)))
	st.commit(mesh)
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leg := BoxMesh.new()
	leg.size = Vector3(0.06, 0.45, 0.42)
	for x in [-0.75, 0.75]:
		_append(st2, leg, Transform3D(Basis(), Vector3(x, 0.225, 0)))
	st2.commit(mesh)
	mesh.surface_set_material(0, _mat(Color(0.42, 0.28, 0.16), 0.8))
	mesh.surface_set_material(1, _mat(Color(0.15, 0.16, 0.16), 0.5, 0.6))
	_cache["bench"] = mesh
	return mesh


static func shelter_mesh() -> ArrayMesh:
	if _cache.has("shelter"):
		return _cache["shelter"]
	# Wartehäuschen: offen zur Straße (-Z), Rückwand und Seiten aus Glas, flaches Dach
	var mesh := ArrayMesh.new()
	var fr := SurfaceTool.new()
	fr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var post := BoxMesh.new()
	post.size = Vector3(0.08, 2.4, 0.08)
	for x in [-1.9, 0.0, 1.9]:
		_append(fr, post, Transform3D(Basis(), Vector3(x, 1.2, 0.7)))
	for x in [-1.9, 1.9]:
		_append(fr, post, Transform3D(Basis(), Vector3(x, 1.2, -0.6)))
	var roof := BoxMesh.new()
	roof.size = Vector3(4.2, 0.12, 1.7)
	_append(fr, roof, Transform3D(Basis(), Vector3(0, 2.46, 0.05)))
	var seat := BoxMesh.new()
	seat.size = Vector3(2.0, 0.06, 0.35)
	_append(fr, seat, Transform3D(Basis(), Vector3(-0.6, 0.48, 0.45)))
	fr.commit(mesh)
	var gl := SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pane := BoxMesh.new()
	pane.size = Vector3(3.8, 1.9, 0.02)
	_append(gl, pane, Transform3D(Basis(), Vector3(0, 1.25, 0.7)))
	var side := BoxMesh.new()
	side.size = Vector3(0.02, 1.9, 1.2)
	for x in [-1.9, 1.9]:
		_append(gl, side, Transform3D(Basis(), Vector3(x, 1.25, 0.05)))
	gl.commit(mesh)
	var ad := SurfaceTool.new()
	ad.begin(Mesh.PRIMITIVE_TRIANGLES)
	var board := BoxMesh.new()
	board.size = Vector3(0.05, 1.6, 1.1)
	_append(ad, board, Transform3D(Basis(), Vector3(1.93, 1.3, 0.05)))
	ad.commit(mesh)
	mesh.surface_set_material(0, _mat(Color(0.25, 0.27, 0.28), 0.45, 0.7))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.8, 0.85, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	mesh.surface_set_material(1, glass)
	_shelter_glow = _mat(Color(0.9, 0.92, 0.95), 0.4)
	_shelter_glow.emission_enabled = true
	_shelter_glow.emission = Color(0.85, 0.9, 1.0)
	_shelter_glow.emission_energy_multiplier = 0.1
	mesh.surface_set_material(2, _shelter_glow)
	_cache["shelter"] = mesh
	return mesh


static func stop_sign_mesh() -> ArrayMesh:
	if _cache.has("stopsign"):
		return _cache["stopsign"]
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole := CylinderMesh.new()
	pole.radial_segments = 8
	pole.rings = 1
	pole.top_radius = 0.045
	pole.bottom_radius = 0.045
	pole.height = 3.0
	_append(st, pole, Transform3D(Basis(), Vector3(0, 1.5, 0)))
	var table := BoxMesh.new()
	table.size = Vector3(0.55, 0.4, 0.03)
	_append(st, table, Transform3D(Basis(), Vector3(0, 2.3, 0)))
	st.commit(mesh)
	var disc := SurfaceTool.new()
	disc.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := CylinderMesh.new()
	d.radial_segments = 20
	d.rings = 1
	d.top_radius = 0.3
	d.bottom_radius = 0.3
	d.height = 0.03
	_append(disc, d, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 2.78, 0)))
	disc.commit(mesh)
	mesh.surface_set_material(0, _mat(Color(0.6, 0.62, 0.62), 0.4, 0.7))
	var yel := _mat(Color(0.98, 0.82, 0.1), 0.5)
	mesh.surface_set_material(1, yel)
	_cache["stopsign"] = mesh
	return mesh
