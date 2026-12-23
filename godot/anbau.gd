extends RefCounted
## Sichtbare Teile am Fahrzeug (Etappen 31, 37, 42): Was man in der Werkstatt einbaut, sieht man dort und beim Fahren,
## auch die Mitspieler im LAN. Alle Maße kommen aus dem Modell (BusModel.make): front_z, rear_z, half_w, wing_y,
## low_y, hood (Motorhaube), roof (Dach). Innere Teile wie Getriebe sieht man nicht.

const Tuning = preload("res://tuning.gd")
const BusModel = preload("res://bus_model.gd")


static func decorate(m: Dictionary, t: Dictionary) -> void:
	var root: Node3D = m["root"]
	_weg(root, "Tuning")
	var node := Node3D.new()
	node.name = "Tuning"
	root.add_child(node)
	var heck: Node3D = node
	var jk: String = "joint2" if m.has("joint2") else "joint"
	var zr: float = m["rear_z"]
	if m.has(jk):
		# Gelenkbus: Heckteile sitzen am letzten Nachläufer und knicken mit
		var j: Node3D = m[jk]
		_weg(j, "TuningHeck")
		heck = Node3D.new()
		heck.name = "TuningHeck"
		j.add_child(heck)
		heck.position.z = -BusModel.JOINT_Z
	var big: bool = m["big"]
	var g: float = 1.0 if big else 0.62        # Größe der Anbauteile
	var hw: float = m["half_w"]
	var zf: float = m["front_z"]
	var low_y: float = m["low_y"]
	var black: Material = BusModel._shared_mat("black")
	var chrome: Material = BusModel._shared_mat("chrome")
	var carbon := BusModel._std(Color(0.08, 0.08, 0.09), 0.4)
	# Spoiler
	var s: int = Tuning.level(t, "spoiler")
	if s > 0 and not (s == 3 and int(m.get("model", 0)) == _formel()):
		var wing_w: float = hw * 2.0 * (0.8 + 0.1 * s)
		var wing_d: float = 0.25 + 0.12 * s
		var lift: float = (0.08 + 0.12 * s) if big else (0.06 + 0.07 * s)
		var top_y: float = m["wing_y"]
		var wz: float = float(m.get("wing_z", zr)) - wing_d * 0.6
		_box(heck, Vector3(wing_w, 0.05, wing_d), Vector3(0.0, top_y + lift, wz), carbon, Vector3(deg_to_rad(-6.0), 0.0, 0.0))
		for sx in [-0.35, 0.35]:
			_box(heck, Vector3(0.05, lift, 0.12), Vector3(sx * wing_w, top_y + lift * 0.5, wz), carbon)
		if s >= 3:
			for sx in [-0.5, 0.5]:
				_box(heck, Vector3(0.04, 0.22, wing_d + 0.05), Vector3(sx * wing_w, top_y + lift + 0.06, wz), carbon)
	# Motor, der nicht unter die Haube passt, und Aufladung
	var hood: Vector3 = m["hood"]
	var mi: Dictionary = Tuning.item("motor", Tuning.level(t, "motor"))
	if not big and Tuning.level(t, "motor") > 0 and float(mi.get("kg", 0.0)) > 240.0 and not mi.get("strom", false):
		_motor(node, hood, clampf(pow(float(mi["kg"]) / 260.0, 0.33), 1.0, 1.9), int(mi["kg"]) > 800)
	var lad: int = Tuning.level(t, "aufladung")
	if lad > 0 and not big:
		var hy: float = [0.0, 0.05, 0.08, 0.17][lad]
		_box(node, Vector3(0.34 + 0.06 * lad, hy, 0.42), hood + Vector3(0.0, hy * 0.5, 0.18), carbon if lad < 3 else chrome)
		_box(node, Vector3(0.3 + 0.06 * lad, hy * 0.7, 0.02), hood + Vector3(0.0, hy * 0.5, -0.04), black)
	# Auspuff
	if Tuning.level(t, "auspuff") == 3 or Tuning.level(t, "heck") == 3:
		for sx in [-0.36, -0.68, 0.36, 0.68]:
			_rohr(heck, 0.05 * (1.4 if big else 1.0), Vector3(sx * hw, low_y + 0.08 * g, zr + 0.04), chrome)
	elif Tuning.level(t, "auspuff") == 2:
		_rohr(heck, 0.1, Vector3(hw * 0.52, low_y + 0.1 * g, zr + 0.05), chrome)
	# Stoßfänger
	match Tuning.level(t, "stoss"):
		1:
			_box(node, Vector3(hw * 1.9, 0.2 * g, 0.12), Vector3(0.0, low_y + 0.16 * g, zf - 0.08), carbon)
		2:
			for sx in [-0.6, -0.2, 0.2, 0.6]:
				_box(node, Vector3(0.07 * g, 0.75 * g, 0.07 * g), Vector3(sx * hw, low_y + 0.45 * g, zf - 0.18), chrome)
			for y in [0.18, 0.5, 0.8]:
				_box(node, Vector3(hw * 1.5, 0.07 * g, 0.07 * g), Vector3(0.0, low_y + y * g, zf - 0.2), chrome)
		3:
			_box(heck, Vector3(hw * 1.9, 0.2 * g, 0.12), Vector3(0.0, low_y + 0.18 * g, zr + 0.08), carbon)
	# Unterboden
	match Tuning.level(t, "boden"):
		1:
			_box(node, Vector3(hw * 1.96, 0.03, 0.42 * g + 0.1), Vector3(0.0, low_y - 0.03, zf + 0.02), carbon)
		2:
			for sx in [-1.0, 1.0]:
				_box(node, Vector3(0.05, 0.16 * g, (float(m["wb"])) * 0.62), Vector3(sx * (hw + 0.005), low_y + 0.0, 0.0), carbon)
		3:
			for i in range(5):
				_box(heck, Vector3(0.03, 0.18 * g, 0.4 * g), Vector3((i - 2) * hw * 0.32, low_y - 0.02, zr - 0.02), carbon)
			_box(heck, Vector3(hw * 1.7, 0.03, 0.42 * g), Vector3(0.0, low_y + 0.07 * g, zr - 0.02), carbon, Vector3(0.25, 0.0, 0.0))
	# Dach: Fernlicht, Fanfare, Klimaanlage
	var roof: Vector3 = m["roof"]
	if Tuning.level(t, "licht") == 1:
		var lamp := BusModel._std(Color(1.0, 1.0, 0.9), 0.1)
		lamp.emission_enabled = true
		lamp.emission = Color(1.0, 0.97, 0.85)
		lamp.emission_energy_multiplier = 0.9
		for i in range(4):
			_rohr(node, 0.085 * (1.4 if big else 1.0), Vector3((i - 1.5) * hw * 0.42, roof.y + 0.12 * g, roof.z - (0.42 if not big else 1.6)), lamp, 0.08)
			_rohr(node, 0.1 * (1.4 if big else 1.0), Vector3((i - 1.5) * hw * 0.42, roof.y + 0.12 * g, roof.z - (0.36 if not big else 1.54)), black, 0.08)
	if Tuning.level(t, "hupe") == 1:
		for sx in [-0.12, 0.12]:
			_rohr(node, 0.05, Vector3(sx - hw * 0.4, roof.y + 0.08, roof.z), chrome, 0.5)
	for key in ["extra1", "extra2", "extra3"]:
		match Tuning.level(t, key):
			1:
				_box(node, Vector3(hw * 1.2, 0.16 * g + 0.02, 1.0 * g), Vector3(0.0, roof.y + 0.1 * g, roof.z + 0.5 * g), BusModel._shared_mat("roofunit"))
			4:
				_rohr(heck, 0.035, Vector3(0.0, low_y + 0.02, zr + 0.14), chrome, 0.24)
				_box(heck, Vector3(0.09, 0.09, 0.09), Vector3(0.0, low_y + 0.07, zr + 0.24), chrome)
			5:
				_box(heck, Vector3(hw * 1.1, 0.22 * g + 0.04, 0.34 * g), Vector3(0.0, low_y + 0.02, zr - 0.3), BusModel._std(Color(0.7, 0.1, 0.08), 0.5))
	# Fahrwerk: tiefer oder höher
	var fw: int = Tuning.level(t, "fahrwerk")
	m["tune_low"] = [0.0, 0.05, 0.1, 0.0, -0.12, 0.03][fw]
	# Felgen und Reifen
	var rim := StandardMaterial3D.new()
	var fa: int = Tuning.level(t, "felgenart")
	rim.albedo_color = Tuning.RIM_COLORS[Tuning.level(t, "felgen")]
	if Tuning.level(t, "felgen") == 0 and fa == 3:
		rim.albedo_color = Color(0.1, 0.1, 0.11)
	elif Tuning.level(t, "felgen") == 0 and fa == 1:
		rim.albedo_color = Color(0.45, 0.45, 0.46)
	rim.metallic = 0.85 if Tuning.level(t, "felgen") != 1 else 0.3
	rim.roughness = 0.25
	var rk: float = 1.32 if fa == 4 else (1.12 if fa == 2 or fa == 3 else 1.0)
	var re: int = Tuning.level(t, "reifen")
	var tk: float = 1.1 if re == 6 else 1.0                                   # Gelände: grobe, größere Reifen
	for w in m["wheels"]:
		for c in (w as Node).get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh:
				var cm: CylinderMesh = (c as MeshInstance3D).mesh
				if cm.top_radius < 0.45 and cm.top_radius > 0.15:
					(c as MeshInstance3D).material_override = rim
					(c as MeshInstance3D).scale = Vector3(rk, 1.0, rk)
				elif cm.top_radius >= 0.45:
					(c as MeshInstance3D).scale = Vector3(tk, 1.15 if re in [3, 4, 7] else 1.0, tk)


static func _formel() -> int:
	return Tuning.Models.by_id("formelwagen")


## Motorblock, der aus der Haube ragt (Achtzylinder, Busdiesel, Panzerdiesel)
static func _motor(p: Node3D, at: Vector3, k: float, diesel: bool) -> void:
	var block := BusModel._std(Color(0.85, 0.5, 0.08) if diesel else Color(0.55, 0.08, 0.06), 0.45, 0.4)
	var chrome: Material = BusModel._shared_mat("chrome")
	_box(p, Vector3(0.44, 0.2, 0.5) * k, at + Vector3(0.0, 0.1 * k, 0.0), block)
	for i in range(4 if not diesel else 6):
		var n: float = 4.0 if not diesel else 6.0
		var z: float = (float(i) - (n - 1.0) * 0.5) * 0.46 * k / n
		for sx in [-1.0, 1.0]:
			if diesel and sx > 0.0:
				continue
			_box(p, Vector3(0.09, 0.12, 0.06) * k, at + Vector3(sx * 0.12 * k if not diesel else 0.0, 0.25 * k, z), chrome)
	if diesel:
		var rohr := _rohr(p, 0.06 * k, at + Vector3(0.24 * k, 0.4 * k, 0.1 * k), chrome, 0.6 * k)
		rohr.rotation = Vector3.ZERO
	else:
		_box(p, Vector3(0.26, 0.07, 0.36) * k, at + Vector3(0.0, 0.33 * k, 0.0), chrome)


static func _weg(p: Node, n: String) -> void:
	var old: Node = p.get_node_or_null(n)
	if old != null:
		p.remove_child(old)
		old.queue_free()


static func _rohr(p: Node3D, r: float, pos: Vector3, mat: Material, h := 0.3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 12
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.x = PI * 0.5
	p.add_child(mi)
	return mi


static func _box(p: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return BusModel._box(p, size, pos, mat, rot)
