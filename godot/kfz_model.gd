extends RefCounted
## PKW, Kleinbusse und Sonderfahrzeuge aus Code (Etappen 24 und 42), ohne Marken und Logos.
## Eine Form ist eine Liste von Maßen (TYPEN). Karosserie-Teile aus der Werkstatt (Form, Front, Heck) ändern sie.
## Liefert dieselben Schlüssel wie BusModel.make(), damit bus.gd, net.gd und die Werkstatt alle Modelle gleich behandeln.
## Maße in m, vorn ist -Z. l Länge, w halbe Breite, y0 Bodenfreiheit, wr Radradius, af/ar Achsen,
## nase/haube/gurt/heck Höhen der Karosserie, bf tf tr br Kabine [z, y] (unten vorn, oben vorn, oben hinten, unten hinten),
## wb/wt halbe Kabinenbreite unten/oben.

const BusModel = preload("res://bus_model.gd")

const TYPEN := {
	"limousine": {"l": 4.8, "w": 0.95, "y0": 0.22, "wr": 0.34, "af": -1.5, "ar": 1.45, "nase": 0.76, "haube": 0.84, "gurt": 0.86, "heck": 0.92,
		"bf": [-0.95, 0.84], "tf": [-0.2, 1.36], "tr": [1.0, 1.38], "br": [1.75, 0.9], "wb": 0.86, "wt": 0.66},
	"oberklasse": {"l": 5.3, "w": 0.97, "y0": 0.22, "wr": 0.37, "af": -1.65, "ar": 1.65, "nase": 0.8, "haube": 0.9, "gurt": 0.92, "heck": 0.95,
		"bf": [-0.95, 0.9], "tf": [-0.15, 1.42], "tr": [1.25, 1.44], "br": [2.0, 0.95], "wb": 0.88, "wt": 0.68, "chrom": 1, "front": "breit"},
	"taxi": {"l": 4.8, "w": 0.95, "y0": 0.22, "wr": 0.34, "af": -1.5, "ar": 1.5, "nase": 0.76, "haube": 0.84, "gurt": 0.86, "heck": 0.92,
		"bf": [-0.95, 0.84], "tf": [-0.2, 1.38], "tr": [1.35, 1.4], "br": [2.15, 0.92], "wb": 0.86, "wt": 0.67, "taxi": 1},
	"kompakt": {"l": 4.2, "w": 0.92, "y0": 0.22, "wr": 0.33, "af": -1.35, "ar": 1.25, "nase": 0.76, "haube": 0.86, "gurt": 0.9, "heck": 0.96,
		"bf": [-0.95, 0.86], "tf": [-0.3, 1.42], "tr": [1.25, 1.4], "br": [1.98, 0.98], "wb": 0.85, "wt": 0.67},
	"kompaktsport": {"l": 4.25, "w": 0.95, "y0": 0.17, "wr": 0.35, "af": -1.35, "ar": 1.27, "nase": 0.72, "haube": 0.82, "gurt": 0.87, "heck": 0.94,
		"bf": [-0.95, 0.82], "tf": [-0.25, 1.36], "tr": [1.2, 1.33], "br": [2.0, 0.95], "wb": 0.86, "wt": 0.66, "front": "sport", "heckteil": "doppel"},
	"ekompakt": {"l": 4.15, "w": 0.92, "y0": 0.22, "wr": 0.35, "af": -1.4, "ar": 1.35, "nase": 0.82, "haube": 0.93, "gurt": 0.94, "heck": 1.0,
		"bf": [-1.15, 0.93], "tf": [-0.4, 1.5], "tr": [1.2, 1.48], "br": [1.95, 1.02], "wb": 0.86, "wt": 0.69, "front": "zu", "heckteil": "band"},
	"kleinwagen": {"l": 3.65, "w": 0.86, "y0": 0.21, "wr": 0.31, "af": -1.18, "ar": 1.12, "nase": 0.78, "haube": 0.9, "gurt": 0.92, "heck": 0.98,
		"bf": [-0.95, 0.9], "tf": [-0.35, 1.44], "tr": [1.05, 1.42], "br": [1.72, 1.0], "wb": 0.8, "wt": 0.64},
	"flitzer": {"l": 2.75, "w": 0.8, "y0": 0.2, "wr": 0.29, "af": -0.92, "ar": 0.92, "nase": 0.8, "haube": 0.92, "gurt": 0.94, "heck": 0.98,
		"bf": [-0.88, 0.92], "tf": [-0.38, 1.5], "tr": [0.65, 1.48], "br": [1.25, 1.0], "wb": 0.75, "wt": 0.62, "front": "rund"},
	"coupe": {"l": 4.5, "w": 0.98, "y0": 0.15, "wr": 0.35, "af": -1.35, "ar": 1.3, "nase": 0.62, "haube": 0.76, "gurt": 0.82, "heck": 0.88,
		"bf": [-1.05, 0.76], "tf": [-0.15, 1.18], "tr": [0.55, 1.18], "br": [1.85, 0.88], "wb": 0.84, "wt": 0.6, "front": "sport", "heckteil": "band", "zwei": 1},
	"esport": {"l": 4.75, "w": 0.98, "y0": 0.16, "wr": 0.37, "af": -1.45, "ar": 1.45, "nase": 0.64, "haube": 0.78, "gurt": 0.84, "heck": 0.92,
		"bf": [-1.05, 0.78], "tf": [-0.1, 1.24], "tr": [0.75, 1.24], "br": [2.0, 0.92], "wb": 0.86, "wt": 0.62, "front": "zu", "heckteil": "band", "zwei": 1},
	"roadster": {"l": 4.1, "w": 0.92, "y0": 0.15, "wr": 0.34, "af": -1.3, "ar": 1.15, "nase": 0.64, "haube": 0.8, "gurt": 0.84, "heck": 0.88,
		"bf": [-0.55, 0.8], "tf": [-0.05, 1.18], "tr": [0.4, 1.0], "br": [0.7, 0.86], "wb": 0.82, "wt": 0.66, "offen": 1, "front": "sport", "zwei": 1},
	"muscle": {"l": 4.95, "w": 0.99, "y0": 0.2, "wr": 0.36, "af": -1.55, "ar": 1.35, "nase": 0.8, "haube": 0.92, "gurt": 0.94, "heck": 0.98,
		"bf": [-0.5, 0.92], "tf": [0.15, 1.34], "tr": [0.85, 1.34], "br": [1.85, 0.97], "wb": 0.88, "wt": 0.66, "front": "breit", "heckteil": "band", "hutze": 1, "zwei": 1},
	"drift": {"l": 4.5, "w": 0.98, "y0": 0.14, "wr": 0.35, "af": -1.4, "ar": 1.25, "nase": 0.68, "haube": 0.8, "gurt": 0.84, "heck": 0.92,
		"bf": [-0.75, 0.8], "tf": [0.0, 1.26], "tr": [0.75, 1.26], "br": [1.65, 0.9], "wb": 0.84, "wt": 0.63, "front": "sport", "heckteil": "doppel", "breit": 1, "zwei": 1},
	"suv": {"l": 4.75, "w": 0.99, "y0": 0.32, "wr": 0.41, "af": -1.45, "ar": 1.4, "nase": 0.98, "haube": 1.1, "gurt": 1.12, "heck": 1.16,
		"bf": [-0.95, 1.1], "tf": [-0.3, 1.7], "tr": [1.6, 1.68], "br": [2.25, 1.18], "wb": 0.9, "wt": 0.74, "front": "breit", "reling": 1},
	"gelaende": {"l": 4.5, "w": 0.95, "y0": 0.38, "wr": 0.44, "af": -1.35, "ar": 1.3, "nase": 1.08, "haube": 1.16, "gurt": 1.18, "heck": 1.18,
		"bf": [-0.75, 1.16], "tf": [-0.55, 1.9], "tr": [2.0, 1.9], "br": [2.15, 1.2], "wb": 0.89, "wt": 0.84, "front": "rund", "ersatzrad": 1, "reling": 1},
	"lieferwagen": {"l": 5.6, "w": 1.0, "y0": 0.26, "wr": 0.36, "af": -1.85, "ar": 1.6, "nase": 0.95, "haube": 1.14, "gurt": 1.16, "heck": 1.16,
		"bf": [-2.2, 1.14], "tf": [-1.4, 2.1], "tr": [-0.5, 2.15], "br": [-0.4, 1.16], "wb": 0.93, "wt": 0.82, "kasten": 1},
	"kleinbus": {"l": 6.1, "w": 1.02, "y0": 0.28, "wr": 0.38, "af": -2.0, "ar": 1.8, "nase": 0.95, "haube": 1.12, "gurt": 1.14, "heck": 1.14,
		"bf": [-2.45, 1.12], "tf": [-1.75, 2.3], "tr": [2.75, 2.3], "br": [2.95, 1.16], "wb": 0.95, "wt": 0.86, "anzeige": 1},
	"shuttle": {"l": 5.3, "w": 1.0, "y0": 0.26, "wr": 0.36, "af": -1.7, "ar": 1.6, "nase": 0.98, "haube": 1.12, "gurt": 1.14, "heck": 1.14,
		"bf": [-2.35, 1.12], "tf": [-1.6, 2.05], "tr": [2.2, 2.05], "br": [2.55, 1.16], "wb": 0.94, "wt": 0.8, "anzeige": 1, "front": "zu"},
}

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


## Karosserie aus Querschnitten (Stationen: z, Oberkante, halbe Breite)
static func _loft(stations: Array, y0: float, offen := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ctr := Vector3(0.0, y0 + 0.28, (float(stations[0][0]) + float(stations[stations.size() - 1][0])) * 0.5)
	var rings: Array = []
	for s in stations:
		var z: float = s[0]
		var yt: float = s[1]
		var hw: float = s[2]
		var c: float = minf(0.14, (yt - y0) * 0.35)
		rings.append([
			Vector3(hw - 0.12, y0, z), Vector3(hw, y0 + c, z), Vector3(hw, yt - c, z), Vector3(hw - 0.16, yt, z),
			Vector3(-(hw - 0.16), yt, z), Vector3(-hw, yt - c, z), Vector3(-hw, y0 + c, z), Vector3(-(hw - 0.12), y0, z),
		])
	for i in range(rings.size() - 1):
		for k in range(8):
			if offen and i == 3 and k == 3:
				continue      # Blick vom Fahrerplatz: kein Blech quer durch den Fahrgastraum
			var k2: int = (k + 1) % 8
			_quad4(st, rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2], ctr)
	for ring in [rings[0], rings[rings.size() - 1]]:
		var rc := Vector3(0.0, 0.5 * (y0 + float(ring[2].y)), ring[0].z)
		for k in range(8):
			_tri(st, rc, ring[k], ring[(k + 1) % 8], ctr)
	return st.commit()


static func _beam(parent: Node3D, a: Vector3, b: Vector3, t: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(t, t, a.distance_to(b))
	mi.mesh = bm
	mi.material_override = mat
	mi.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 20
	cm.rings = 1
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _lamp(col: Color, em: Color, e: float) -> StandardMaterial3D:
	var m := BusModel._std(col, 0.15)
	m.emission_enabled = true
	m.emission = em
	m.emission_energy_multiplier = e
	return m


## Maße eines Typs mit den gewählten Karosserie-Teilen
static func masse(typ: String, look: Dictionary) -> Dictionary:
	var p: Dictionary = (TYPEN.get(typ, TYPEN["limousine"]) as Dictionary).duplicate(true)
	var zr: float = float(p["l"]) * 0.5
	match int(look.get("form", 0)):
		1:   # Business-Limousine: Stufenheck
			p["tr"] = [minf(p["tr"][0], zr * 0.42), p["tf"][1] + 0.02]
			p["br"] = [zr * 0.74, p["gurt"] + 0.05]
			p["heck"] = p["gurt"] + 0.06
			p["kasten"] = 0
		2:   # Kombi: langes Dach, steiles Heck
			p["tr"] = [zr - 0.42, p["tf"][1]]
			p["br"] = [zr - 0.1, p["gurt"] + 0.06]
			p["heck"] = p["gurt"] + 0.06
			p["reling"] = 1
			p["kasten"] = 0
		3:   # Coupé: flaches Dach, zwei Türen
			p["tf"] = [p["tf"][0] + 0.12, p["tf"][1] - 0.12]
			p["tr"] = [minf(p["tr"][0], zr * 0.3), p["tf"][1]]
			p["br"] = [zr * 0.8, p["gurt"] + 0.03]
			p["zwei"] = 1
			p["kasten"] = 0
	if int(look.get("form", 0)) > 0:
		p.erase("offen")
	match int(look.get("front", 0)):
		1: p["front"] = "schmal"
		2: p["front"] = "breit"
		3: p["front"] = "sport"
	match int(look.get("heck", 0)):
		1: p["heckteil"] = "eckig"
		2: p["heckteil"] = "band"
		3: p["heckteil"] = "doppel"
	return p


static func make(skin, typ: String, look: Dictionary) -> Dictionary:
	var p: Dictionary = masse(typ, look)
	var zf: float = -float(p["l"]) * 0.5
	var zr: float = -zf
	var hw: float = p["w"]
	var y0: float = p["y0"]
	var wr: float = p["wr"]
	var bf := Vector2(p["bf"][0], p["bf"][1])
	var tf := Vector2(p["tf"][0], p["tf"][1])
	var tr := Vector2(p["tr"][0], p["tr"][1])
	var br := Vector2(p["br"][0], p["br"][1])
	var wb: float = p["wb"]
	var wt: float = p["wt"]
	var open: bool = p.has("offen")
	var root := Node3D.new()
	var paint: ShaderMaterial = BusModel.paint_material(skin)
	# Muster im Lack-Shader sind auf den Bus (12 x 3 x 2,55 m) geeicht
	paint.set_shader_parameter("lp_scale", Vector3(1.275 / hw, 2.0 / maxf(tf.y, 1.2), 12.0 / float(p["l"])))
	var glass: Material = BusModel._shared_mat("glass")
	var black: Material = BusModel._shared_mat("black")
	var chrome: Material = BusModel._shared_mat("chrome")
	# Karosserie
	var key: String = str([typ, look.get("form", 0)])
	if not _cache.has(key):
		var nase: float = p["nase"]
		var z_mid: float = maxf(minf(br.x, zr - 0.3) - 0.45, bf.x + 0.3)
		var stationen := [
			[zf, nase - 0.26, hw - 0.15], [zf + 0.13, nase - 0.1, hw - 0.07], [minf(zf + 0.5, bf.x - 0.08), nase, hw - 0.02],
			[bf.x, p["haube"], hw], [z_mid, p["gurt"], hw], [zr - 0.22, p["heck"], hw - 0.02], [zr, float(p["heck"]) - 0.08, hw - 0.09]]
		_cache[key] = _loft(stationen, y0)
		_cache[key + "offen"] = _loft(stationen, y0, true)
	var body := MeshInstance3D.new()
	body.mesh = _cache[key]
	body.material_override = paint
	root.add_child(body)
	# Kabine
	var innen: Node3D = null
	var cctr := Vector3(0.0, (bf.y + tf.y) * 0.5, (tf.x + tr.x) * 0.5)
	if not open:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_quad4(st, Vector3(-wb, bf.y, bf.x), Vector3(wb, bf.y, bf.x), Vector3(wt, tf.y, tf.x), Vector3(-wt, tf.y, tf.x), cctr)
		_quad4(st, Vector3(-wt, tr.y, tr.x), Vector3(wt, tr.y, tr.x), Vector3(wb, br.y, br.x), Vector3(-wb, br.y, br.x), cctr)
		for sg in [1.0, -1.0]:
			_quad4(st, Vector3(sg * wb, bf.y, bf.x), Vector3(sg * wt, tf.y, tf.x), Vector3(sg * wt, tr.y, tr.x), Vector3(sg * wb, br.y, br.x), cctr)
		var cab := MeshInstance3D.new()
		cab.mesh = st.commit()
		cab.material_override = glass
		cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cab)
		var roof := BusModel._box(root, Vector3(wt * 2.0 + 0.02, 0.06, tr.x - tf.x + 0.1), Vector3(0.0, (tf.y + tr.y) * 0.5 + 0.01, (tf.x + tr.x) * 0.5), paint, Vector3(atan2(tf.y - tr.y, tr.x - tf.x), 0.0, 0.0))
		roof.name = "Dach"
		for sg in [1.0, -1.0]:
			_beam(root, Vector3(sg * wb, bf.y, bf.x), Vector3(sg * wt, tf.y, tf.x), 0.07, paint)
			_beam(root, Vector3(sg * wt, tr.y, tr.x), Vector3(sg * wb, br.y, br.x), 0.12, paint)
			# Säulen zwischen den Fenstern
			var span: float = tr.x - tf.x
			var posts: Array = [0.55] if p.has("zwei") else [0.36, 0.88]
			if span > 2.4:
				posts = []
				var np: int = roundi(span / 1.05)
				for i in range(np):
					posts.append((float(i) + 0.6) / float(np))
			for q in posts:
				var zq: float = tf.x + span * float(q)
				_beam(root, Vector3(sg * (wb + 0.005), bf.y - 0.02, zq + 0.05), Vector3(sg * (wt + 0.012), tf.y, zq), 0.06, black)
	else:
		# Offen: Innenraum, zwei Sitze, Überrollbügel
		innen = Node3D.new()      # wird ausgeblendet, wenn der Fahrerplatz zu sehen ist
		root.add_child(innen)
		BusModel._box(innen, Vector3(wb * 1.7, 0.05, br.x - bf.x + 0.15), Vector3(0.0, bf.y + 0.01, (bf.x + br.x) * 0.5 + 0.1), black)
		var leder := BusModel._std(Color(0.32, 0.12, 0.08), 0.6)
		for sg in [1.0, -1.0]:
			BusModel._box(innen, Vector3(0.46, 0.5, 0.14), Vector3(sg * 0.38, bf.y + 0.22, 0.45), leder, Vector3(-0.2, 0.0, 0.0))
			_beam(root, Vector3(sg * 0.2, bf.y, 0.62), Vector3(sg * 0.2, bf.y + 0.42, 0.6), 0.05, chrome)
			_beam(root, Vector3(sg * 0.56, bf.y, 0.62), Vector3(sg * 0.56, bf.y + 0.42, 0.6), 0.05, chrome)
			_beam(root, Vector3(sg * 0.2, bf.y + 0.42, 0.6), Vector3(sg * 0.56, bf.y + 0.42, 0.601), 0.05, chrome)
			_beam(root, Vector3(sg * wb, bf.y, bf.x), Vector3(sg * wt, tf.y, tf.x), 0.06, black)
		_beam(root, Vector3(-wt, tf.y, tf.x), Vector3(wt, tf.y, tf.x + 0.001), 0.05, black)
	# Frontscheibe mit eigener Farbe (bei Schaden Riss), leicht vor der Kabine
	var gfm := BusModel._std(Color(0.06, 0.08, 0.1), 0.04, 0.1)
	gfm.metallic_specular = 0.9
	var sg_st := SurfaceTool.new()
	sg_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gn: Vector3 = Vector3(0.0, tf.x - bf.x, -(tf.y - bf.y)).normalized() * 0.012
	var lo: Vector2 = bf.lerp(tf, 0.06)
	var hi: Vector2 = bf.lerp(tf, 0.95)
	_quad4(sg_st, Vector3(-wb * 0.93, lo.y, lo.x) + gn, Vector3(wb * 0.93, lo.y, lo.x) + gn, Vector3(wt * 0.94, hi.y, hi.x) + gn, Vector3(-wt * 0.94, hi.y, hi.x) + gn, cctr)
	var glass_front := MeshInstance3D.new()
	glass_front.mesh = sg_st.commit()
	glass_front.material_override = gfm
	root.add_child(glass_front)
	# Kastenwagen: geschlossener Laderaum
	if int(p.get("kasten", 0)) == 1:
		var kz: float = tr.x - 0.05
		BusModel._box(root, Vector3(wt * 2.0 + 0.14, tf.y - bf.y + 0.12, zr - kz - 0.05), Vector3(0.0, (tf.y + bf.y) * 0.5 + 0.05, (zr + kz) * 0.5 - 0.02), paint)
		for sg in [-1.0, 1.0]:
			BusModel._box(root, Vector3(0.02, 1.5, 0.03), Vector3(sg * (hw + 0.004), 1.05, kz + 1.1), black)
		BusModel._box(root, Vector3(0.03, 1.4, 0.02), Vector3(0.0, 1.35, zr - 0.02), black)
	# Seiten: Spiegel, Türfugen, Griffe, Schweller
	for sg in [-1.0, 1.0]:
		BusModel._box(root, Vector3(0.16, 0.1, 0.06), Vector3(sg * (wb + 0.13), bf.y + 0.14, bf.x + 0.25), black)
		var doors: Array = [0.08, 0.95] if p.has("zwei") else [0.05, 0.48, 0.93]
		for q in doors:
			BusModel._box(root, Vector3(0.012, (p["gurt"] as float) - y0 - 0.2, 0.012), Vector3(sg * (hw + 0.002), (float(p["gurt"]) + y0) * 0.5, lerpf(bf.x + 0.25, minf(br.x, tr.x + 0.35), float(q))), black)
		for q in (doors.slice(1)):
			BusModel._box(root, Vector3(0.025, 0.025, 0.16), Vector3(sg * (hw + 0.008), float(p["gurt"]) - 0.17, lerpf(bf.x + 0.25, minf(br.x, tr.x + 0.35), float(q)) - 0.16), chrome if p.has("chrom") else black)
		BusModel._box(root, Vector3(0.03, 0.09, float(p["ar"]) - float(p["af"]) - wr * 2.4), Vector3(sg * (hw - 0.01), y0 + 0.06, (float(p["ar"]) + float(p["af"])) * 0.5), black)
		if p.has("chrom"):
			BusModel._box(root, Vector3(0.012, 0.02, br.x - bf.x - 0.3), Vector3(sg * (hw - 0.02), float(p["gurt"]) - 0.02, (bf.x + br.x) * 0.5), chrome)
		if p.has("reling"):
			BusModel._box(root, Vector3(0.04, 0.05, tr.x - tf.x - 0.1), Vector3(sg * (wt - 0.06), tf.y + 0.09, (tf.x + tr.x) * 0.5), black)
	# Lampen, Grill, Stoßfänger
	var head_mat := _lamp(Color(1.0, 1.0, 0.95), Color(1.0, 0.97, 0.88), 0.6)
	var tail_mat := _lamp(Color(0.6, 0.02, 0.02), Color(1.0, 0.05, 0.02), 0.5)
	var ind_mat := BusModel._std(Color(1.0, 0.55, 0.05), 0.2)
	var ly: float = float(p["nase"]) - 0.13
	var fw: float = hw - 0.15
	match str(p.get("front", "normal")):
		"schmal":
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.46, 0.055, 0.06), Vector3(sx * (fw - 0.2), ly + 0.02, zf + 0.03), head_mat, Vector3(0.0, 0.0, sx * 0.08))
			BusModel._box(root, Vector3(fw * 1.0, 0.09, 0.05), Vector3(0.0, ly - 0.15, zf + 0.02), black)
		"breit":
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.28, 0.14, 0.06), Vector3(sx * (fw - 0.12), ly, zf + 0.03), head_mat)
			BusModel._box(root, Vector3(fw * 1.15, 0.26, 0.05), Vector3(0.0, ly - 0.05, zf + 0.02), black)
			for i in range(4):
				BusModel._box(root, Vector3(fw * 1.12, 0.015, 0.06), Vector3(0.0, ly - 0.14 + i * 0.06, zf + 0.018), chrome)
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.025, 0.28, 0.065), Vector3(sx * fw * 0.58, ly - 0.05, zf + 0.018), chrome)
			BusModel._box(root, Vector3(fw * 1.18, 0.025, 0.065), Vector3(0.0, ly + 0.09, zf + 0.018), chrome)
		"sport":
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.4, 0.08, 0.06), Vector3(sx * (fw - 0.16), ly + 0.02, zf + 0.04), head_mat, Vector3(0.0, 0.0, sx * 0.2))
				BusModel._box(root, Vector3(0.36, 0.2, 0.05), Vector3(sx * (fw - 0.18), y0 + 0.2, zf + 0.02), black)
			BusModel._box(root, Vector3(fw * 0.8, 0.16, 0.05), Vector3(0.0, y0 + 0.2, zf + 0.0), black)
			BusModel._box(root, Vector3(hw * 1.8, 0.03, 0.24), Vector3(0.0, y0 + 0.03, zf + 0.04), black)
		"rund":
			for sx in [-1.0, 1.0]:
				_cyl(root, 0.12, 0.06, Vector3(sx * (fw - 0.12), ly - 0.01, zf + 0.02), head_mat, Vector3(PI * 0.5, 0.0, 0.0))
				_cyl(root, 0.135, 0.04, Vector3(sx * (fw - 0.12), ly - 0.01, zf + 0.03), chrome, Vector3(PI * 0.5, 0.0, 0.0))
			for i in range(5):
				BusModel._box(root, Vector3(0.05, 0.2, 0.05), Vector3((i - 2) * 0.13, ly - 0.03, zf + 0.02), black)
		"zu":
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.34, 0.07, 0.06), Vector3(sx * (fw - 0.14), ly + 0.02, zf + 0.03), head_mat)
			BusModel._box(root, Vector3(fw * 1.2, 0.02, 0.055), Vector3(0.0, ly + 0.03, zf + 0.025), _lamp(Color(0.5, 0.8, 1.0), Color(0.4, 0.75, 1.0), 1.2))
		_:
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.36, 0.1, 0.06), Vector3(sx * (fw - 0.16), ly, zf + 0.03), head_mat, Vector3(0.0, 0.0, sx * 0.1))
			BusModel._box(root, Vector3(fw * 1.1, 0.13, 0.05), Vector3(0.0, ly - 0.1, zf + 0.02), black)
			BusModel._box(root, Vector3(fw * 1.1, 0.025, 0.055), Vector3(0.0, ly - 0.03, zf + 0.02), chrome)
	for sx in [-1.0, 1.0]:
		BusModel._box(root, Vector3(0.12, 0.05, 0.05), Vector3(sx * (fw - 0.02), ly - 0.13, zf + 0.05), ind_mat)
	var ty: float = float(p["heck"]) - 0.2
	match str(p.get("heckteil", "normal")):
		"band":
			BusModel._box(root, Vector3((hw - 0.12) * 2.0, 0.07, 0.05), Vector3(0.0, ty, zr - 0.005), tail_mat)
		"eckig", "doppel":
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.26, 0.17, 0.05), Vector3(sx * (hw - 0.27), ty - 0.02, zr - 0.005), tail_mat)
		_:
			for sx in [-1.0, 1.0]:
				BusModel._box(root, Vector3(0.38, 0.1, 0.05), Vector3(sx * (hw - 0.27), ty, zr - 0.005), tail_mat)
	BusModel._box(root, Vector3(hw * 1.8, 0.12, 0.12), Vector3(0.0, y0 + 0.08, zf + 0.04), black)
	BusModel._box(root, Vector3(hw * 1.8, 0.12, 0.12), Vector3(0.0, y0 + 0.1, zr - 0.04), black)
	_plates(root, y0 + 0.13, zf - 0.02, zr + 0.025, 0.0022)
	if p.has("hutze"):
		BusModel._box(root, Vector3(0.5, 0.1, 0.7), Vector3(0.0, float(p["haube"]) + 0.02, (zf + bf.x) * 0.5 + 0.15), black)
	if p.has("ersatzrad"):
		_cyl(root, wr * 0.92, 0.22, Vector3(0.0, float(p["gurt"]) - 0.02, zr + 0.12), BusModel._shared_mat("rubber"), Vector3(PI * 0.5, 0.0, 0.0))
		_cyl(root, wr * 0.5, 0.24, Vector3(0.0, float(p["gurt"]) - 0.02, zr + 0.12), BusModel._shared_mat("rim"), Vector3(PI * 0.5, 0.0, 0.0))
	if p.has("taxi"):
		var ts := BusModel._box(root, Vector3(0.62, 0.16, 0.2), Vector3(0.0, tf.y + 0.12, tf.x + 0.35), _lamp(Color(1.0, 0.85, 0.2), Color(1.0, 0.8, 0.2), 1.0))
		ts.name = "Taxischild"
		for ry in [0.0, PI]:
			var tl := Label3D.new()
			tl.text = "TAXI"
			tl.font_size = 40
			tl.pixel_size = 0.0035
			tl.modulate = Color(0.05, 0.05, 0.05)
			tl.outline_size = 0
			tl.position = Vector3(0.0, tf.y + 0.12, tf.x + 0.35 + (0.11 if ry == 0.0 else -0.11))
			tl.rotation.y = ry
			tl.double_sided = false
			tl.visibility_range_end = 60.0
			root.add_child(tl)
	# Zielanzeige: bei Kleinbussen über der Scheibe, sonst unsichtbar
	var label := Label3D.new()
	label.text = ""
	label.visible = p.has("anzeige")
	var disp := BusModel._box(root, Vector3(1.1, 0.18, 0.05), Vector3(0.0, tf.y + 0.02, tf.x - 0.06), BusModel._shared_mat("display"))
	disp.visible = p.has("anzeige")
	if p.has("anzeige"):
		label.font_size = 36
		label.pixel_size = 0.0032
		label.modulate = Color(1.0, 0.62, 0.1)
		label.outline_size = 0
		label.position = Vector3(0.0, tf.y + 0.02, tf.x - 0.095)
		label.rotation.y = PI
		label.double_sided = false
		label.visibility_range_end = 90.0
	root.add_child(label)
	# Räder
	var w: Dictionary = _raeder(root, [[float(p["af"]), hw - 0.075], [float(p["ar"]), hw - 0.075]], wr, 1.12 if p.has("breit") else 1.0)
	for wz in [p["af"], p["ar"]]:
		for sx in [-1.0, 1.0]:
			_cyl(root, wr + 0.07, 0.02, Vector3(sx * (hw - 0.004), wr + 0.02, float(wz)), black, Vector3(0.0, 0.0, PI * 0.5))
			if p.has("breit"):
				BusModel._box(root, Vector3(0.09, 0.06, wr * 2.3), Vector3(sx * (hw + 0.01), wr * 2.0 + 0.06, float(wz)), paint)
	var out: Dictionary = _fertig(root, body, paint, glass_front, head_mat, tail_mat, disp, label, w, {"node": null, "wheel": null},
		{"zf": zf, "zr": zr, "hw": hw, "h": tf.y, "y0": y0, "dent_y": (y0 + float(p["nase"])) * 0.5 + 0.05})
	# Augpunkt so hinter der Scheibe, dass der Fahrerplatz (cockpit.gd) in jede Kabine passt
	var klein: bool = typ in ["kleinwagen", "flitzer"]
	var ck: float = wb / (0.79 if klein else 0.86)
	out["cam_eye"] = Vector3(-0.35 * ck, tf.y - 0.161 * ck, tf.x + 0.365 * ck) if klein else Vector3(-0.38 * ck, tf.y - 0.164 * ck, tf.x + 0.445 * ck)
	out["cam_pitch"] = 10.0 if klein else 8.5
	out["cab_k"] = ck
	out["cab_small"] = klein
	out["cab_open"] = open
	out["innen"] = innen
	out["body_mesh"] = _cache[key]
	out["body_open"] = _cache[key + "offen"]
	out["chase"] = 0.4 + float(p["l"]) * 0.033 + maxf(0.0, tf.y - 1.4) * 0.15
	out["hood"] = Vector3(0.0, (float(p["nase"]) + float(p["haube"])) * 0.5, lerpf(zf, bf.x, 0.58))
	out["roof"] = Vector3(0.0, maxf(tf.y, tr.y) + 0.04, (tf.x + tr.x) * 0.5)
	out["wing_y"] = maxf(float(p["heck"]), br.y if br.x > zr - 0.4 else 0.0)
	if br.x > zr - 0.4:   # Steilheck: Spoiler am Dachende
		out["wing_y"] = tr.y
		out["wing_z"] = tr.x + 0.25
	return out


static func _plates(root: Node3D, y: float, zf: float, zr: float, px: float) -> void:
	for zz in [zf, zr]:
		BusModel._box(root, Vector3(0.36, 0.08, 0.02), Vector3(0.0, y, zz), BusModel._shared_mat("plate"))
		var pl := Label3D.new()
		pl.text = "DD-BS 2026"
		pl.font_size = 24
		pl.pixel_size = px
		pl.modulate = Color(0.05, 0.05, 0.05)
		pl.outline_size = 0
		pl.position = Vector3(0.0, y, zz - 0.012 if zz < 0.0 else zz + 0.012)
		pl.rotation.y = PI if zz < 0.0 else 0.0
		pl.visibility_range_end = 25.0
		root.add_child(pl)


## Räder: Liste [z, halbe Spur]. Die vorderen (z < 0) lenken.
static func _raeder(root: Node3D, axes: Array, wr: float, broad := 1.0) -> Dictionary:
	var pivots: Array = []
	var wheels: Array = []
	for ax in axes:
		for sx in [-1.0, 1.0]:
			var piv := Node3D.new()
			piv.position = Vector3(sx * float(ax[1]), wr, float(ax[0]))
			root.add_child(piv)
			var spin := Node3D.new()
			spin.scale = Vector3(wr / 0.5 * broad * (1.0 if wr < 0.5 else 0.8), wr / 0.5, wr / 0.5)
			piv.add_child(spin)
			BusModel._wheel(spin, sx)
			wheels.append(spin)
			if float(ax[0]) < 0.0:
				pivots.append(piv)
	return {"pivots": pivots, "wheels": wheels}


## Fahrerplatz (Armaturenbrett, Lenkrad, Dachrahmen), nur in der Fahrerkamera sichtbar
static func _cockpit(root: Node3D, wb: float, bf: Vector2, tf: Vector2, tr: Vector2, lenker := false) -> Dictionary:
	var cockpit := Node3D.new()
	cockpit.visible = false
	root.add_child(cockpit)
	var dash_mat := BusModel._std(Color(0.09, 0.09, 0.1), 0.7)
	var trim_mat := BusModel._std(Color(0.2, 0.21, 0.23), 0.6)
	var zc: float = bf.x + 0.17
	if not lenker:
		BusModel._box(cockpit, Vector3(wb * 1.96, 0.22, 0.5), Vector3(0.0, bf.y + 0.04, zc), dash_mat)
		BusModel._box(cockpit, Vector3(0.55, 0.12, 0.2), Vector3(-0.38, bf.y + 0.16, zc + 0.16), dash_mat)
		BusModel._box(cockpit, Vector3(wb * 1.9, 0.05, 1.0), Vector3(0.0, tf.y - 0.02, minf(tf.x + 0.6, tr.x)), trim_mat)
		for sx in [-1.0, 1.0]:
			BusModel._box(cockpit, Vector3(0.1, 0.5, 1.6), Vector3(sx * (wb - 0.06), bf.y - 0.22, bf.x + 1.65), trim_mat)
	var instr := _lamp(Color(0.02, 0.02, 0.03), Color(0.25, 0.55, 1.0), 0.8)
	BusModel._box(cockpit, Vector3(0.4, 0.08, 0.02), Vector3(-0.38 if not lenker else 0.0, bf.y + 0.19, zc + 0.26), instr, Vector3(-0.6, 0.0, 0.0))
	var wheel_root := Node3D.new()
	wheel_root.position = Vector3(-0.38 if not lenker else 0.0, bf.y + 0.16, zc + 0.42)
	wheel_root.rotation = Vector3(deg_to_rad(-62.0), 0.0, 0.0)
	cockpit.add_child(wheel_root)
	var steer_wheel := Node3D.new()
	wheel_root.add_child(steer_wheel)
	var tor := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.125
	tm.outer_radius = 0.16
	tm.rings = 24
	tm.ring_segments = 8
	tor.mesh = tm
	tor.material_override = dash_mat
	steer_wheel.add_child(tor)
	for k in range(3):
		var sp := BusModel._box(steer_wheel, Vector3(0.13, 0.02, 0.03), Vector3.ZERO, dash_mat, Vector3(0.0, float(k) * TAU / 3.0, 0.0))
		sp.position = Vector3(cos(float(k) * TAU / 3.0) * 0.065, 0.0, -sin(float(k) * TAU / 3.0) * 0.065)
	return {"node": cockpit, "wheel": steer_wheel}


## Gemeinsamer Abschluss: Dellen, Rauch, Auspuff, Flammen und alle Maße im Rückgabe-Dictionary
static func _fertig(root: Node3D, body: Node3D, paint: Material, glass_front: MeshInstance3D, head_mat: Material, tail_mat: Material,
		disp: Node3D, label: Label3D, w: Dictionary, cp: Dictionary, g: Dictionary) -> Dictionary:
	var zf: float = g["zf"]
	var zr: float = g["zr"]
	var hw: float = g["hw"]
	var h: float = g["h"]
	var dy: float = g["dent_y"]
	var dent_front := BusModel._dent(root, Vector3(hw * 1.5, 0.36, 0.05), Vector3(0.0, dy, zf - 0.03))
	var dent_rear := BusModel._dent(root, Vector3(hw * 1.5, 0.36, 0.05), Vector3(0.0, dy + 0.05, zr + 0.03))
	var dent_l := BusModel._dent(root, Vector3(0.05, 0.4, 1.3), Vector3(-hw - 0.02, dy + 0.02, -0.4))
	var dent_r := BusModel._dent(root, Vector3(0.05, 0.4, 1.3), Vector3(hw + 0.02, dy + 0.02, -0.4))
	var smoke := BusModel._box(root, Vector3(0.8, 0.5, 0.7), Vector3(0.0, dy + 0.5, zf + 0.5), BusModel._std(Color(0.3, 0.3, 0.32, 0.35), 1.0))
	(smoke.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visible = false
	var fl: Dictionary = BusModel._flames(root, zr, hw * 0.52, float(g["y0"]) + 0.08, 0.55)
	return {"root": root, "pivots": w["pivots"], "wheels": w["wheels"],
		"visuals": {"body": body, "paint": paint, "glass_front": glass_front, "dent_front": dent_front, "dent_rear": dent_rear,
			"dent_side_l": dent_l, "dent_side_r": dent_r, "smoke": smoke},
		"lights": {"head": head_mat, "tail": tail_mat, "display": disp}, "display": label,
		"cockpit": cp["node"], "steer_wheel": cp["wheel"], "flames": fl["node"], "flame_groups": fl["groups"], "flame_light": fl["light"],
		"big": false, "cam_eye": Vector3(-0.38, 1.2, 0.1), "cam_pitch": 4.0, "chase": 0.55,
		"box": Vector3(hw * 2.0 + 0.05, h, zr * 2.0 + 0.1), "box_y": h * 0.5 + 0.03, "spot": Vector3(hw * 0.65, dy + 0.1, zf - 0.02),
		"hit": Vector4(hw + 0.65, zr + 0.8, hw + 0.55, zr + 0.6), "half": Vector2(hw + 0.05, zr + 0.1), "hit_zone": zr * 0.5,
		"half_w": hw, "rear_z": zr, "front_z": zf, "wing_y": 0.92, "low_y": g["y0"], "tag_y": h + 1.2, "wb": zr * 1.2,
		"hood": Vector3(0.0, 0.8, zf * 0.65), "roof": Vector3(0.0, h, 0.2)}


# --- Sonderfahrzeuge -----------------------------------------------------------------

static func _unsichtbar(root: Node3D) -> Dictionary:
	var label := Label3D.new()
	label.visible = false
	root.add_child(label)
	var disp := MeshInstance3D.new()
	disp.visible = false
	root.add_child(disp)
	var gm := BusModel._std(Color(0.06, 0.08, 0.1), 0.04, 0.1)
	var glass := MeshInstance3D.new()
	glass.material_override = gm
	root.add_child(glass)
	return {"label": label, "disp": disp, "glass": glass}


static func make_quad(skin) -> Dictionary:
	var root := Node3D.new()
	var paint: ShaderMaterial = BusModel.paint_material(skin)
	paint.set_shader_parameter("lp_scale", Vector3(2.2, 2.0, 6.0))
	var black: Material = BusModel._shared_mat("black")
	var chrome: Material = BusModel._shared_mat("chrome")
	var body := BusModel._box(root, Vector3(0.36, 0.26, 1.3), Vector3(0.0, 0.62, 0.0), black)
	BusModel._box(root, Vector3(0.5, 0.16, 0.6), Vector3(0.0, 0.82, -0.42), paint, Vector3(0.15, 0.0, 0.0))    # Tankverkleidung
	BusModel._box(root, Vector3(0.36, 0.12, 0.75), Vector3(0.0, 0.86, 0.3), BusModel._std(Color(0.05, 0.05, 0.06), 0.85))   # Sitz
	for z in [-0.62, 0.62]:
		for sx in [-1.0, 1.0]:
			BusModel._box(root, Vector3(0.36, 0.05, 0.66), Vector3(sx * 0.42, 0.76, z), paint, Vector3(0.0, 0.0, -sx * 0.12))
			_beam(root, Vector3(sx * 0.14, 0.5, z), Vector3(sx * 0.46, 0.32, z + 0.001), 0.05, chrome)
	_beam(root, Vector3(0.0, 0.75, -0.55), Vector3(0.0, 1.12, -0.3), 0.06, black)
	_beam(root, Vector3(-0.38, 1.13, -0.22), Vector3(0.38, 1.13, -0.219), 0.04, chrome)
	for sx in [-1.0, 1.0]:
		BusModel._box(root, Vector3(0.14, 0.05, 0.05), Vector3(sx * 0.42, 1.13, -0.2), black)
	var head_mat := _lamp(Color(1.0, 1.0, 0.95), Color(1.0, 0.97, 0.88), 0.6)
	var tail_mat := _lamp(Color(0.6, 0.02, 0.02), Color(1.0, 0.05, 0.02), 0.5)
	for sx in [-1.0, 1.0]:
		_cyl(root, 0.07, 0.06, Vector3(sx * 0.18, 0.78, -0.78), head_mat, Vector3(PI * 0.5, 0.0, 0.0))
	BusModel._box(root, Vector3(0.3, 0.06, 0.04), Vector3(0.0, 0.74, 0.86), tail_mat)
	# Gepäckträger
	for z in [-0.85, 0.72, 0.88]:
		_beam(root, Vector3(-0.3, 0.92, z), Vector3(0.3, 0.92, z + 0.001), 0.025, black)
	var u: Dictionary = _unsichtbar(root)
	var w: Dictionary = _raeder(root, [[-0.62, 0.48], [0.62, 0.48]], 0.3, 1.1)
	var cp: Dictionary = _cockpit(root, 0.4, Vector2(-0.75, 0.86), Vector2(-0.3, 1.3), Vector2(0.4, 1.3), true)
	var out: Dictionary = _fertig(root, body, paint, u["glass"], head_mat, tail_mat, u["disp"], u["label"], w, cp,
		{"zf": -0.95, "zr": 0.95, "hw": 0.6, "h": 1.15, "y0": 0.32, "dent_y": 0.62})
	out["cam_eye"] = Vector3(0.0, 1.5, 0.35)
	out["chase"] = 0.42
	out["wing_y"] = 0.95
	out["hood"] = Vector3(0.0, 0.9, -0.55)
	out["roof"] = Vector3(0.0, 0.95, 0.75)
	return out


## Panzer als robuster Schieber, ohne Waffe: Kuppel mit Rundumleuchte statt Rohr
static func make_panzer(skin) -> Dictionary:
	var root := Node3D.new()
	var paint: ShaderMaterial = BusModel.paint_material(skin)
	paint.set_shader_parameter("lp_scale", Vector3(0.8, 1.2, 1.8))
	var black: Material = BusModel._shared_mat("black")
	if not _cache.has("panzer"):
		_cache["panzer"] = _loft([[-3.3, 1.05, 1.15], [-2.5, 1.5, 1.2], [2.7, 1.55, 1.2], [3.3, 1.35, 1.15]], 0.5)
	var body := MeshInstance3D.new()
	body.mesh = _cache["panzer"]
	body.material_override = paint
	root.add_child(body)
	for sx in [-1.0, 1.0]:
		BusModel._box(root, Vector3(0.6, 0.12, 6.7), Vector3(sx * 1.45, 1.12, 0.0), paint)                 # Kettenschutz
		BusModel._box(root, Vector3(0.52, 0.12, 5.4), Vector3(sx * 1.45, 0.06, 0.0), black)
		BusModel._box(root, Vector3(0.52, 0.1, 6.0), Vector3(sx * 1.45, 0.98, 0.0), black)
		for e in [-1.0, 1.0]:
			BusModel._box(root, Vector3(0.52, 0.1, 1.05), Vector3(sx * 1.45, 0.5, e * 3.0), black, Vector3(e * -1.0, 0.0, 0.0))
	_cyl(root, 1.05, 0.55, Vector3(0.0, 1.8, 0.2), paint)
	_cyl(root, 0.6, 0.18, Vector3(0.0, 2.14, 0.2), paint)
	_cyl(root, 0.16, 0.22, Vector3(0.45, 2.3, 0.6), _lamp(Color(1.0, 0.6, 0.1), Color(1.0, 0.5, 0.05), 1.5))
	_beam(root, Vector3(-0.6, 2.05, 0.8), Vector3(-0.6, 3.1, 0.85), 0.025, black)
	BusModel._box(root, Vector3(0.02, 0.26, 0.42), Vector3(-0.6, 2.95, 1.08), BusModel._std(Color(0.98, 0.8, 0.1), 0.7))
	var head_mat := _lamp(Color(1.0, 1.0, 0.95), Color(1.0, 0.97, 0.88), 0.6)
	var tail_mat := _lamp(Color(0.6, 0.02, 0.02), Color(1.0, 0.05, 0.02), 0.5)
	for sx in [-1.0, 1.0]:
		_cyl(root, 0.13, 0.1, Vector3(sx * 0.95, 1.3, -2.95), head_mat, Vector3(PI * 0.5, 0.0, 0.0))
		BusModel._box(root, Vector3(0.24, 0.12, 0.05), Vector3(sx * 0.9, 1.15, 3.3), tail_mat)
	var u: Dictionary = _unsichtbar(root)
	var axes: Array = []
	for i in range(6):
		axes.append([-2.5 + i * 1.0, 1.45])
	var w: Dictionary = _raeder(root, axes, 0.44)
	w["pivots"] = []
	var cp: Dictionary = _cockpit(root, 0.7, Vector2(-1.3, 1.9), Vector2(-0.6, 2.6), Vector2(0.6, 2.6))
	var out: Dictionary = _fertig(root, body, paint, u["glass"], head_mat, tail_mat, u["disp"], u["label"], w, cp,
		{"zf": -3.35, "zr": 3.35, "hw": 1.75, "h": 2.3, "y0": 0.6, "dent_y": 1.0})
	out["cam_eye"] = Vector3(0.0, 2.75, -0.4)
	out["cam_pitch"] = 5.0
	out["chase"] = 0.8
	out["wing_y"] = 1.55
	out["hood"] = Vector3(0.0, 1.5, 2.4)
	out["roof"] = Vector3(0.0, 2.25, 0.2)
	return out


static func make_formel(skin) -> Dictionary:
	var root := Node3D.new()
	var paint: ShaderMaterial = BusModel.paint_material(skin)
	paint.set_shader_parameter("lp_scale", Vector3(1.9, 2.4, 2.4))
	var black: Material = BusModel._shared_mat("black")
	if not _cache.has("formel"):
		_cache["formel"] = _loft([[-2.5, 0.3, 0.14], [-1.4, 0.5, 0.24], [-0.6, 0.62, 0.36], [0.2, 0.64, 0.42], [1.3, 0.6, 0.34], [2.2, 0.45, 0.2]], 0.1)
	var body := MeshInstance3D.new()
	body.mesh = _cache["formel"]
	body.material_override = paint
	root.add_child(body)
	for sx in [-1.0, 1.0]:
		BusModel._box(root, Vector3(0.46, 0.34, 1.5), Vector3(sx * 0.58, 0.32, 0.55), paint)
		BusModel._box(root, Vector3(0.4, 0.26, 0.04), Vector3(sx * 0.58, 0.32, -0.21), black)
		BusModel._box(root, Vector3(0.03, 0.26, 0.42), Vector3(sx * 0.95, 0.2, -2.42), paint)                  # Frontflügel-Endplatten
		BusModel._box(root, Vector3(0.03, 0.5, 0.5), Vector3(sx * 0.5, 0.78, 2.3), paint)
		_beam(root, Vector3(sx * 0.3, 0.68, 0.3), Vector3(0.0, 0.92, -0.35), 0.05, black)                       # Bügel
		for z in [-1.5, 1.5]:
			_beam(root, Vector3(sx * 0.2, 0.42, z), Vector3(sx * 0.68, 0.36, z + 0.001), 0.035, black)
			_beam(root, Vector3(sx * 0.2, 0.22, z), Vector3(sx * 0.68, 0.28, z + 0.12), 0.035, black)
	_beam(root, Vector3(0.0, 0.92, -0.35), Vector3(0.0, 0.62, -0.62), 0.05, black)
	BusModel._box(root, Vector3(1.9, 0.03, 0.34), Vector3(0.0, 0.12, -2.45), black)
	BusModel._box(root, Vector3(1.86, 0.03, 0.18), Vector3(0.0, 0.2, -2.3), paint, Vector3(0.25, 0.0, 0.0))
	BusModel._box(root, Vector3(1.0, 0.04, 0.34), Vector3(0.0, 0.98, 2.32), black, Vector3(-0.15, 0.0, 0.0))
	BusModel._box(root, Vector3(1.8, 0.04, 3.2), Vector3(0.0, 0.08, 0.3), black)
	BusModel._box(root, Vector3(0.26, 0.4, 0.5), Vector3(0.0, 0.78, 0.55), paint)                              # Lufthutze
	BusModel._box(root, Vector3(0.44, 0.05, 0.6), Vector3(0.0, 0.64, -0.12), black)                            # Cockpitöffnung
	_kugel(root, 0.15, Vector3(0.0, 0.78, 0.05), BusModel._std(Color(0.95, 0.8, 0.1), 0.3))                     # Helm
	var head_mat := _lamp(Color(1.0, 1.0, 0.95), Color(1.0, 0.97, 0.88), 0.4)
	var tail_mat := _lamp(Color(0.6, 0.02, 0.02), Color(1.0, 0.05, 0.02), 0.5)
	for sx in [-1.0, 1.0]:
		BusModel._box(root, Vector3(0.12, 0.04, 0.05), Vector3(sx * 0.12, 0.3, -2.44), head_mat)
	BusModel._box(root, Vector3(0.1, 0.18, 0.04), Vector3(0.0, 0.36, 2.24), tail_mat)
	var u: Dictionary = _unsichtbar(root)
	var w: Dictionary = _raeder(root, [[-1.5, 0.78], [1.5, 0.76]], 0.33, 1.5)
	var cp: Dictionary = _cockpit(root, 0.3, Vector2(-0.62, 0.62), Vector2(-0.3, 0.95), Vector2(0.3, 0.95), true)
	var out: Dictionary = _fertig(root, body, paint, u["glass"], head_mat, tail_mat, u["disp"], u["label"], w, cp,
		{"zf": -2.6, "zr": 2.45, "hw": 0.95, "h": 0.98, "y0": 0.18, "dent_y": 0.35})
	out["cam_eye"] = Vector3(0.0, 0.92, 0.15)
	out["cam_pitch"] = 3.0
	out["chase"] = 0.5
	out["wing_y"] = 0.98
	out["hood"] = Vector3(0.0, 0.62, 1.1)
	out["roof"] = Vector3(0.0, 0.98, 0.6)
	return out


static func _kugel(parent: Node3D, r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi
