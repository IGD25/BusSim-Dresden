extends RefCounted
## Baut das Auto-Modell (Limousine, 4,8 m, ohne Marke oder Logo) aus Code.
## Liefert dieselben Schlüssel wie BusModel.make(), damit bus.gd, net.gd und die Garage beide Modelle gleich behandeln.
## Fahrwerte (Lenkung, Beschleunigung) hängen NICHT am Modell, sie stehen in bus.gd und sind für Bus und Auto gleich.

const BusModel = preload("res://bus_model.gd")

const ZF := -2.4
const ZR := 2.4
const AXLE_F := -1.5
const AXLE_R := 1.45
const WR := 0.34          # Radradius
const Y0 := 0.22          # Unterkante Karosserie
# Muster im Lack-Shader sind auf den Bus (12 m) geeicht: Modell-Koordinaten werden dafür hochskaliert
const PAINT_SCALE := Vector3(1.34, 1.45, 2.45)
# Dach-Kabine: unten vorn, oben vorn, oben hinten, unten hinten (z, y) und Halbbreite unten/oben
const CAB_BF := Vector2(-0.95, 0.84)
const CAB_TF := Vector2(-0.2, 1.36)
const CAB_TR := Vector2(1.0, 1.38)
const CAB_BR := Vector2(1.75, 0.9)
const CAB_WB := 0.86
const CAB_WT := 0.66

static var _cache: Dictionary = {}


## Dreieck mit Normale nach außen (Godot: Vorderseite = im Uhrzeigersinn)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ctr: Vector3) -> void:
	var n: Vector3 = (b - a).cross(c - a)
	if n.length() < 0.00001:
		return
	n = n.normalized()
	var cen: Vector3 = (a + b + c) / 3.0
	var out: Vector3 = n
	if n.dot(cen - ctr) < 0.0:
		out = -n
	# Vorderseite zeigt nach außen, wenn (b-a)x(c-a) nach innen zeigt
	if n.dot(out) > 0.0:
		for v in [a, c, b]:
			st.set_normal(out)
			st.add_vertex(v)
	else:
		for v in [a, b, c]:
			st.set_normal(out)
			st.add_vertex(v)


static func _quad4(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ctr: Vector3) -> void:
	_tri(st, a, b, c, ctr)
	_tri(st, a, c, d, ctr)


## Unterbau: Querschnitt entlang der Länge gezogen (Stationen: z, Oberkante, Halbbreite)
static func _body_mesh(open_cabin := false) -> ArrayMesh:
	var key := "open" if open_cabin else "body"
	if _cache.has(key):
		return _cache[key]
	var stations := [
		[-2.4, 0.706, 0.82], [-2.27, 0.728, 0.88], [-1.9, 0.76, 0.93], [-1.0, 0.84, 0.95],
		[1.3, 0.86, 0.95], [2.15, 0.92, 0.93], [2.4, 0.84, 0.86],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ctr := Vector3(0.0, 0.5, 0.0)
	var rings: Array = []
	for s in stations:
		var z: float = s[0]
		var yt: float = s[1]
		var hw: float = s[2]
		rings.append([
			Vector3(hw - 0.12, Y0, z), Vector3(hw, Y0 + 0.14, z), Vector3(hw, yt - 0.14, z), Vector3(hw - 0.16, yt, z),
			Vector3(-(hw - 0.16), yt, z), Vector3(-hw, yt - 0.14, z), Vector3(-hw, Y0 + 0.14, z), Vector3(-(hw - 0.12), Y0, z),
		])
	var n: int = 8
	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for k in range(n):
			if open_cabin and i == 3 and k == 3:
				continue # Durchgehendes Blech im Fahrgastraum auslassen, Motorhaube behalten.
			var k2: int = (k + 1) % n
			_quad4(st, r0[k], r1[k], r1[k2], r0[k2], ctr)
	for ring in [rings[0], rings[rings.size() - 1]]:
		var rc := Vector3(0.0, 0.5 * (Y0 + float((ring as Array)[2].y)), (ring as Array)[0].z)
		for k in range(n):
			_tri(st, rc, ring[k], ring[(k + 1) % n], ctr)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


## Glaskabine: Windschutzscheibe, Seiten, Heckscheibe (das Dach selbst ist Lack)
static func _cabin_mesh(compact: bool) -> ArrayMesh:
	var key := "compact" if compact else "cabin"
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ctr := Vector3(0.0, 1.0, 0.4)
	var bf := CAB_BF
	var tf := CAB_TF
	var tr := Vector2(1.41,1.38) if compact else CAB_TR
	var br := CAB_BR
	var wb := CAB_WB
	var wt := CAB_WT
	# Windschutzscheibe
	_quad4(st, Vector3(-wb, bf.y, bf.x), Vector3(wb, bf.y, bf.x), Vector3(wt, tf.y, tf.x), Vector3(-wt, tf.y, tf.x), ctr)
	# Heckscheibe
	_quad4(st, Vector3(-wt, tr.y, tr.x), Vector3(wt, tr.y, tr.x), Vector3(wb, br.y, br.x), Vector3(-wb, br.y, br.x), ctr)
	# Seiten
	for sg in [1.0, -1.0]:
		_quad4(st, Vector3(sg * wb, bf.y, bf.x), Vector3(sg * wt, tf.y, tf.x), Vector3(sg * wt, tr.y, tr.x), Vector3(sg * wb, br.y, br.x), ctr)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


static func _beam(parent: Node3D, a: Vector3, b: Vector3, t: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(t, t, a.distance_to(b))
	mi.mesh = bm
	mi.material_override = mat
	mi.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


static func make(skin = null, compact := false) -> Dictionary:
	var root := Node3D.new()
	var paint: ShaderMaterial = BusModel.paint_material(skin)
	paint.set_shader_parameter("lp_scale", PAINT_SCALE)
	var body := MeshInstance3D.new()
	body.mesh = _body_mesh()
	body.material_override = paint
	root.add_child(body)
	var glass: Material = BusModel._shared_mat("glass")
	var black: Material = BusModel._shared_mat("black")
	var cab := MeshInstance3D.new()
	cab.mesh = _cabin_mesh(compact)
	cab.material_override = glass
	cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cab)
	# Dach und Säulen in Lack
	var wt: float = CAB_WT
	var wb: float = CAB_WB
	var rear_top := 1.41 if compact else CAB_TR.x
	var roof := BusModel._box(root, Vector3(wt * 2.0, 0.05, rear_top - CAB_TF.x + 0.08), Vector3(0.0, CAB_TF.y + 0.005, (CAB_TF.x + rear_top) * 0.5), paint)
	roof.name = "Dach"
	for sg in [1.0, -1.0]:
		_beam(root, Vector3(sg * wb, CAB_BF.y, CAB_BF.x), Vector3(sg * wt, CAB_TF.y, CAB_TF.x), 0.07, paint)
		_beam(root, Vector3(sg * wt, CAB_TR.y, rear_top), Vector3(sg * wb, CAB_BR.y, CAB_BR.x), 0.12, paint)
		BusModel._box(root, Vector3(0.03, 0.5, 0.08), Vector3(sg * 0.77, 1.1, 0.5), black)
	# Frontscheibe mit eigener Farbe (bei Schaden Riss), leicht vor der Glaskabine
	var gfm := BusModel._std(Color(0.06, 0.08, 0.1), 0.04, 0.1)
	gfm.metallic_specular = 0.9
	var glass_front := MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(1.36, 0.86)
	glass_front.mesh = gq
	glass_front.material_override = gfm
	glass_front.position = Vector3(0.0, 1.10, -0.575) + Vector3(0.0, 0.82, -0.57) * 0.012
	glass_front.rotation = Vector3(-0.96, PI, 0.0)
	root.add_child(glass_front)
	preload("res://vehicle_trim.gd").add(root,2 if compact else 1)
	# Bleche und Anbauteile
	var head_mat := BusModel._std(Color(1.0, 1.0, 0.95), 0.1)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.97, 0.88)
	head_mat.emission_energy_multiplier = 0.6
	var tail_mat := BusModel._std(Color(0.6, 0.02, 0.02), 0.2)
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(1.0, 0.05, 0.02)
	tail_mat.emission_energy_multiplier = 0.5
	var ind_mat := BusModel._std(Color(1.0, 0.55, 0.05), 0.2)
	for sx in [-1.0, 1.0]:
		BusModel._box(root, Vector3(0.355, 0.059, 0.045), Vector3(sx * 0.62, 0.65, ZF - 0.02), head_mat, Vector3(0.0, 0.0, sx * 0.1))
		BusModel._box(root, Vector3(0.12, 0.07, 0.05), Vector3(sx * 0.8, 0.5, ZF + 0.05), ind_mat)
		BusModel._box(root, Vector3(0.339, 0.076, 0.035), Vector3(sx * 0.65, 0.715, ZR + 0.019), tail_mat)
	BusModel._box(root, Vector3(0.9, 0.13, 0.05), Vector3(0.0, 0.52, ZF + 0.03), black)          # Kühlergrill (ohne Zeichen)
	BusModel._box(root, Vector3(0.9, 0.025, 0.055), Vector3(0.0, 0.6, ZF + 0.03), BusModel._shared_mat("chrome"))
	BusModel._box(root, Vector3(1.72, 0.12, 0.12), Vector3(0.0, 0.3, ZF + 0.04), black)          # Stoßfänger
	BusModel._box(root, Vector3(1.72, 0.12, 0.12), Vector3(0.0, 0.32, ZR - 0.04), black)
	for zz in [ZF - 0.035, ZR + 0.044]:
		BusModel._box(root, Vector3(0.36, 0.08, 0.02), Vector3(0.0, 0.474, zz), BusModel._shared_mat("plate"))
		var pl := Label3D.new()
		pl.text = "DD-BS 2026"
		pl.font_size = 24
		pl.pixel_size = 0.0022
		pl.modulate = Color(0.05, 0.05, 0.05)
		pl.outline_size = 0
		pl.position = Vector3(0.0, 0.474, zz - 0.012 if zz < 0.0 else zz + 0.012)
		pl.rotation.y = PI if zz < 0.0 else 0.0
		pl.visibility_range_end = 25.0
		root.add_child(pl)
	# Radkästen und Räder
	for wz in [AXLE_F, AXLE_R]:
		for sx in [-1.0, 1.0]:
			BusModel._box(root, Vector3(0.03, 0.4, 0.78), Vector3(sx * 0.955, 0.5, wz), black)
	var pivots: Array = []
	var wheels: Array = []
	for wz in [AXLE_F, AXLE_R]:
		for wx in [-1.0, 1.0]:
			var piv := Node3D.new()
			piv.position = Vector3(wx * 0.88, WR, wz)
			root.add_child(piv)
			var spin := Node3D.new()
			spin.scale = Vector3.ONE * (WR / 0.5)
			piv.add_child(spin)
			BusModel._wheel(spin, wx)
			wheels.append(spin)
			if wz < 0.0:
				pivots.append(piv)
	# Schaden
	var dent_front := BusModel._dent(root, Vector3(1.5, 0.36, 0.05), Vector3(0.0, 0.52, ZF - 0.03))
	var dent_rear := BusModel._dent(root, Vector3(1.5, 0.36, 0.05), Vector3(0.0, 0.58, ZR + 0.03))
	var dent_l := BusModel._dent(root, Vector3(0.05, 0.4, 1.3), Vector3(-0.97, 0.56, -0.5))
	var dent_r := BusModel._dent(root, Vector3(0.05, 0.4, 1.3), Vector3(0.97, 0.56, -0.5))
	var smoke := BusModel._box(root, Vector3(0.8, 0.5, 0.7), Vector3(0.0, 1.05, -1.9), BusModel._std(Color(0.3, 0.3, 0.32, 0.35), 1.0))
	var smoke_mat := smoke.material_override as StandardMaterial3D
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visible = false
	# Zielanzeige gibt es beim Auto nicht: unsichtbares Label (damit Aufrufe von set_destination ins Leere laufen)
	var label := Label3D.new()
	label.text = ""
	label.visible = false
	root.add_child(label)
	var disp := MeshInstance3D.new()
	disp.visible = false
	root.add_child(disp)
	var visuals := {
		"body": body, "paint": paint, "glass_front": glass_front, "dent_front": dent_front,
		"dent_rear": dent_rear, "dent_side_l": dent_l, "dent_side_r": dent_r, "smoke": smoke,
	}
	var lights := {"head": head_mat, "tail": tail_mat, "display": disp}
	var fl: Dictionary = BusModel._flames(root, ZR, 0.5, 0.3, 0.55)
	return {"root": root, "pivots": pivots, "wheels": wheels, "visuals": visuals, "lights": lights, "display": label,
		"flames": fl["node"], "flame_groups": fl["groups"],
		"flame_light": fl["light"],
		# Kamera und Maße für dieses Fahrzeug
		"kind": 1, "cam_eye": Vector3(-0.38, 1.196, 0.245), "cam_pitch": 8.5, "chase": 0.55,
		"box": Vector3(1.95, 1.45, 4.9), "box_y": 0.73, "spot": Vector3(0.62, 0.62, -2.42),
		"hit": Vector4(1.6, 3.2, 1.5, 3.0), "half": Vector2(1.0, 2.5), "hit_zone": 1.2}
