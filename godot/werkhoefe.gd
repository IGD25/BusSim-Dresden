extends Node3D
## Fiktive Werkstätten auf freien Flächen der Dresdner Karte.
## Hallenmitte, Drehung (Tor nach +Z), Anfahrt auf der Straße, Straßenname.
const Terrain = preload("res://terrain.gd")
const AI = preload("res://ai_driver.gd")
const SITES := [
	[Vector2(-106.32, 92.37), 2.9399, Vector2(-103.70, 79.58), "Wilsdruffer Straße"],
	[Vector2(-2103.37, 676.35), -2.1969, Vector2(-2114.31, 668.44), "Oederaner Straße"],
	[Vector2(-56.65, -1831.82), 4.71351, Vector2(-71.10, -1831.80), "Hansastraße"],
	[Vector2(-682.53, 2343.52), 1.72181, Vector2(-668.25, 2341.34), "Bergstraße"],
	[Vector2(2898.36, 864.29), -0.37837, Vector2(2893.41, 876.74), "Marie-Stritt-Straße"],
	[Vector2(4267.47, 3134.53), 2.56984, Vector2(4275.20, 3122.51), "Winterbergstraße"],
	[Vector2(3882.23, -898.01), -0.36215, Vector2(3877.16, -884.64), "Käthe-Kollwitz-Ufer"],
	[Vector2(7192.84, -832.90), -2.8835, Vector2(7189.42, -845.86), "Crostauer Weg"],
]
const INK := Color("172431")
const TEAL := Color("33edd1")
const PAINT := Color("107c78")
const STEEL := Color("9baab1")
const AMBER := Color("ffb735")
var target := -1
var route := PackedVector2Array()
var last_origin := Vector2.INF
var road_points: Array[Vector3] = []


func _ready() -> void:
	var mesh := _hall_mesh()
	for i in range(SITES.size()):
		var site: Array = SITES[i]
		var p: Vector2 = site[0]
		var road: Vector2 = site[2]
		road_points.append(Vector3(road.x, Terrain.at(road.x, road.y), road.y))
		var hall := StaticBody3D.new()
		hall.position = Vector3(p.x, Terrain.at(p.x, p.y), p.y)
		hall.rotation.y = site[1]
		add_child(hall)
		var view := MeshInstance3D.new()
		view.mesh = mesh
		view.visibility_range_end = 750.0
		hall.add_child(view)
		var wall := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(14, 5.8, 8)
		wall.shape = shape
		wall.position = Vector3(0, 2.7, -1.6)
		hall.add_child(wall)
		_text(hall, "WERKSTATT", Vector3(-2, 5.02, 2.55), 0.012, Color.WHITE)
		_text(hall, "%02d" % (i + 1), Vector3(5.42, 5.02, 2.55), 0.012, INK)
		_text(hall, site[3], Vector3(4.8, 3.65, 2.55), 0.0039, TEAL)
		_text(hall, "W", Vector3(6.32, 4.25, 6.26), 0.015, INK)


static func _text(parent: Node3D, title: String, p: Vector3, unit: float, color: Color) -> void:
	var label := Label3D.new()
	label.position = p
	label.text = title
	label.font_size = 84
	label.pixel_size = unit
	label.outline_size = 0
	label.modulate = color
	label.visibility_range_end = 180.0
	label.layers = 2
	parent.add_child(label)


# Alle Hallen teilen ein Mesh mit einer Oberfläche.
static func _box(st: SurfaceTool, pos: Vector3, size: Vector3, color: Color) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var arrays := cube.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in arrays[Mesh.ARRAY_INDEX]:
		st.set_color(color.srgb_to_linear())
		st.set_normal(normals[i])
		st.add_vertex(vertices[i] + pos)


static func _hall_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 2.5, -1.6), Vector3(14, 6.2, 8), INK)
	_box(st, Vector3(0, 5.65, -1.6), Vector3(14.5, 0.23, 8.55), STEEL)
	_box(st, Vector3(0, 4.98, 2.43), Vector3(14, 1.16, 0.14), PAINT)
	_box(st, Vector3(5.42, 4.98, 2.47), Vector3(3.13, 1.16, 0.12), TEAL)
	_box(st, Vector3(0, 4.26, 2.96), Vector3(14.4, 0.16, 1.44), INK)
	_box(st, Vector3(0, 4.18, 3.69), Vector3(14.4, 0.08, 0.05), TEAL)
	for x in [-4.3, 0.52]:
		for row in range(10):
			var col := STEEL if row > 0 else PAINT
			_box(st, Vector3(x, 0.2 + 0.39 * row, 2.42), Vector3(4.37, 0.36, 0.08), col)
		for j in range(4):
			_box(st, Vector3(x - 1.58 + j * 1.05, 2.54, 2.49), Vector3(0.94, 0.29, 0.05), INK)
		for side in [-1, 1]:
			var px: float = x + 2.2 * side
			_box(st, Vector3(px, 0.45, 2.86), Vector3(0.16, 1.33, 0.16), AMBER)
			for y in [0.52, 0.85]:
				_box(st, Vector3(px, y, 2.86), Vector3(0.17, 0.12, 0.17), INK)
	_box(st, Vector3(4.93, 1.58, 2.44), Vector3(3.3, 3.2, 0.06), Color("405c68"))
	for x in [3.26, 4.45, 6.6]:
		_box(st, Vector3(x, 1.53, 2.48), Vector3(0.075, 3.28, 0.08), STEEL)
	_box(st, Vector3(4.96, 1, 2.51), Vector3(3.4, 0.09, 0.08), TEAL)
	_box(st, Vector3(6.32, 1.65, 6.1), Vector3(0.26, 4, 0.26), INK)
	_box(st, Vector3(6.32, 4.25, 6.1), Vector3(1.7, 1.64, 0.26), TEAL)
	for side in [-1, 1]:
		for j in range(15):
			_box(st, Vector3(7.01 * side, 2.5, -5.35 + j * 0.53), Vector3(0.08, 5.77, 0.09), PAINT)
		_box(st, Vector3(7.07 * side, 4.98, -1.6), Vector3(0.08, 0.42, 8), TEAL)
	st.index()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_energy_multiplier = 0.18
	st.set_material(mat)
	return st.commit()


func nearest(p: Vector3) -> int:
	var best := 0
	for i in range(1, road_points.size()):
		if p.distance_squared_to(road_points[i]) < p.distance_squared_to(road_points[best]):
			best = i
	return best


func at_site(p: Vector3) -> bool:
	var q := road_points[nearest(p)]
	return absf(p.y - q.y) < 3.0 and p.distance_to(q) <= 16.0


func navigate(i: int, p: Vector3, traffic) -> void:
	target = i
	route.clear()
	last_origin = Vector2.INF
	update_route(p, traffic)


func update_route(p: Vector3, traffic) -> void:
	if target < 0:
		return
	var origin := Vector2(p.x, p.z)
	if last_origin.distance_squared_to(origin) < 45.0 * 45.0:
		return
	last_origin = origin
	var end: Vector2 = SITES[target][2]
	route = AI.find_path(traffic, origin, end, 1)
	if route.is_empty():
		route.append(origin)
	route.append(end)


func draw_route(c: Control, project: Callable, mini: bool) -> void:
	if target < 0:
		return
	var pts := PackedVector2Array()
	var center := c.size * 0.5
	for point in route:
		var v: Vector2 = project.call(Vector3(point.x, 0, point.y))
		if mini and v.distance_to(center) > center.x - 6:
			if pts.size() > 1:
				_line(c, pts)
			pts.clear()
		else:
			pts.append(v)
	if pts.size() > 1:
		_line(c, pts)


func _line(c: Control, pts: PackedVector2Array) -> void:
	c.draw_polyline(pts, INK, 6.0, true)
	c.draw_polyline(pts, TEAL, 3.5, true)


func draw_markers(c: Control, project: Callable, mini: bool) -> void:
	var font := ThemeDB.fallback_font
	var center := c.size * 0.5
	for i in range(road_points.size()):
		var v: Vector2 = project.call(road_points[i])
		if mini:
			if v.distance_to(center) > center.x - 14:
				if target != i:
					continue
				v = center + (v - center).limit_length(center.x - 14)
		elif not Rect2(Vector2.ZERO, c.size).has_point(v):
			continue
		if i == target:
			c.draw_circle(v, 14, Color.WHITE)
		c.draw_circle(v, 12, INK)
		c.draw_circle(v, 10, TEAL)
		c.draw_string(font, v + Vector2(-10, 5), "W", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, INK)
