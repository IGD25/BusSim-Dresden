extends Node3D
## Fahrerkabine des lokalen Spielers. Kein Innenraum bei KI, LAN-Gegnern oder Garagenvorschau.
## Gebaut ist sie für Stadtbus, Limousine und Kleinwagen. Für alle anderen Modelle wird sie an deren
## Augpunkt gesetzt und passend verkleinert oder vergrößert (Werte cab_* im Modell-Dictionary).
const EYE_BUS := Vector3(-0.69, 2.035, -4.25)
const EYE_CAR := Vector3(-0.38, 1.196, 0.245)
const EYE_SMALL := Vector3(-0.35, 1.158, 0.211)
const Parts = preload("res://vehicle_parts.gd")
const Instruments = preload("res://instruments.gd")
const BLACK := Color("111923")
const RUBBER := Color("20262e")
const GRAPHITE := Color("303943")
const SLATE := Color("455363")
const FOG := Color("858e96")
const SILVER := Color("bdc8cb")
const IVORY := Color("eee3cf")
const GLASS := Color("172331")
const POLE := Color("ffbd39")
const PALETTES := [Color("51d8de"),Color("7bbaff"),Color("ff9551"),Color("96df72")]
var wheel := Node3D.new()
var twelve := Marker3D.new()
var screens := SubViewport.new()
var instruments := Instruments.new()
var material := ShaderMaterial.new()
var wipers: Array[Node3D] = []
var sweep := 0.0
var interval := 0.0
var bus := false
var small := false
var offen := false              # Roadster: kein Dach
var laenge := 12.0              # Bus: Länge des Vorderwagens
var kind := 0
var accent: Color
var rim_radius := 0.0
var kit := Parts.new()


func build(vehicle: int, m: Dictionary) -> void:
	name = "Fahrerplatz"
	kind = vehicle
	bus = m["big"]
	small = m.get("cab_small", false)
	offen = m.get("cab_open", false)
	laenge = float(m.get("cab_len", 12.0))
	accent = PALETTES[kind % PALETTES.size()]
	var eye: Vector3 = EYE_BUS if bus else (EYE_SMALL if small else EYE_CAR)
	var k: float = float(m.get("cab_k", 1.0))
	transform = Transform3D(Basis.from_scale(Vector3.ONE * k), (m["cam_eye"] as Vector3) - eye * k)
	material.shader = preload("res://shaders/cabin.gdshader")
	screens.name = "Instrumente"
	screens.size = Instruments.SIZE
	screens.disable_3d = true
	screens.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(screens)
	instruments.setup(not bus,accent)
	screens.add_child(instruments)
	if bus:
		_bus_cabin(eye)
	else:
		_car_cabin(eye)
	kit.finish(self,material,"Verkleidung")
	kit = null
	_wheel(eye)
	_wipers()


func set_steering(road_angle: float) -> void:
	# Positive Physik-Winkel zeigen nach links. +Z zeigt aus der Nabe zum Fahrer.
	# Dadurch bewegt sich die obere Markierung bei Linkseinschlag nach links.
	wheel.rotation.z = road_angle * (4.0 if bus else 3.65)


func update(game, dt: float, paused: bool) -> void:
	if not paused:
		if game.gfx.wetness > 0.5 or sweep > 0.0:
			sweep += dt / 1.65
			if sweep >= 1.0:
				sweep = fposmod(sweep,1.0) if game.gfx.wetness > 0.5 else 0.0
			var fraction := 0.5 - 0.5*cos(TAU*sweep)
			for pivot in wipers:
				pivot.rotation.z = fraction * (1.39 if bus else 1.12)
	interval -= dt
	if interval <= 0.0:
		interval = 1.0/15.0
		instruments.refresh(game)
		material.set_shader_parameter("night",game.gfx.night)


func _screen(pos: Vector3, b: Basis, size: Vector2, computer: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Bordcomputer" if computer else "Tachometer"
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = screens.get_texture()
	mat.uv1_scale = Vector3(554.0/1280 if computer else 719.0/1280,1,1)
	mat.uv1_offset = Vector3(725.0/1280 if computer else 0.0,0,0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.transform = Transform3D(b,pos)
	var pad := 0.038 if bus else 0.021
	kit.panel(pos-b.z*0.035,Vector3(size.x+pad*1.35,size.y+pad*1.35,0.048),pad*0.52,SLATE,b)
	kit.panel(pos-b.z*0.021,Vector3(size.x+pad,size.y+pad,0.04),pad*0.45,BLACK,b)


func _wheel(eye: Vector3) -> void:
	var column := Node3D.new()
	column.name = "Lenksäule"
	column.position = Vector3(eye.x,1.595,-5.06) if bus else (Vector3(eye.x,0.876,-0.312) if small else Vector3(eye.x,0.912,-0.345))
	column.rotation.x = deg_to_rad(-36.0 if bus else -24.0)
	add_child(column)
	column.add_child(wheel)
	wheel.name = "Lenkrad"
	rim_radius = 0.219 if bus else (0.157 if small else 0.177)
	var r := rim_radius
	var k := Parts.new()
	var grip := 0.037 if bus else 0.032
	k.ring(Vector3.ZERO,r,grip,RUBBER,64)
	k.ring(Vector3(0,0,-0.002),r-grip*0.45,0.006,SLATE,64)
	# Die durchgehende Naht und eine farbige Zwölf-Uhr-Marke machen den Einschlag lesbar.
	k.ring(Vector3(0,0,grip*0.44),r-grip*0.21,0.003,FOG,64)
	twelve.name = "Mittelmarkierung"
	twelve.position = Vector3(0,r,0)
	wheel.add_child(twelve)
	k.panel(Vector3(0,r,0),Vector3(0.023,grip+0.002,grip+0.003),0.005,accent)
	var hub := 0.077 if bus else 0.065
	for side in [-1.0,1.0]:
		var sign_x := float(side)
		var a := Vector3(0.13*r*sign_x,-0.011,-0.015)
		var z := Vector3(0.99*r*sign_x,0.012,-0.004)
		k.bar(a,z,0.052,0.024,SLATE)
		k.bar(a+Vector3(0,-0.022,0.013),z+Vector3(0,-0.021,0.01),0.006,0.005,SILVER)
		k.panel(Vector3(sign_x*r*0.59,0,0.006),Vector3(0.31*r,0.042,0.013),0.008,BLACK)
		for j in range(2):
			var x := sign_x*r*(0.515+0.136*j)
			k.panel(Vector3(x,0,0.015),Vector3(0.017,0.028,0.004),0.004,SLATE)
			k.glow = 0.85
			k.box(Vector3(x,0,0.018),Vector3(0.009,0.002,0.001),IVORY)
			if j == 0:
				k.box(Vector3(x,0,0.018),Vector3(0.002,0.009,0.001),IVORY)
			k.glow = 0.0
		k.bar(Vector3(sign_x*r*0.17,-r*0.23,-0.019),Vector3(sign_x*r*0.28,-r*0.955,0.0),0.026,0.022,GRAPHITE)
		k.bar(Vector3(sign_x*r*0.13,-r*0.26,0.0),Vector3(sign_x*r*0.24,-r*0.922,0.013),0.007,0.004,SILVER)
	k.disc(Vector3(0,-0.008,-0.006),hub,0.042,BLACK)
	k.panel(Vector3(0,-0.006,0.014),Vector3(hub*2.35,hub*1.47,0.038),0.037,GRAPHITE)
	k.panel(Vector3(0,-0.006,0.034),Vector3(hub*2.08,hub*1.24,0.009),0.032,RUBBER)
	k.ring(Vector3(0,0,0.04),0.022,0.0026,SILVER,28)
	for i in range(3):
		k.box(Vector3((i-1)*0.008,0,0.041),Vector3(0.004,0.013 if i != 1 else 0.023,0.002),accent)
	k.finish(wheel,material,"Kranz und Speichen")
	var stalks := Parts.new()
	stalks.disc(Vector3(0,0,-0.145),0.055,0.246,RUBBER)
	for side in [-1.0,1.0]:
		stalks.bar(Vector3(0,0,-0.127),Vector3(side*r,0.037,-0.086),0.018,0.017,GRAPHITE)
		stalks.panel(Vector3(side*r,0.037,-0.086),Vector3(0.078,0.029,0.031),0.009,BLACK)
		stalks.box(Vector3(side*r,0.037,-0.069),Vector3(0.042,0.004,0.002),SILVER)
	stalks.finish(column,material,"Lenkstock")


func _vent(pos: Vector3, radius: float, rot: Basis) -> void:
	kit.disc(pos,radius,0.021,BLACK,rot)
	kit.ring(pos+rot.z*0.012,radius,0.007,FOG,28)
	kit.ring(pos+rot.z*0.012,radius*0.82,0.003,accent,28)
	for j in range(-2,3):
		var y := j*0.26
		var width := 1.5*radius*sqrt(1.0-y*y)
		kit.box(pos+rot*Vector3(0,y*radius,0.013),Vector3(width,0.004,0.009),SLATE,rot)


func _switches(p: Vector3, b: Basis, n: int, spacing: float) -> void:
	for i in range(n):
		var q := p+b.x*(i-(n-1)*0.5)*spacing
		kit.panel(q,Vector3(spacing*0.83,spacing,0.022),0.006,BLACK,b)
		kit.panel(q+b.z*0.012,Vector3(spacing*0.74,spacing*0.82,0.01),0.004,GRAPHITE,b)
		kit.glow = 1.05
		kit.box(q+b*Vector3(0,spacing*0.18,0.018),Vector3(spacing*0.44,0.004,0.001),[accent,IVORY,POLE,Color("f75945")][i%4],b)
		kit.glow = 0.0


func _knob(p: Vector3, b: Basis, radius: float) -> void:
	kit.disc(p,radius,0.031,SILVER,b)
	kit.disc(p+b.z*0.015,radius*0.89,0.019,BLACK,b)
	kit.box(p+b*Vector3(0,0.57*radius,0.026),Vector3(0.003,0.01,0.002),accent,b)


func _seat(pos: Vector3, wide: float, fabric: Color) -> void:
	kit.panel(pos+Vector3(0,0.32,0),Vector3(wide,0.14,0.425),0.064,GRAPHITE)
	kit.panel(pos+Vector3(0,0.41,0),Vector3(wide*0.94,0.092,0.43),0.045,fabric)
	kit.panel(pos+Vector3(0,0.68,0.21),Vector3(wide,0.65,0.105),0.083,GRAPHITE,Basis(Vector3.RIGHT,0.105))
	kit.panel(pos+Vector3(0,0.69,0.156),Vector3(wide*0.88,0.56,0.045),0.08,fabric,Basis(Vector3.RIGHT,0.105))
	kit.panel(pos+Vector3(0,0.983,0.238),Vector3(wide*0.77,0.14,0.146),0.058,BLACK)
	kit.box(pos+Vector3(0,0.142,0),Vector3(0.12,0.285,0.13),BLACK)


func _bus_cabin(eye: Vector3) -> void:
	var x := eye.x
	var b := Basis(Vector3.RIGHT,-0.36)
	var angled := Basis(Vector3.UP,-0.43)*b
	# Wannenförmiges Armaturenbrett mit separatem Fahrer- und Ausgabepult
	var hinten := laenge-6.0          # Rückwand
	var mitte := (hinten-6.0)*0.5
	kit.box(Vector3(0,0.42,mitte),Vector3(2.48,0.13,laenge-0.14),SLATE)
	kit.box(Vector3(0,2.85,mitte),Vector3(2.49,0.2,laenge-0.13),FOG)
	kit.panel(Vector3(0,1.055,-5.64),Vector3(2.47,0.63,0.56),0.065,GRAPHITE)
	kit.panel(Vector3(-0.49,1.315,-5.39),Vector3(1.48,0.22,0.57),0.09,RUBBER)
	kit.panel(Vector3(x,1.48,-5.48),Vector3(0.99,0.42,0.32),0.092,SLATE,b)
	kit.panel(Vector3(x,1.595,-5.485),Vector3(0.78,0.326,0.32),0.10,BLACK,b)
	kit.panel(Vector3(x,1.75,-5.395),Vector3(0.72,0.033,0.285),0.014,RUBBER,b)
	_screen(Vector3(x,1.592,-5.283),b,Vector2(0.564,0.215),false)
	_vent(Vector3(x-0.408,1.545,-5.284),0.061,b)
	_switches(Vector3(x+0.38,1.55,-5.21),b,3,0.046)
	_switches(Vector3(x+0.38,1.48,-5.184),b,3,0.046)
	# Bordcomputer auf einem zum Fahrer geneigten Standfuß
	kit.panel(Vector3(0.056,1.308,-5.327),Vector3(0.34,0.26,0.24),0.04,BLACK)
	kit.panel(Vector3(0.061,1.505,-5.287),Vector3(0.473,0.34,0.133),0.034,RUBBER,angled)
	_screen(Vector3(0.025,1.55,-5.197),angled,Vector2(0.405,0.211),true)
	_switches(Vector3(-0.02,1.382,-5.105),angled,6,0.047)
	kit.panel(Vector3(0.36,1.23,-5.21),Vector3(0.14,0.24,0.16),0.04,SLATE,b)
	kit.panel(Vector3(0.36,1.24,-5.12),Vector3(0.10,0.17,0.015),0.022,GLASS,b)
	kit.box(Vector3(0.36,1.27,-5.1),Vector3(0.054,0.007,0.009),accent,b)
	# Getriebetasten, Feststellbremse und seitlicher Schalterblock
	kit.box(Vector3(-1.108,1.257,-4.88),Vector3(0.26,0.25,1.1),GRAPHITE)
	var top := Basis(Vector3.RIGHT,-1.34)
	_switches(Vector3(-1.106,1.401,-4.99),top,4,0.051)
	_switches(Vector3(-1.106,1.406,-4.88),top,4,0.051)
	_knob(Vector3(-1.106,1.409,-4.73),top,0.044)
	kit.panel(Vector3(-0.193,1.176,-4.91),Vector3(0.285,0.32,0.76),0.045,SLATE)
	for j in range(3):
		kit.disc(Vector3(-0.26+j*0.071,1.35,-4.946),0.029,0.045,[Color("c64033"),FOG,accent][j],top)
	for side in [-1,1]:
		kit.bar(Vector3(side*1.193,1.01,-5.943),Vector3(side*1.16,2.784,-5.816),0.112,0.137,RUBBER)
		kit.box(Vector3(side*1.222,0.86,mitte),Vector3(0.08,0.76,laenge-0.21),GRAPHITE)
		kit.box(Vector3(side*1.227,2.68,mitte),Vector3(0.084,0.2,laenge-0.21),SLATE)
		for z in [-3.99,-2.16,-0.56,0.8,2.44,4.0,5.72]:
			if z < hinten-0.2:
				kit.box(Vector3(side*1.228,1.94,z),Vector3(0.086,1.48,0.056),RUBBER)
		kit.box(Vector3(side*0.92,2.73,mitte),Vector3(0.06,0.04,laenge-0.62),IVORY)
	kit.box(Vector3(0,2.765,-5.8),Vector3(2.42,0.26,0.27),RUBBER)
	kit.panel(Vector3(x,2.637,-5.70),Vector3(1.02,0.149,0.056),0.026,SLATE)
	kit.box(Vector3(-1.213,1.916,-4.038),Vector3(0.13,1.58,0.117),RUBBER)
	# Einstiegsstufe und Haltestangen an der Tür
	kit.box(Vector3(0.86,0.53,-5.03),Vector3(0.80,0.105,1.68),BLACK)
	for z in [-5.62,-4.2]:
		kit.bar(Vector3(0.89,0.64,z),Vector3(0.89,2.68,z),0.043,0.043,POLE)
		kit.bar(Vector3(0.89,1.06,z),Vector3(1.22,1.06,z),0.043,0.043,POLE)
	kit.bar(Vector3(0.89,1.04,-5.62),Vector3(0.89,1.04,-4.2),0.04,0.04,POLE)
	kit.bar(Vector3(0.42,0.48,-4.014),Vector3(0.42,2.69,-4.014),0.046,0.046,POLE)
	kit.box(Vector3(1.202,1.76,-4.94),Vector3(0.058,2.07,0.051),RUBBER)
	kit.box(Vector3(0.86,0.594,-4.206),Vector3(0.78,0.019,0.05),POLE)
	# Fahrertrennwand und Fahrgastraum
	kit.panel(Vector3(-0.631,1.47,-3.67),Vector3(1.17,1.97,0.069),0.07,GRAPHITE)
	_seat(Vector3(x,0.706,-4.23),0.55,SLATE)
	var fabric := [Color("327881"),Color("4a6185"),Color("7a4a3c"),Color("4d6b46")][kind % 4] as Color
	for side in [-1,1]:
		# Geschlossene Radkästen unter den erhöhten Sitzbänken.
		for axle in [-3.3,2.6]:
			if axle < hinten-1.5:
				kit.panel(Vector3(0.978*side,0.76,axle),Vector3(0.494,0.59,1.14),0.076,GRAPHITE)
		var px: float = 0.425*side
		kit.bar(Vector3(px,2.35,-3.4),Vector3(px,2.35,hinten-0.57),0.037,0.037,POLE)
		for i in range(9):
			var z := -3.09+i*1.0
			if (side > 0 and i in [3,4]) or z > hinten-0.8:
				continue
			_seat(Vector3(0.91*side,0.807 if i in [0,5,6] else 0.49,z),0.51,fabric)
			if i%2 == 0:
				kit.bar(Vector3(px,0.49,z),Vector3(px,2.73,z),0.038,0.038,POLE)
	kit.box(Vector3(0,1.065,hinten-0.15),Vector3(2.46,1.19,0.13),SLATE)
	kit.glow = 0.72
	for xlight in [-0.73,0.73]:
		kit.box(Vector3(xlight,2.736,mitte),Vector3(0.068,0.032,laenge-0.5),IVORY)
	kit.glow = 0.0


func _car_cabin(eye: Vector3) -> void:
	var sx := 0.92 if small else 1.0
	var sz := 0.77 if small else 1.0
	var sy := 0.97 if small else 1.0
	var x := eye.x
	var f := -0.46 if small else -0.565
	var y := 0.923 if small else 0.96
	var b := Basis(Vector3.RIGHT,-0.25)
	var angled := Basis(Vector3.UP,-0.34)*Basis(Vector3.RIGHT,-0.31)
	var trim := Color("cb7943") if small else Color("acb8c5")
	kit.box(Vector3(0,0.265,0.15),Vector3(1.77*sx,0.11,2.23*sz),RUBBER)
	kit.panel(Vector3(0,0.666*sy,-0.763*sz),Vector3(1.74*sx,0.35*sy,0.345*sz),0.085,GRAPHITE)
	kit.panel(Vector3(0,0.811*sy,-0.779*sz),Vector3(1.71*sx,0.111,0.349*sz),0.058,RUBBER)
	kit.panel(Vector3(0.41*sx,0.781*sy,-0.49*sz),Vector3(0.78*sx,0.179,0.115),0.046,SLATE)
	kit.box(Vector3(0.42*sx,0.874*sy,-0.458*sz),Vector3(0.75*sx,0.018,0.028),trim)
	kit.glow = 0.75
	kit.box(Vector3(0.42*sx,0.858*sy,-0.447*sz),Vector3(0.75*sx,0.004,0.009),accent)
	kit.glow = 0.0
	# Kombiinstrument im Blickfeld oberhalb der Lenksäule
	var w := 0.334 if small else 0.394
	kit.panel(Vector3(x,y,f-0.058),Vector3(w+0.071,0.215,0.141),0.062,BLACK,b)
	kit.panel(Vector3(x,y+0.10,f-0.026),Vector3(w+0.044,0.019,0.095),0.009,GRAPHITE,b)
	_screen(Vector3(x,y,f+0.021),b,Vector2(w,0.142 if small else 0.16),false)
	_vent(Vector3(-0.714*sx,0.863*sy,-0.446*sz),0.056,b)
	_vent(Vector3(0.684*sx,0.857*sy,-0.4*sz),0.054,b)
	var cx := 0.029
	var cz := -0.349 if small else -0.471
	var cy := y-0.032
	kit.panel(Vector3(cx+0.012,cy-0.112,cz-0.023),Vector3(0.317,0.419,0.102),0.042,BLACK,angled)
	_screen(Vector3(cx,cy,cz+0.04),angled,Vector2(0.272,0.151),true)
	_switches(Vector3(cx-0.023,cy-0.113,cz+0.081),angled,6,0.036)
	for dir in [-1.0,0.0,1.0]:
		_knob(Vector3(cx-0.045,cy-0.186,cz+0.09)+angled.x*dir*0.09,angled,0.032)
	# Mittelkonsole mit Schaltknauf, Türen mit Griffen und Sitze
	kit.panel(Vector3(0,0.493,0.134),Vector3(0.274,0.288,1.114),0.054,RUBBER)
	kit.disc(Vector3(0,0.644,-0.108),0.079,0.034,SLATE,Basis(Vector3.RIGHT,PI*0.5))
	kit.bar(Vector3(0,0.65,-0.108),Vector3(0,0.755,-0.086),0.036,0.05,SILVER)
	kit.panel(Vector3(0,0.782,-0.086),Vector3(0.083,0.084,0.094),0.032,BLACK)
	if not offen:
		kit.box(Vector3(0,1.333*sy,0.391*sz),Vector3(1.339*sx,0.019,1.18*sz),GRAPHITE)
	kit.box(Vector3(0,1.327*sy,-0.183*sz),Vector3(1.348*sx,0.03,0.09),RUBBER)
	kit.bar(Vector3(0,1.32*sy,-0.19*sz),Vector3(0,1.288*sy,-0.298*sz),0.024,0.03,BLACK)
	kit.panel(Vector3(0,1.275*sy,-0.28*sz),Vector3(0.236,0.063,0.036),0.02,BLACK,angled)
	kit.panel(Vector3(-0.005,1.278*sy,-0.258*sz),Vector3(0.21,0.046,0.008),0.015,SLATE,angled)
	for side in [-1,1]:
		var px: float = side*0.835*sx
		kit.box(Vector3(px,0.61,0.36*sz),Vector3(0.11,0.483,2.09*sz),RUBBER)
		kit.box(Vector3(px*0.94,0.789,0.276*sz),Vector3(0.059,0.034,1.586*sz),trim)
		kit.box(Vector3(px*0.91,0.652,0.095),Vector3(0.113,0.065,0.485),GRAPHITE)
		kit.box(Vector3(px*0.94,0.733,-0.107),Vector3(0.062,0.026,0.151),SILVER)
		kit.bar(Vector3(0.844*side*sx,0.837*sy,-0.917*sz),Vector3(0.644*side*sx,1.329*sy,-0.169*sz),0.092,0.073,GRAPHITE)
		if not offen:
			kit.bar(Vector3(px,0.80,0.52*sz),Vector3(0.639*side*sx,1.323*sy,0.52*sz),0.087,0.066,RUBBER)
		_seat(Vector3(0.408*side*sx,0.187,0.304*sz),0.488*sx,SLATE if small else RUBBER)
		_seat(Vector3(0.422*side*sx,0.167,1.049*sz),0.531*sx,SLATE)
	kit.panel(Vector3(0,0.714,1.268*sz),Vector3(1.56*sx,0.577,0.056),0.08,GRAPHITE)


func _wipers() -> void:
	# Rotation in der Ebene der jeweiligen Frontscheibe.
	var scale_x := 0.92 if small else 1.0
	for i in range(2):
		var mount := Node3D.new()
		mount.position = Vector3(-1.098+i*1.103,1.245,-5.933) if bus else Vector3((-0.775+i*0.755)*scale_x,0.819 if small else 0.855,-0.704 if small else -0.921)
		mount.rotation.x = 0.08 if bus else (0.854 if small else 0.961)
		add_child(mount)
		var pivot := Node3D.new()
		mount.add_child(pivot)
		wipers.append(pivot)
		var blade := Parts.new()
		var length := 1.073 if bus else 0.742*scale_x
		blade.bar(Vector3.ZERO,Vector3(length*0.61,0.066,0),0.018,0.014,BLACK)
		blade.box(Vector3(length*0.63,0.067,0.009),Vector3(length*0.712,0.018,0.014),RUBBER)
		blade.box(Vector3(length*0.63,0.078,0.005),Vector3(length*0.73,0.008,0.018),BLACK)
		blade.finish(pivot,material,"Wischerblatt")
