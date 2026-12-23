extends RefCounted
## Kleine Modelle mit einer gemeinsamen Oberfläche. Maße in Metern, -Z ist vorn.
const INK := Color("213039")
const CREAM := Color("fff0cb")
const OAK := Color("ae683e")
const EDGE := Color("633f2b")
const STEEL := Color("798888")
const ACCENT := Color.TRANSPARENT
var st := SurfaceTool.new()
var cube := BoxMesh.new()


func build(kind: int, mat: Material) -> Mesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		1: _flowers()
		2: _bike()
		3: _terrace()
		4: _market()
		5: _banner()
		6: _umbrella()
	st.index()
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


func _vertex(p: Vector3, n: Vector3, col: Color, glow: float, wind: float) -> void:
	st.set_normal(n)
	st.set_color(col.srgb_to_linear() if col.a > 0.0 else Color.WHITE)
	st.set_uv(Vector2(1.0 - col.a, glow))
	st.set_uv2(Vector2(wind, 0.0))
	st.add_vertex(p)


func _shape(mesh: PrimitiveMesh, pos: Vector3, b: Basis, col: Color, glow := 0.0, wind := 0.0) -> void:
	var a := mesh.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var normal := b.inverse().transposed()
	for k in a[Mesh.ARRAY_INDEX]:
		_vertex(pos + b * v[k], (normal * n[k]).normalized(), col, glow, wind)


func _box(p: Vector3, size: Vector3, col: Color, glow := 0.0, wind := 0.0) -> void:
	_shape(cube, p, Basis.from_scale(size), col, glow, wind)


func _bar(a: Vector3, b: Vector3, width: float, col: Color) -> void:
	var axis := (b - a).normalized()
	var ortho := Vector3.RIGHT if absf(axis.y) > 0.99 else Vector3.UP
	var basis := Basis.looking_at(axis, ortho) * Basis.from_scale(Vector3(width, width, a.distance_to(b)))
	_shape(cube, (a + b) * 0.5, basis, col)


func _round(p: Vector3, radius: float, h: float, col: Color, wind := 0.0) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 2
	mesh.radius = radius
	mesh.height = h
	_shape(mesh, p, Basis.IDENTITY, col, 0.0, wind)


func _flowers() -> void:
	_box(Vector3(0,0.22,0), Vector3(1.82,0.46,0.59), INK)
	for s in [-1,1]:
		for j in range(3):
			_box(Vector3(0,0.115+j*0.127,s*0.308), Vector3(1.86,0.108,0.05), OAK)
	_box(Vector3(0,0.455,0), Vector3(1.95,0.085,0.71), Color("c5bca4"))
	_box(Vector3(0,0.505,0), Vector3(1.79,0.04,0.56), EDGE)
	for i in range(7):
		var x := (i-3)*0.245
		var z := sin(i*4.2)*0.092
		var y := 0.58+0.07*cos(i*2.7)
		_round(Vector3(x,y,z), 0.24, 0.43, Color("49813b") if i%2 else Color("669934"), 0.015)
		_round(Vector3(x,y+0.175,z-0.09), 0.11, 0.17, ACCENT if i%3 else CREAM, 0.026)
		_round(Vector3(x+0.06,y+0.105,z+0.14), 0.084, 0.14, Color("ffae22"), 0.025)


func _bike() -> void:
	# Anlehnbügel, zwei Felgen, Diamantrahmen, Sattel und Lenker
	for x in [-0.38,0.38]:
		_box(Vector3(x,0.38,0.16),Vector3(0.055,0.82,0.055),STEEL)
	_box(Vector3(0,0.8,0.16),Vector3(0.81,0.055,0.055),STEEL)
	for x in [-0.59,0.59]:
		var tire := TorusMesh.new()
		tire.inner_radius = 0.285
		tire.outer_radius = 0.337
		tire.rings = 14
		tire.ring_segments = 4
		var hub := Vector3(x,0.34,-0.05)
		_shape(tire, hub, Basis(Vector3.RIGHT, PI/2.0), INK)
		for a in [0.0,1.047,2.094]:
			var spoke := Vector3(cos(a),sin(a),0)*0.29
			_bar(hub-spoke,hub+spoke,0.012,STEEL)
	var back := Vector3(-0.59,0.34,-0.05)
	var crank := Vector3(-0.10,0.32,-0.05)
	var seat := Vector3(-0.24,0.87,-0.05)
	var fork := Vector3(0.40,0.81,-0.05)
	for edge in [[back,crank],[back,seat],[seat,fork],[crank,seat],[crank,fork],[fork,Vector3(0.59,0.34,-0.05)]]:
		_bar(edge[0],edge[1],0.045,ACCENT)
	_box(seat+Vector3.UP*0.04,Vector3(0.24,0.075,0.15),INK)
	_bar(fork, Vector3(0.36,1.06,-0.05),0.04,STEEL)
	_box(Vector3(0.36,1.06,-0.05),Vector3(0.05,0.05,0.57),INK)


func _canopy(y: float, r: float, rise: float) -> void:
	var roof := CylinderMesh.new()
	roof.top_radius = r*0.09
	roof.bottom_radius = r
	roof.height = rise
	roof.radial_segments = 10
	roof.rings = 0
	_shape(roof, Vector3(0,y+rise*0.5,0), Basis.IDENTITY, ACCENT)
	for i in range(10):
		var a := i*TAU/10
		_bar(Vector3(0,y+rise,0), Vector3(sin(a)*r,y,cos(a)*r), r*0.024, CREAM)


func _umbrella() -> void:
	_canopy(1.98,0.56,0.215)
	_bar(Vector3(0.21,1.21,-0.12),Vector3(0.21,2.07,-0.12),0.022,INK)


func _terrace() -> void:
	_box(Vector3(0,1.31,0),Vector3(0.083,2.66,0.083),CREAM)
	_canopy(2.18,1.60,0.46)
	_box(Vector3(0,2.125,0),Vector3(0.24,0.085,0.24),CREAM,0.84)
	_box(Vector3(0,0.76,0),Vector3(1.25,0.085,0.86),OAK)
	_box(Vector3(0,0.39,0),Vector3(0.22,0.74,0.22),INK)
	for x in [-0.41,0.41]:
		for d in [-1,1]:
			var p := Vector3(x,0,0.78*d)
			_box(p+Vector3.UP*0.225,Vector3(0.35,0.45,0.36),EDGE)
			_box(p+Vector3.UP*0.46,Vector3(0.52,0.065,0.52),OAK)
			_box(p+Vector3(0,0.735,0.23*d),Vector3(0.51,0.5,0.065),ACCENT)
			_box(Vector3(x,0.878,0.255*d),Vector3(0.095,0.15,0.095),CREAM)


func _market() -> void:
	for x in [-1.46,1.46]:
		for z in [-1.0,1.0]:
			_box(Vector3(x,1.18,z),Vector3(0.10,2.38,0.10),EDGE)
	_box(Vector3(0,0.52,0.95),Vector3(3.0,1.04,0.10),OAK)
	_box(Vector3(0,0.47,-0.87),Vector3(3.06,0.94,0.70),EDGE)
	for j in range(5):
		_box(Vector3(0,0.12+j*0.175,-1.23),Vector3(2.94,0.15,0.045),OAK)
	_box(Vector3(0,0.96,-0.88),Vector3(3.25,0.09,0.92),CREAM)
	for i in range(9):
		var x := (i-4)*0.382
		var col := ACCENT if i%2 == 0 else CREAM
		for side in [-1,1]:
			var b := Basis(Vector3.RIGHT, 0.33*side)*Basis.from_scale(Vector3(0.384,0.07,1.56))
			_shape(cube,Vector3(x,2.52,0.73*side),b,col)
			_box(Vector3(x,2.16,1.46*side),Vector3(0.383,0.25,0.05),col,0,0.025)
			_box(Vector3(x,2.0,1.4*side),Vector3(0.072,0.095,0.072),CREAM,1.0)
	# Obstkisten
	for i in range(4):
		var c: Color = [Color("de343e"), Color("f5ac2e"), Color("85aa2b"), Color("792a58")][i]
		var x := (i-1.5)*0.74
		_box(Vector3(x,1.065,-0.92),Vector3(0.68,0.14,0.66),OAK)
		for j in range(5):
			_round(Vector3(x+(j%3-1)*0.18,1.17,-1.04+0.21*floorf(j/3.0)),0.112,0.20,c)
	# Verkäufer mit Schürze
	_box(Vector3(0.56,1.18,0.06),Vector3(0.45,0.8,0.32),INK)
	_box(Vector3(0.56,1.22,-0.11),Vector3(0.36,0.55,0.025),CREAM)
	_round(Vector3(0.56,1.72,0.03),0.154,0.35,Color("d89c71"))
	_round(Vector3(0.56,1.835,0.05),0.168,0.19,EDGE)


func _banner() -> void:
	_box(Vector3(-0.39,2.18,0),Vector3(0.085,4.43,0.085),INK)
	_box(Vector3(0,4.23,0),Vector3(0.98,0.055,0.055),INK)
	_box(Vector3(-0.39,0.43,0),Vector3(0.15,0.88,0.15),STEEL)
	_box(Vector3(-0.39,4.44,0),Vector3(0.14,0.13,0.14),CREAM,0.6)
	# Ein durchgehender Stoffstreifen mit zwei hellen Wellen.
	for i in range(10):
		var x := -0.35+(i+0.5)*0.083
		var wave := 0.11*sin(i*0.65)
		var pts := [2.28, 2.67+wave, 2.76+wave, 2.88+wave, 3.02+wave, 4.20]
		for j in range(5):
			var lo: float = pts[j]
			var hi: float = pts[j+1]
			var col := CREAM if j%2 else ACCENT
			_box(Vector3(x,(lo+hi)*0.5,0),Vector3(0.083,hi-lo,0.017),col,0.0,0.079)
