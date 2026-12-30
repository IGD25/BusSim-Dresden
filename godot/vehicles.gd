extends Node3D
## Modelle für den KI-Verkehr: vier Autotypen und Fußgänger mit einfacher Laufbewegung.
## Autos: ein Mesh je Typ mit Oberflächen 0 Lack, 1 Glas, 2 Schwarz, 3 Licht, 4 Metall, 5 Rücklicht.

const CAR_RANGE := 400.0
const PED_RANGE := 200.0
const CAR_COLS := [Color(0.75, 0.08, 0.07), Color(0.92, 0.92, 0.93), Color(0.12, 0.13, 0.15),
		Color(0.12, 0.3, 0.62), Color(0.55, 0.56, 0.58), Color(0.86, 0.8, 0.62), Color(0.22, 0.34, 0.24),
		Color(0.35, 0.36, 0.4), Color(0.95, 0.6, 0.12), Color(0.45, 0.12, 0.2)]

static var _meshes: Array = []
static var _shared: Dictionary = {}


static func _std(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


## Nur die Lackfläche nimmt die Instanzfarbe an, Glas, Räder und Lichter bleiben gleich.
static func _tinted(rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := _std(Color.WHITE, rough, metal)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	return m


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
	# Flächennormalen nach außen, auch von oben im geparkten Zustand sichtbar.
	_quad(glass, a, b, b2, a2)
	_quad(glass, d2, c2, c, d)
	_quad(glass, d, c, b, a)
	_quad(glass, a2, b2, c2, d2)
	_quad(roof, b, c, c2, b2)
	# Die B-Säulen trennen die Seitenscheiben ohne eine weitere Oberfläche.
	var mid := (z0 + front_run + z1 - rear_run) * 0.5
	for side in [-1, 1]:
		var sign_x := float(side)
		var lower := Vector3((h+0.006)*sign_x,y0,mid)
		var upper := Vector3((r+0.006)*sign_x,top,mid)
		var edge := Vector3.BACK*0.05*sign_x
		_quad(roof,lower-edge,upper-edge,upper+edge,lower+edge)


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
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tail := SurfaceTool.new()
	tail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := Wd * 0.5
	_slab(paint_st, -hw, hw, y0, y1, -L * 0.5, L * 0.5, 0.12)
	_cabin(glass_st, paint_st, Wd * 0.92, y1 - 0.02, top, cz0, cz1, spec[7], spec[8])
	# Stoßfänger
	_slab(black_st, -hw - 0.01, hw + 0.01, y0 - 0.02, y0 + 0.22, -L * 0.5 - 0.04, -L * 0.5 + 0.25, 0.02)
	_slab(black_st, -hw - 0.01, hw + 0.01, y0 - 0.02, y0 + 0.22, L * 0.5 - 0.25, L * 0.5 + 0.04, 0.02)
	# Blenden, Türgriffe und Spiegel bleiben auch aus Fußgängerhöhe zu erkennen.
	for side in [-1.0, 1.0]:
		var x: float = side * (hw + 0.008)
		_slab(trim, x - 0.009, x + 0.009, y0 + 0.11, y0 + 0.15, -1.0, 1.0, 0.0)
		_slab(black_st, x - 0.13, x + 0.13, y1, y1 + 0.13, cz0 + 0.13, cz0 + 0.30, 0.03)
		_slab(trim, x - 0.1, x + 0.1, y1 + 0.02, y1 + 0.11, cz0 + 0.30, cz0 + 0.31, 0.0)
		var divider: float = (cz0 + spec[7] + cz1 - spec[8]) * 0.5
		for z in [divider - 0.20, cz1 - 0.37]:
			_slab(trim, x - 0.015, x + 0.015, y1 - 0.24, y1 - 0.20, z - 0.10, z + 0.10, 0.0)
		_slab(black_st, x - 0.01, x + 0.01, y0 + 0.16, y1 - 0.12, divider - 0.007, divider + 0.007, 0.0)
		_slab(trim, x - 0.009, x + 0.009, y1 - 0.15, y1 - 0.12, cz0, cz1, 0.0)
		_slab(trim, -0.24, 0.24, y0 + 0.045, y0 + 0.16, side * (L * 0.5 + 0.05) - 0.005, side * (L * 0.5 + 0.05) + 0.005, 0.0)
	_slab(black_st, -0.38, 0.38, y1 - 0.35, y1 - 0.12, -L * 0.5 - 0.014, -L * 0.5, 0.0)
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
			var hub := Vector3(signf(px) * (hw + 0.024), 0.33, pz)
			for j in range(12):
				var a := Vector3.UP.rotated(Vector3.RIGHT, j * TAU / 12.0)
				var b := Vector3.UP.rotated(Vector3.RIGHT, (j + 1) * TAU / 12.0)
				var inner := 0.05 if j % 2 == 0 else 0.175
				_quad(trim, hub + a * inner, hub + b * inner, hub + b * 0.20, hub + a * 0.20)
	# Scheinwerfer vorn, Rücklichter hinten
	for sx in [-hw + 0.3, hw - 0.3]:
		_slab(light_st, sx - 0.2, sx + 0.2, y1 - 0.3, y1 - 0.12, -L * 0.5 - 0.02, -L * 0.5 + 0.02, 0.0)
		_slab(tail, sx - 0.2, sx + 0.2, y1 - 0.3, y1 - 0.12, L * 0.5 - 0.02, L * 0.5 + 0.02, 0.0)
	var mesh := ArrayMesh.new()
	paint_st.commit(mesh)
	glass_st.commit(mesh)
	black_st.commit(mesh)
	light_st.commit(mesh)
	trim.commit(mesh)
	tail.commit(mesh)
	var paint := _tinted(0.28, 0.35)
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.7
	paint.clearcoat_roughness = 0.1
	mesh.surface_set_material(0, paint)
	mesh.surface_set_material(1, _glass())
	mesh.surface_set_material(2, _std(Color(0.04, 0.04, 0.045), 0.7))
	mesh.surface_set_material(3, light_mat())
	var metal := _std(Color("bcc6d0"), 0.27, 0.42)
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(4, metal)
	mesh.surface_set_material(5, _std(Color("c22621"), 0.19))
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


## Gemeinsame Geometrie für alle Verkehrsteilnehmer. Nur die belegten Plätze
## vor visible_instance_count zeichnen, auch wenn ein Regler auf null steht.
const SKINS := [Color(0.95, 0.78, 0.65), Color(0.85, 0.65, 0.5), Color(0.6, 0.42, 0.3), Color(0.4, 0.28, 0.2)]
const TOPS := [Color(0.7, 0.1, 0.1), Color(0.1, 0.2, 0.45), Color(0.9, 0.9, 0.88), Color(0.15, 0.15, 0.16),
		Color(0.2, 0.45, 0.3), Color(0.85, 0.6, 0.2), Color(0.5, 0.5, 0.55), Color(0.45, 0.25, 0.45)]
const PANTS := [Color(0.15, 0.17, 0.25), Color(0.1, 0.1, 0.1), Color(0.35, 0.3, 0.25), Color(0.3, 0.32, 0.38)]
const HAIR := [Color(0.1, 0.07, 0.05), Color(0.35, 0.22, 0.1), Color(0.75, 0.6, 0.35), Color(0.5, 0.5, 0.5)]

var car_batches: Array[MultiMesh] = []
var players: Dictionary = {}
var legs: MultiMesh
var arms: MultiMesh
var torsos: MultiMesh
var heads: MultiMesh
var rings: MultiMesh
var umbrellas: MultiMesh
var platforms  # optionale Warteschlangen, auch für Testfahrten ohne Stadt nutzbar


func _batch(mesh: Mesh, count: int, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not custom
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.layers = 16
	add_child(node)
	return mm


func _capsule(radius: float, h: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = h
	mesh.radial_segments = 8
	mesh.rings = 2
	mesh.material = _tinted(0.8)
	return mesh


func setup(capacity: int) -> void:
	for kind in range(4):
		car_batches.append(_batch(car_mesh(kind), capacity))
	capacity += 24 + 12   # Wartende und Mitspieler zu Fuß
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/streets.gdshader")
	umbrellas = _batch(preload("res://street_models.gd").new().build(6,fabric),capacity,true)
	legs = _batch(_capsule(0.075, 0.85), 2 * capacity)
	arms = _batch(_capsule(0.055, 0.68), 2 * capacity)
	torsos = _batch(_capsule(0.19, 0.72), capacity)
	var head := SphereMesh.new()
	head.radius = 0.11
	head.height = 0.24
	head.radial_segments = 8
	head.rings = 5
	head.material = _tinted(0.75)
	heads = _batch(head, 2 * capacity)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.12
	ring.outer_radius = 1.20
	ring.rings = 40
	ring.ring_segments = 6
	var red := _std(Color(1.0, 0.09, 0.04), 1.0)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material = red
	rings = _batch(ring, capacity)


static func outfit(rng: RandomNumberGenerator) -> Array:
	return [SKINS[rng.randi() % SKINS.size()], TOPS[rng.randi() % TOPS.size()],
			PANTS[rng.randi() % PANTS.size()], HAIR[rng.randi() % HAIR.size()]]


func draw_traffic(cars: Array, peds: Array, center: Vector3) -> void:
	var counts := [0, 0, 0, 0]
	for c in cars:
		var xf: Transform3D = c["xf"]
		if xf.origin.distance_squared_to(center) > CAR_RANGE * CAR_RANGE:
			continue
		var kind: int = c["kind"]
		var batch := car_batches[kind]
		batch.set_instance_transform(counts[kind], xf)
		batch.set_instance_color(counts[kind], c["color"])
		counts[kind] += 1
	for k in range(car_batches.size()):
		car_batches[k].visible_instance_count = counts[k]
	var n := 0
	var marked := 0
	var open := 0
	for player in players.values():
		if not player.has("foot_pos"):
			continue
		var root := Transform3D(Basis(Vector3.UP, player["heading"]), player["foot_pos"])
		_draw_ped(n, root, sin(player["step"]) * 0.48, [SKINS[0], Color("12b4af"), PANTS[0], HAIR[1]])
		n += 1
	for pd in peds:
		var pos: Vector3 = pd["pos"]
		if pos.distance_squared_to(center) > PED_RANGE * PED_RANGE:
			continue
		var base := Transform3D(Basis(Vector3.UP, pd["yaw"]), pos)
		var swing: float = sin(float(pd["ph"])) * 0.45
		if pd["fall"] >= 0.0:
			# Um die Füße kippen, der Kreis bleibt parallel zur Fahrbahn.
			var f: float = pd["fall"]
			base.basis = pd["ground"]
			rings.set_instance_transform(marked, base.translated_local(Vector3(0, 0.06, -0.91 * pd["size"])))
			marked += 1
			base = base.translated_local(Vector3.UP * 0.14 * f).rotated_local(Vector3.RIGHT, -PI * 0.5 * f)
			swing *= 1.0 - f
		var xf := base.scaled_local(Vector3.ONE * pd["size"])
		_draw_ped(n, xf, swing, pd["colors"])
		if platforms and platforms.rain and pd["fall"] < 0.0:
			draw_umbrella(open, xf, pd["colors"][1])
			open += 1
		n += 1
	if platforms:
		var total: Vector2i = platforms.draw(self, n, open)
		n = total.x
		open = total.y
	umbrellas.visible_instance_count = open
	legs.visible_instance_count = 2 * n
	arms.visible_instance_count = 2 * n
	torsos.visible_instance_count = n
	heads.visible_instance_count = 2 * n
	rings.visible_instance_count = marked


func draw_umbrella(index: int, xf: Transform3D, tint: Color) -> void:
	umbrellas.set_instance_transform(index, xf)
	umbrellas.set_instance_custom_data(index, tint.srgb_to_linear())


func draw_seated(i: int, root: Transform3D, colors: Array) -> void:
	_draw_ped(i,root,0.0,colors,true)


func _draw_ped(i: int, root: Transform3D, swing: float, colors: Array, sitting := false) -> void:
	torsos.set_instance_transform(i, root.translated_local(Vector3(0, 1.25, 0)).scaled_local(Vector3(1, 1, 0.7)))
	torsos.set_instance_color(i, colors[1])
	heads.set_instance_transform(2 * i, root.translated_local(Vector3(0, 1.73, 0)))
	heads.set_instance_color(2 * i, colors[0])
	heads.set_instance_transform(2 * i + 1, root.translated_local(Vector3(0, 1.77, 0.02)).scaled_local(Vector3(1.05, 0.75, 1.05)))
	heads.set_instance_color(2 * i + 1, colors[3])
	for k in range(2):
		var side := -1.0 if k == 0 else 1.0
		var hip := root.translated_local(Vector3(side * 0.1, 0.9, 0))
		var shoulder := root.translated_local(Vector3(side * 0.24, 1.5, 0))
		var leg_angle := 0.79 if sitting else -side * swing
		var arm_angle := 0.98 if sitting else side * swing * 0.8
		var leg := hip.rotated_local(Vector3.RIGHT,leg_angle)
		if sitting:
			leg = leg.scaled_local(Vector3(1,0.82,1))
		legs.set_instance_transform(2*i+k,leg.translated_local(Vector3.DOWN*0.43))
		arms.set_instance_transform(2*i+k,shoulder.rotated_local(Vector3.RIGHT,arm_angle).translated_local(Vector3.DOWN*0.32))
		legs.set_instance_color(2 * i + k, colors[2])
		arms.set_instance_color(2 * i + k, colors[1])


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
