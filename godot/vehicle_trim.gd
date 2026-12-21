extends RefCounted
## Anbauteile für die spielbaren Modelle. Eine gemeinsame Oberfläche je Karosserie.
const Parts = preload("res://vehicle_parts.gd")
const INK := Color("141c24")
const GREY := Color("454e58")
const CHROME := Color("bcc7cd")
const RED := Color("b01020")
const AMBER := Color("ff9f31")
static var cache := {}
static var trim_material: StandardMaterial3D


static func add(parent: Node3D, kind: int) -> void:
	if not trim_material:
		trim_material = StandardMaterial3D.new()
		trim_material.vertex_color_use_as_albedo = true
		trim_material.roughness = 0.41
		trim_material.metallic = 0.18
	if cache.has(kind):
		var node := MeshInstance3D.new()
		node.name = "Anbauteile"
		node.mesh = cache[kind]
		node.material_override = trim_material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
		return
	var kit := Parts.new()
	if kind == 0:
		_transit(kit)
	else:
		_auto(kit,kind == 2)
	cache[kind] = kit.finish(parent,trim_material,"Anbauteile").mesh


static func _auto(k: Parts, small: bool) -> void:
	# Scheinwerfereinfassungen, Lufteinlässe, Zierleisten und Türfugen
	k.panel(Vector3(0,0.452,-2.386),Vector3(1.13,0.217,0.052),0.065,INK)
	for j in range(4):
		k.box(Vector3(0,0.394+0.039*j,-2.416),Vector3(0.98,0.014,0.013),GREY)
	k.panel(Vector3(0,0.71,2.388),Vector3(1.73,0.176,0.040),0.063,INK)
	k.box(Vector3(0,0.747,2.413),Vector3(1.18,0.021,0.014),RED)
	k.panel(Vector3(0,0.477,2.404),Vector3(0.525,0.161,0.045),0.025,INK)
	k.box(Vector3(0,0.294,2.438),Vector3(1.28,0.032,0.052),GREY)
	for side in [-1,1]:
		var s := float(side)
		k.panel(Vector3(s*0.63,0.633,-2.389),Vector3(0.451,0.154,0.055),0.047,INK)
		k.panel(Vector3(s*0.703,0.432,-2.38),Vector3(0.20,0.116,0.044),0.028,INK)
		k.box(Vector3(s*0.704,0.457,-2.407),Vector3(0.155,0.023,0.023),CHROME)
		k.box(Vector3(s*0.953,0.336,0),Vector3(0.05,0.079,2.11),INK)
		k.box(Vector3(s*0.968,0.39,0),Vector3(0.023,0.018,2.00),CHROME)
		k.bar(Vector3(s*0.875,0.848,-0.919),Vector3(s*0.875,0.905,1.66),0.024,0.020,CHROME)
		k.box(Vector3(s*0.954,0.54,0.42),Vector3(0.008,0.356,0.014),INK)
		k.box(Vector3(s*0.943,0.708,0.212),Vector3(0.065,0.043,0.182),CHROME)
		k.bar(Vector3(s*0.823,0.882,-0.671),Vector3(s*1.022,0.98,-0.707),0.042,0.04,INK)
		k.panel(Vector3(s*1.02,0.993,-0.715),Vector3(0.202,0.11,0.104),0.041,INK)
		k.panel(Vector3(s*1.02,0.999,-0.66),Vector3(0.165,0.079,0.012),0.033,GREY)
		k.panel(Vector3(s*0.78,0.338,2.432),Vector3(0.124,0.039,0.026),0.018,RED)
		if small:
			k.box(Vector3(s*0.661,1.391,0.464),Vector3(0.041,0.041,1.36),INK)
		else:
			k.box(Vector3(s*0.94,0.735,1.08),Vector3(0.055,0.04,0.174),CHROME)
	if small:
		k.panel(Vector3(0,1.391,1.434),Vector3(1.395,0.065,0.238),0.026,INK)
	else:
		k.panel(Vector3(0,0.943,2.129),Vector3(1.518,0.044,0.117),0.021,GREY)


static func _transit(k: Parts) -> void:
	# Heckblende mit Lichtgehäusen und Lamellen, Seitenklappen und Positionsleuchten
	k.panel(Vector3(0,2.106,5.951),Vector3(2.396,1.13,0.09),0.11,INK)
	k.panel(Vector3(0,1.098,5.979),Vector3(1.828,0.779,0.041),0.036,GREY)
	k.panel(Vector3(0,0.51,6.073),Vector3(0.619,0.163,0.013),0.018,INK)
	k.box(Vector3(0,1.533,6.013),Vector3(2.04,0.029,0.018),CHROME)
	k.box(Vector3(0,0.695,6.008),Vector3(2.09,0.048,0.032),INK)
	for side in [-1,1]:
		var s := float(side)
		k.panel(Vector3(s*1.095,1.127,6.006),Vector3(0.264,0.852,0.047),0.078,INK)
		k.panel(Vector3(s*1.095,0.917,6.039),Vector3(0.151,0.085,0.019),0.019,AMBER)
		k.panel(Vector3(s*1.095,0.806,6.039),Vector3(0.151,0.063,0.018),0.019,CHROME)
		k.panel(Vector3(s*1.051,2.838,5.938),Vector3(0.207,0.056,0.044),0.024,RED)
		k.panel(Vector3(s*0.907,0.82,-5.982),Vector3(0.586,0.231,0.086),0.062,INK)
		k.box(Vector3(s*1.281,1.131,0),Vector3(0.028,0.054,11.629),INK)
		k.box(Vector3(s*1.281,0.373,0),Vector3(0.027,0.084,11.48),INK)
		for z in [-5.64,-2.57,1.62,3.54,5.61]:
			k.box(Vector3(s*1.292,0.51,z),Vector3(0.021,0.059,0.137),AMBER)
		for z in [3.59,4.745,5.581]:
			k.box(Vector3(s*1.281,0.794,z),Vector3(0.018,0.63,0.016),GREY)
		for i in range(6):
			k.box(Vector3(s*1.284,0.62+i*0.078,4.166),Vector3(0.024,0.029,0.873),INK)
	for i in range(2):
		var vent := Vector3(0,3.323,0.05+i*1.126)
		k.disc(vent,0.452,0.019,INK,Basis(Vector3.RIGHT,PI/2))
		k.disc(vent+Vector3.UP*0.022,0.113,0.022,GREY,Basis(Vector3.RIGHT,PI/2))
		for j in range(6):
			k.box(vent+Vector3.UP*0.019,Vector3(0.023,0.016,0.886),GREY,Basis(Vector3.UP,j*PI/6))
