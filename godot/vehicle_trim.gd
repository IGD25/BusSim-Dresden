extends RefCounted
## Anbauteile für die Busse (Heckblende, Klappen, Leuchten). Eine gemeinsame Oberfläche für alle.
## Die PKW bauen ihre Anbauteile in kfz_model.gd nach Maß.
const Parts = preload("res://vehicle_parts.gd")
const INK := Color("141c24")
const GREY := Color("454e58")
const CHROME := Color("bcc7cd")
const RED := Color("b01020")
const AMBER := Color("ff9f31")
static var mesh: Mesh
static var trim_material: StandardMaterial3D


static func add(parent: Node3D) -> void:
	if not trim_material:
		trim_material = StandardMaterial3D.new()
		trim_material.vertex_color_use_as_albedo = true
		trim_material.roughness = 0.41
		trim_material.metallic = 0.18
	if mesh == null:
		var kit := Parts.new()
		_transit(kit)
		mesh = kit.finish(parent,trim_material,"Anbauteile").mesh
		return
	var node := MeshInstance3D.new()
	node.name = "Anbauteile"
	node.mesh = mesh
	node.material_override = trim_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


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
