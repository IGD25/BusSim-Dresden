extends RefCounted
## Viele kleine Bauteile als eine Oberfläche. Vorne an einem Bedienelement ist
## lokal +Z (zum Fahrer), +Y ist oben. Maße in Metern, Farben als sRGB.
var st := SurfaceTool.new()
var cube := BoxMesh.new()
var frame := Transform3D.IDENTITY
var glow := 0.0


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish(parent: Node3D, mat: Material, tag: String) -> MeshInstance3D:
	st.index()
	var out := MeshInstance3D.new()
	out.mesh = st.commit()
	out.name = tag
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	return out


func _point(p: Vector3, n: Vector3, c: Color) -> void:
	st.set_normal(frame.basis * n)
	st.set_color(c)
	st.set_uv(Vector2(glow,0))
	st.add_vertex(frame * p)


func shape(mesh: PrimitiveMesh, pos: Vector3, basis: Basis, col: Color) -> void:
	var a := mesh.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var normal := basis.inverse().transposed()
	var c := col.srgb_to_linear()
	for i in a[Mesh.ARRAY_INDEX]:
		_point(pos + basis*v[i], (normal*n[i]).normalized(), c)


func box(p: Vector3, size: Vector3, c: Color, b := Basis.IDENTITY) -> void:
	shape(cube,p,b*Basis.from_scale(size),c)


func bar(a: Vector3, b: Vector3, width: float, deep: float, c: Color) -> void:
	var axis := (b-a).normalized()
	var ortho := Vector3.BACK if absf(axis.z) < 0.99 else Vector3.UP
	box((a+b)*0.5,Vector3(width,deep,a.distance_to(b)),c,Basis.looking_at(axis,ortho))


func disc(p: Vector3, r: float, depth: float, c: Color, b := Basis.IDENTITY, seg := 24) -> void:
	var m := CylinderMesh.new()
	m.height = depth
	m.top_radius = r
	m.bottom_radius = r
	m.radial_segments = seg
	m.rings = 0
	shape(m,p,b*Basis(Vector3.RIGHT,PI*0.5),c)


func ring(p: Vector3, radius: float, thickness: float, c: Color, segments := 40) -> void:
	var m := TorusMesh.new()
	m.inner_radius = radius - thickness*0.5
	m.outer_radius = radius + thickness*0.5
	m.rings = segments
	m.ring_segments = 8
	shape(m,p,Basis(Vector3.RIGHT, PI*0.5),c)


## Abgerundetes Gehäuse mit geschlossenem Rücken und echten Seitenwänden.
func panel(center: Vector3, size: Vector3, r: float, color: Color, b := Basis.IDENTITY) -> void:
	var h := size*0.5
	r = minf(r,minf(h.x,h.y)*0.99)
	var c := color.srgb_to_linear()
	var face := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in range(4):
		var offset := Vector3((h.x-r)*(1 if i in [0,3] else -1), (h.y-r)*(1 if i < 2 else -1),0)
		for j in range(4):
			var angle := (i+j/3.0)*PI*0.5
			var n := Vector3(cos(angle),sin(angle),0)
			face.append(center+b*(offset+n*r))
			normals.append(b*n)
	var z := b.z*h.z
	for k in range(face.size()):
		var j := (k+1)%face.size()
		var a := face[k]
		var d := face[j]
		for v in [center+z,d+z,a+z]:
			_point(v,b.z,c)
		for v in [center-z,a-z,d-z]:
			_point(v,-b.z,c)
		var n := (normals[k]+normals[j]).normalized()
		for v in [a-z,d+z,d-z,a-z,a+z,d+z]:
			_point(v,n,c)
