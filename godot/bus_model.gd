extends RefCounted
## Baut das Bus-Modell (12-m-Stadtbus) aus Code. Wird für den eigenen Bus, für Mitspieler,
## für die Skin-Vorschau und für KI-Gegner genutzt.
## make(skin) liefert: root, pivots (vordere Lenkachsen), wheels (alle Räder zum Drehen),
## visuals (Teile, die bei Schaden sichtbar werden), lights (Scheinwerfer, Bremslichter), display (Zielanzeige).

const L := 12.0          # Länge
const W := 2.55          # Breite
const H := 3.05          # Höhe
const Y0 := 0.32         # Unterkante Karosserie
const ZF := -6.0         # Front
const ZR := 6.0          # Heck
const AXLE_F := -3.3
const AXLE_R := 2.6
const WIN_Y0 := 1.18
const WIN_Y1 := 2.62
const DENT_COL := Color(0.18, 0.17, 0.16)

const DEFAULT_SKIN := {"a": Color(0.98, 0.78, 0.1), "b": Color(0.32, 0.33, 0.35), "c": Color(0.92, 0.92, 0.9), "pattern": 1, "metal": 0.15, "rough": 0.32}

static var _shared: Dictionary = {}


static func _std(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _shared_mat(key: String) -> Material:
	if _shared.has(key):
		return _shared[key]
	var m: StandardMaterial3D
	match key:
		"glass":
			m = _std(Color(0.06, 0.08, 0.1), 0.04, 0.1)
			m.metallic_specular = 0.9
		"black":
			m = _std(Color(0.035, 0.035, 0.04), 0.6)
		"rubber":
			m = _std(Color(0.05, 0.05, 0.05), 0.9)
		"rim":
			m = _std(Color(0.72, 0.73, 0.75), 0.25, 0.9)
		"chrome":
			m = _std(Color(0.8, 0.8, 0.82), 0.15, 1.0)
		"roofunit":
			m = _std(Color(0.82, 0.83, 0.84), 0.5, 0.1)
		"plate":
			m = _std(Color(0.95, 0.95, 0.92), 0.5)
		"dent":
			m = _std(DENT_COL, 0.85, 0.2)
		"display":
			m = _std(Color(0.02, 0.02, 0.02), 0.3)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.55, 0.05)
			m.emission_energy_multiplier = 0.15
	_shared[key] = m
	return m


static func paint_material(skin) -> ShaderMaterial:
	var s: Dictionary = DEFAULT_SKIN
	if skin is Dictionary:
		s = skin
	elif skin is Color:
		s = DEFAULT_SKIN.duplicate()
		s["a"] = skin
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bus_paint.gdshader")
	apply_skin(m, s)
	return m


static func apply_skin(m: ShaderMaterial, s: Dictionary) -> void:
	m.set_shader_parameter("col_a", s.get("a", DEFAULT_SKIN["a"]))
	m.set_shader_parameter("col_b", s.get("b", DEFAULT_SKIN["b"]))
	m.set_shader_parameter("col_c", s.get("c", DEFAULT_SKIN["c"]))
	m.set_shader_parameter("pattern", int(s.get("pattern", 1)))
	m.set_shader_parameter("metal", float(s.get("metal", 0.15)))
	m.set_shader_parameter("rough", float(s.get("rough", 0.32)))


## Karosserie: Querschnitt mit runden Dachkanten, entlang der Länge gezogen; dazu Front- und Heckdeckel.
static func _body_mesh() -> ArrayMesh:
	if _shared.has("body_mesh"):
		return _shared["body_mesh"]
	var prof: Array = []   # Punkte (x, y) gegen den Uhrzeigersinn von unten rechts
	var hw := W * 0.5
	var r := 0.22
	prof.append(Vector2(hw - 0.04, Y0))
	prof.append(Vector2(hw, Y0 + 0.06))
	for i in range(0, 7):
		var a: float = float(i) / 6.0 * PI * 0.5
		prof.append(Vector2(hw - r + cos(a) * r, H - r + sin(a) * r))
	for i in range(0, 7):
		var a2: float = PI * 0.5 + float(i) / 6.0 * PI * 0.5
		prof.append(Vector2(-hw + r + cos(a2) * r, H - r + sin(a2) * r))
	prof.append(Vector2(-hw, Y0 + 0.06))
	prof.append(Vector2(-hw + 0.04, Y0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zf := ZF + 0.12
	var zr := ZR - 0.1
	var n := prof.size()
	for i in range(n):
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[(i + 1) % n]
		var e: Vector2 = p1 - p0
		var nrm := Vector3(e.y, -e.x, 0.0).normalized()
		var a := Vector3(p0.x, p0.y, zf)
		var b := Vector3(p1.x, p1.y, zf)
		var c := Vector3(p1.x, p1.y, zr)
		var d := Vector3(p0.x, p0.y, zr)
		for v in [a, c, b, a, d, c]:
			st.set_normal(nrm)
			st.add_vertex(v)
	# Front- und Heckdeckel (leicht gewölbt: Mittelpunkt etwas weiter außen)
	for end in [[zf, -1.0, ZF], [zr, 1.0, ZR]]:
		var z0: float = end[0]
		var sg: float = end[1]
		var ctr := Vector3(0.0, (Y0 + H) * 0.5, z0)
		for i in range(n):
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[(i + 1) % n]
			var a := Vector3(p0.x, p0.y, z0)
			var b := Vector3(p1.x, p1.y, z0)
			var nab: Vector3 = (b - a).cross(ctr - a).normalized()
			if nab.z * sg > 0.0:
				for v in [a, ctr, b]:
					st.set_normal(nab)
					st.add_vertex(v)
			else:
				for v in [a, b, ctr]:
					st.set_normal(-nab)
					st.add_vertex(v)
		# Unterseite
	var mesh := st.commit()
	_shared["body_mesh"] = mesh
	return mesh


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _quad(parent: Node3D, size: Vector2, pos: Vector3, rot_y: float, mat: Material, tilt := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = pos
	mi.rotation = Vector3(tilt, rot_y, 0.0)
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## kind 0 = Stadtbus, 1 = Auto (Limousine, siehe car_model.gd)
## Fahrzeugarten (Etappe 24 und 31): 0 Stadtbus, 1 Auto (Limousine), 2 Kleinwagen, 3 Gelenkbus
const KIND_NAMES := ["Stadtbus", "Auto (Limousine)", "Kleinwagen", "Gelenkbus"]


static func make(skin = null, kind: int = 0) -> Dictionary:
	if kind == 1:
		return load("res://car_model.gd").make(skin)
	if kind == 2:
		return _make_small(skin)
	if kind == 3:
		return _make_articulated(skin)
	var root := Node3D.new()
	var paint := paint_material(skin)
	var body := MeshInstance3D.new()
	body.mesh = _body_mesh()
	body.material_override = paint
	root.add_child(body)
	var glass: Material = _shared_mat("glass")
	var black: Material = _shared_mat("black")
	var hw := W * 0.5 + 0.006
	# Fensterband an beiden Seiten: Glasflächen mit schmalen Holmen
	var seg_r := [[-5.85, -4.05, true], [-4.0, -2.2, false], [-2.15, -0.65, false], [-0.62, 0.78, true], [0.82, 2.4, false], [2.45, 4.0, false], [4.05, 5.6, false]]
	var seg_l := [[-5.6, -4.0, false], [-3.95, -2.2, false], [-2.15, -0.4, false], [-0.35, 1.4, false], [1.45, 3.2, false], [3.25, 5.6, false]]
	for side in [1.0, -1.0]:
		var segs: Array = seg_r if side > 0.0 else seg_l
		for s in segs:
			var z0: float = s[0]
			var z1: float = s[1]
			var door: bool = s[2]
			var y0: float = 0.42 if door else WIN_Y0
			var zc: float = (z0 + z1) * 0.5
			var g := _quad(root, Vector2(z1 - z0, WIN_Y1 - y0), Vector3(side * hw, (WIN_Y1 + y0) * 0.5, zc),
					PI * 0.5 * side, glass)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if door:
				# Türrahmen und Mittelfuge
				_box(root, Vector3(0.02, WIN_Y1 - y0 + 0.08, 0.05), Vector3(side * (hw + 0.004), (WIN_Y1 + y0) * 0.5, zc), black)
				_box(root, Vector3(0.02, 0.06, z1 - z0), Vector3(side * (hw + 0.004), 1.4, zc), black)
		# schwarzer Rahmen unter und über dem Fensterband
		_box(root, Vector3(0.02, 0.05, 11.4), Vector3(side * (hw + 0.002), WIN_Y1 + 0.03, -0.1), black)
	# Frontscheibe (bei Schaden mit Riss) und Zielanzeige
	var glass_front_mat := _std(Color(0.06, 0.08, 0.1), 0.04, 0.1)
	glass_front_mat.metallic_specular = 0.9
	var glass_front := _quad(root, Vector2(2.32, 1.78), Vector3(0.0, 1.88, ZF - 0.005), PI, glass_front_mat, 0.08)
	var disp := _box(root, Vector3(2.0, 0.24, 0.03), Vector3(0.0, 2.88, ZF - 0.0), _shared_mat("display"))
	_box(root, Vector3(2.04, 0.28, 0.02), Vector3(0.0, 2.88, ZF + 0.03), black)   # Gehäuse innen, damit es vom Fahrerplatz nicht orange leuchtet
	var label := Label3D.new()
	label.text = "62  Hauptbahnhof"
	label.font_size = 40
	label.pixel_size = 0.0045
	label.modulate = Color(1.0, 0.62, 0.1)
	label.outline_size = 0
	label.shaded = false
	label.position = Vector3(0.0, 2.88, ZF - 0.02)
	label.rotation.y = PI
	label.double_sided = false      # von innen (Fahrerplatz) keine Spiegelschrift
	label.visibility_range_end = 120.0
	root.add_child(label)
	# Heckscheibe
	_quad(root, Vector2(2.1, 0.95), Vector3(0.0, 2.1, ZR + 0.003), 0.0, glass)
	# Stoßfänger, Motorklappe, Lampen
	_box(root, Vector3(2.5, 0.32, 0.16), Vector3(0.0, 0.5, ZF + 0.02), black)
	_box(root, Vector3(2.5, 0.32, 0.14), Vector3(0.0, 0.5, ZR - 0.02), black)
	for i in range(5):
		_box(root, Vector3(1.6, 0.035, 0.02), Vector3(0.0, 0.85 + i * 0.12, ZR + 0.005), black)
	var head_mat := _std(Color(1.0, 1.0, 0.95), 0.1)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.97, 0.88)
	head_mat.emission_energy_multiplier = 0.6
	var tail_mat := _std(Color(0.6, 0.02, 0.02), 0.2)
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(1.0, 0.05, 0.02)
	tail_mat.emission_energy_multiplier = 0.5
	var ind_mat := _std(Color(1.0, 0.55, 0.05), 0.2)
	for sx in [-0.92, 0.92]:
		_box(root, Vector3(0.42, 0.16, 0.04), Vector3(sx, 0.82, ZF - 0.01), head_mat)
		_box(root, Vector3(0.16, 0.12, 0.04), Vector3(sx * 1.17, 0.82, ZF - 0.01), ind_mat)
		_box(root, Vector3(0.18, 0.5, 0.04), Vector3(sx * 1.2, 1.25, ZR + 0.01), tail_mat)
	# Kennzeichen (ausgedacht)
	_box(root, Vector3(0.52, 0.12, 0.02), Vector3(0.0, 0.5, ZF - 0.07), _shared_mat("plate"))
	_box(root, Vector3(0.52, 0.12, 0.02), Vector3(0.0, 0.5, ZR + 0.06), _shared_mat("plate"))
	for zz in [ZF - 0.085, ZR + 0.075]:
		var pl := Label3D.new()
		pl.text = "DD-BS 2026"
		pl.font_size = 24
		pl.pixel_size = 0.0035
		pl.modulate = Color(0.05, 0.05, 0.05)
		pl.outline_size = 0
		pl.position = Vector3(0.0, 0.5, zz)
		pl.rotation.y = PI if zz < 0.0 else 0.0
		pl.visibility_range_end = 30.0
		root.add_child(pl)
	# Spiegel
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(0.45, 0.04, 0.04), Vector3(sx * 1.45, 2.3, ZF + 0.15), black)
		_box(root, Vector3(0.06, 0.42, 0.24), Vector3(sx * 1.66, 2.1, ZF + 0.18), black)
	# Dach: Klimaanlage, Lüfter
	var ac := _box(root, Vector3(1.7, 0.28, 2.8), Vector3(0.0, H + 0.12, 0.6), _shared_mat("roofunit"))
	ac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_box(root, Vector3(1.2, 0.12, 1.0), Vector3(0.0, H + 0.04, -3.4), _shared_mat("roofunit"))
	_box(root, Vector3(1.9, 0.22, 1.3), Vector3(0.0, H + 0.08, 4.6), _shared_mat("roofunit"))
	# Radkästen
	for wz in [AXLE_F, AXLE_R]:
		for sx in [-1.0, 1.0]:
			_box(root, Vector3(0.03, 0.55, 1.25), Vector3(sx * (hw + 0.004), 0.62, wz), black)
	# Räder: Pivot (Lenkung) -> Rad (Drehung)
	var pivots: Array = []
	var wheels: Array = []
	for wz in [AXLE_F, AXLE_R]:
		for wx in [-1.0, 1.0]:
			var piv := Node3D.new()
			piv.position = Vector3(wx * 1.0, 0.5, wz)
			root.add_child(piv)
			var spin := Node3D.new()
			piv.add_child(spin)
			_wheel(spin, wx)
			wheels.append(spin)
			if wz < 0.0:
				pivots.append(piv)
	# Schaden: Dellen (dunkle, zerknitterte Flächen), Rauch
	var dent_front := _dent(root, Vector3(1.7, 0.7, 0.05), Vector3(0, 0.95, ZF - 0.03))
	var dent_rear := _dent(root, Vector3(1.7, 0.7, 0.05), Vector3(0, 1.1, ZR + 0.03))
	var dent_l := _dent(root, Vector3(0.05, 0.6, 2.4), Vector3(-(hw + 0.01), 0.85, -1.4))
	var dent_r := _dent(root, Vector3(0.05, 0.6, 2.4), Vector3(hw + 0.01, 0.85, -1.4))
	var smoke := _box(root, Vector3(1.3, 0.9, 1.0), Vector3(0, 2.6, 7.3), _std(Color(0.3, 0.3, 0.32, 0.35), 1.0))
	var smoke_mat := smoke.material_override as StandardMaterial3D
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visible = false
	# Fahrerplatz (nur in der Fahrerkamera sichtbar): Armaturenbrett, Lenkrad, Säulen, Rahmen
	var cockpit := Node3D.new()
	cockpit.visible = false
	root.add_child(cockpit)
	var dash_mat := _std(Color(0.09, 0.09, 0.1), 0.7)
	var trim_mat := _std(Color(0.22, 0.23, 0.25), 0.6)
	_box(cockpit, Vector3(2.36, 0.4, 0.7), Vector3(0.0, 1.12, -5.55), dash_mat)
	_box(cockpit, Vector3(0.85, 0.2, 0.4), Vector3(-0.72, 1.36, -5.45), dash_mat, Vector3(-0.5, 0.0, 0.0))
	var instr := _std(Color(0.02, 0.02, 0.03), 0.3)
	instr.emission_enabled = true
	instr.emission = Color(0.25, 0.55, 1.0)
	instr.emission_energy_multiplier = 0.8
	_box(cockpit, Vector3(0.7, 0.16, 0.02), Vector3(-0.72, 1.44, -5.3), instr, Vector3(-0.9, 0.0, 0.0))
	for sx in [-1.24, 1.24]:
		_box(cockpit, Vector3(0.08, 1.7, 0.1), Vector3(sx, 1.98, -5.9), trim_mat, Vector3(0.08, 0.0, 0.0))
	_box(cockpit, Vector3(2.4, 0.22, 0.2), Vector3(0.0, 2.9, -5.82), trim_mat)
	_box(cockpit, Vector3(0.05, 0.6, 2.0), Vector3(-1.24, 0.75, -4.8), trim_mat)
	_box(cockpit, Vector3(2.3, 0.05, 1.2), Vector3(0.0, 3.0, -5.2), trim_mat)
	var wheel_root := Node3D.new()
	wheel_root.position = Vector3(-0.72, 1.5, -5.02)
	wheel_root.rotation = Vector3(deg_to_rad(-62.0), 0.0, 0.0)
	cockpit.add_child(wheel_root)
	var steer_wheel := Node3D.new()
	wheel_root.add_child(steer_wheel)
	var tor := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.245
	tm.rings = 24
	tm.ring_segments = 8
	tor.mesh = tm
	tor.material_override = dash_mat
	steer_wheel.add_child(tor)
	for k in range(3):
		var sp := _box(steer_wheel, Vector3(0.2, 0.025, 0.04), Vector3.ZERO, dash_mat, Vector3(0.0, float(k) * TAU / 3.0, 0.0))
		sp.position = Vector3(cos(float(k) * TAU / 3.0) * 0.1, 0.0, -sin(float(k) * TAU / 3.0) * 0.1)
	_box(cockpit, Vector3(0.07, 0.45, 0.07), Vector3(-0.72, 1.3, -5.2), dash_mat, Vector3(-0.5, 0.0, 0.0))
	var visuals := {
		"body": body, "paint": paint, "glass_front": glass_front, "dent_front": dent_front,
		"dent_rear": dent_rear, "dent_side_l": dent_l, "dent_side_r": dent_r, "smoke": smoke,
	}
	var lights := {"head": head_mat, "tail": tail_mat, "display": disp}
	var fl: Dictionary = _flames(root)
	return {"root": root, "pivots": pivots, "wheels": wheels, "visuals": visuals, "lights": lights, "display": label,
		"cockpit": cockpit, "steer_wheel": steer_wheel, "flames": fl["node"], "flame_groups": fl["groups"],
		"flame_light": fl["light"],
		"kind": 0, "cam_eye": Vector3(-0.72, 2.08, -4.55), "cam_look_y": 1.45, "chase": 1.0,
		"box": Vector3(2.5, 3.0, 11.0), "box_y": 1.5, "spot": Vector3(0.9, 0.85, -6.1),
		"hit": Vector4(2.4, 6.0, 2.2, 5.5), "half": Vector2(1.3, 5.9), "hit_zone": 3.0}


## Zwei Auspuffrohre unter dem Heck und die Nitro-Flammen dazu (anfangs unsichtbar)
static func _flames(root: Node3D, zr: float = ZR, xo: float = 0.7, yo: float = 0.3, fs: float = 1.0) -> Dictionary:
	var node := Node3D.new()
	node.name = "Flammen"
	node.visible = false
	root.add_child(node)
	var groups: Array = []
	for sx in [-xo, xo]:
		var pipe := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.075
		cm.bottom_radius = 0.075
		cm.height = 0.34
		cm.radial_segments = 10
		cm.rings = 1
		pipe.mesh = cm
		pipe.material_override = _shared_mat("chrome")
		pipe.position = Vector3(sx, yo, zr + 0.0)
		pipe.rotation.x = PI * 0.5
		root.add_child(pipe)
		var g := Node3D.new()
		g.position = Vector3(sx, yo, zr + 0.17)
		node.add_child(g)
		for spec in [[2.4, 0.2, "flame_outer"], [1.0, 0.1, "flame_core"]]:
			var mi := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = spec[1]
			cone.height = spec[0]
			cone.radial_segments = 12
			cone.rings = 6
			mi.mesh = cone
			mi.material_override = _flame_mat(spec[2], spec[0])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.rotation.x = PI * 0.5            # Spitze nach hinten (+Z)
			mi.position = Vector3(0.0, 0.0, float(spec[0]) * 0.5 * fs)
			mi.scale = Vector3(fs, fs, fs)
			g.add_child(mi)
		groups.append(g)
	var light := OmniLight3D.new()
	light.light_color = Color(0.35, 0.55, 1.0)
	light.omni_range = 7.0
	light.light_energy = 0.0
	light.shadow_enabled = false
	light.position = Vector3(0.0, yo + 0.2, zr + 1.0 * fs)
	light.visible = false
	root.add_child(light)
	return {"node": node, "groups": groups, "light": light}


static func _flame_mat(key: String, height: float) -> ShaderMaterial:
	if _shared.has(key):
		return _shared[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flame.gdshader")
	m.set_shader_parameter("height", height)
	if key == "flame_core":
		m.set_shader_parameter("core_col", Color(1.0, 1.0, 1.0))
		m.set_shader_parameter("edge_col", Color(0.55, 0.75, 1.0))
		m.set_shader_parameter("energy", 4.0)
	_shared[key] = m
	return m


## Flammen-Stärke setzen: k = 0 aus, 1 voll (über 1 = Zündstoß, längere Flamme)
static func set_flames(m: Dictionary, k: float) -> void:
	if not m.has("flames"):
		return
	var on: bool = k > 0.02
	var node: Node3D = m["flames"]
	node.visible = on
	var light: OmniLight3D = m["flame_light"]
	light.visible = on
	if not on:
		return
	var w: float = 0.75 + 0.25 * minf(k, 1.3)
	for g in m["flame_groups"]:
		(g as Node3D).scale = Vector3(w, w, maxf(k, 0.05))
	light.light_energy = 2.2 * minf(k, 1.5)


static func _dent(parent: Node3D, size: Vector3, pos: Vector3) -> MeshInstance3D:
	var mi := _box(parent, size, pos, _shared_mat("dent"))
	mi.visible = false
	return mi


static func _wheel(parent: Node3D, side: float) -> void:
	if not _shared.has("tire"):
		var cy := CylinderMesh.new()
		cy.top_radius = 0.5
		cy.bottom_radius = 0.5
		cy.height = 0.32
		cy.radial_segments = 18
		cy.rings = 1
		_shared["tire"] = cy
		var rim := CylinderMesh.new()
		rim.top_radius = 0.3
		rim.bottom_radius = 0.3
		rim.height = 0.34
		rim.radial_segments = 14
		rim.rings = 1
		_shared["rimmesh"] = rim
		var hub := CylinderMesh.new()
		hub.top_radius = 0.1
		hub.bottom_radius = 0.12
		hub.height = 0.38
		hub.radial_segments = 8
		hub.rings = 1
		_shared["hub"] = hub
		var nut := BoxMesh.new()
		nut.size = Vector3(0.36, 0.05, 0.05)
		_shared["nut"] = nut
	var t := MeshInstance3D.new()
	t.mesh = _shared["tire"]
	t.rotation_degrees = Vector3(0, 0, 90)
	t.material_override = _shared_mat("rubber")
	parent.add_child(t)
	var r := MeshInstance3D.new()
	r.mesh = _shared["rimmesh"]
	r.rotation_degrees = Vector3(0, 0, 90)
	r.material_override = _shared_mat("rim")
	parent.add_child(r)
	var h := MeshInstance3D.new()
	h.mesh = _shared["hub"]
	h.rotation_degrees = Vector3(0, 0, 90)
	h.material_override = _shared_mat("chrome")
	parent.add_child(h)
	# Speichen-Andeutung, damit man das Drehen sieht
	for k in range(3):
		var s := MeshInstance3D.new()
		s.mesh = _shared["nut"]
		s.position = Vector3(side * 0.175, 0.0, 0.0)
		s.rotation = Vector3(float(k) * PI / 3.0, 0.0, PI * 0.5)
		s.material_override = _shared_mat("black")
		parent.add_child(s)


## Kleinwagen (Etappe 31): die Limousine kürzer und etwas schmaler (3,7 m statt 4,8 m)
static func _make_small(skin) -> Dictionary:
	var m: Dictionary = load("res://car_model.gd").make(skin)
	var root: Node3D = m["root"]
	var inner := Node3D.new()
	for c in root.get_children():
		root.remove_child(c)
		inner.add_child(c)
	inner.scale = Vector3(0.92, 0.97, 0.77)
	root.add_child(inner)
	m["kind"] = 2
	m["box"] = Vector3(1.8, 1.4, 3.8)
	m["hit"] = Vector4(1.5, 2.6, 1.4, 2.4)
	m["half"] = Vector2(0.92, 1.95)
	m["hit_zone"] = 0.9
	m["rear_z"] = 2.4 * 0.77
	m["wing_y"] = 0.92 * 0.97
	m["half_w"] = 0.9 * 0.92
	m["cam_eye"] = Vector3(-0.35, 1.17, 0.08)
	m["chase"] = 0.5
	return m


## Gelenkbus (Etappe 31): Vorderwagen wie der Stadtbus, Faltenbalg, Nachläufer am Gelenk.
## Der Nachläufer dreht sich um das Gelenk (bus.gd: articulate), die Kollision bleibt am Vorderwagen.
const JOINT_Z := 6.4
const REAR_LEN := 3.4         # halbe Länge des Nachläufers (gesamt etwa 19 m)
static func _make_articulated(skin) -> Dictionary:
	var m: Dictionary = make(skin, 0)
	var root: Node3D = m["root"]
	# Gelenk mit Faltenbalg
	var joint := Node3D.new()
	joint.name = "Gelenk"
	joint.position = Vector3(0.0, 0.0, JOINT_Z)
	root.add_child(joint)
	var bellow := _std(Color(0.08, 0.08, 0.09), 0.9)
	for i in range(5):
		_box(joint, Vector3(2.42, 2.7, 0.14), Vector3(0.0, 1.66, -0.32 + i * 0.16), bellow)
	# Nachläufer: zweiter Wagenkasten ohne Front (vorne liegt der Balg)
	var rear: Dictionary = make(skin, 0)
	var rr: Node3D = rear["root"]
	for c in rr.get_children():
		if c is Node3D and (c as Node3D).position.z < -5.0:
			c.queue_free()
	(rear["cockpit"] as Node3D).queue_free()
	(rear["display"] as Node3D).queue_free()
	var sz: float = (REAR_LEN * 2.0 - 0.4) / 12.0
	rr.position = Vector3(0.0, 0.0, REAR_LEN)
	rr.scale = Vector3(1.0, 1.0, sz)
	joint.add_child(rr)
	# Nachläufer hat nur die hintere Achse; die Räder bekommen ihre runde Form zurück
	for w in rear["wheels"]:
		var piv: Node3D = (w as Node3D).get_parent()
		if piv.position.z < 0.0:
			piv.queue_free()
			continue
		piv.scale = Vector3(1.0, 1.0, 1.0 / sz)
		(m["wheels"] as Array).append(w)
	(m["flames"] as Node3D).queue_free()
	m["flames"] = rear["flames"]
	m["flame_groups"] = rear["flame_groups"]
	m["flame_light"] = rear["flame_light"]
	m["rear_paint"] = rear["visuals"]["paint"]
	m["joint"] = joint
	m["kind"] = 3
	m["rear_z"] = JOINT_Z + REAR_LEN * 2.0
	m["chase"] = 1.25
	return m
