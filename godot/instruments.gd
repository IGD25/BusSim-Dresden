extends Control
## Ein gemeinsamer Bildspeicher für Kombiinstrument und Bordcomputer.
## Gezeichnet wird nur bei Änderungen, maximal 15 Mal pro Sekunde.
const SIZE := Vector2i(1280,320)
const WHITE := Color("f5f8ff")
const SUB := Color("a9bfd3")
const ORANGE := Color("ffac50")
const BLUE := Color("51c9ff")
const RED := Color("fe604d")
var pkw := false
var top := 160.0                # Ende der Skala wie beim HUD-Tacho
var tank := 1.0
var tank_km := 0
var strom := false
var accent: Color
var kmh := 0
var gear := "N"
var charge := 0
var boost := false
var sweet := false
var brake := false
var health := 100
var riders := 0
var title := ""
var target := ""
var distance := ""
var street := ""
var bearing := 0
var previous: Array = []


func setup(auto: bool, color: Color) -> void:
	pkw = auto
	accent = color
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(game) -> void:
	var bus = game.bus
	kmh = roundi(absf(bus.speed)*3.6)
	gear = "R" if bus.speed < -0.10 else ("D" if bus.speed > 0.10 else "N")
	charge = clampi(roundi(bus.nitro),0,100)
	boost = bus.boost_on
	sweet = bus.speed >= bus.SWEET_LO and bus.speed <= bus.SWEET_HI
	brake = bus.braking
	health = roundi(bus.life)
	riders = game.riders
	top = game.tacho_max
	tank = snappedf(game.fuel.level,0.01)
	tank_km = int(game.fuel.km_left())
	strom = game.fuel.strom
	street = game.lbl_street.text
	var p := Vector2(bus.position.x,bus.position.z)
	var dest := Vector2.INF
	title = "FREIE FAHRT"
	target = "Dresden"
	if game.race.is_racing():
		title = "RENNEN"
		target = "Ziel"
		dest = Vector2(game.race.finish.x,game.race.finish.z)
	elif game.yards.target >= 0:
		var site: Array = game.yards.SITES[game.yards.target]
		title = "WERKSTATT"
		target = site[3]
		dest = site[2]
	elif game.jobs.active:
		title = "AUFTRAG"
		var j: int = game.jobs.target()
		target = game.city.stop_names[j]
		var pt: Vector3 = game.city.stop_pos[j]
		dest = Vector2(pt.x,pt.z)
	elif game.lines.active and not game.lines.finished():
		title = "LINIE " + game.lines.ref()
		target = game.lines.next_name()
		dest = game.lines.next_xy()
	elif game.next_stop >= 0:
		target = game.city.stop_names[game.next_stop]
		var pt: Vector3 = game.city.stop_pos[game.next_stop]
		dest = Vector2(pt.x,pt.z)
	distance = ""
	bearing = 0
	if dest != Vector2.INF:
		distance = game._fmt_dist(p.distance_to(dest))
		var d := (dest-p).rotated(bus.rotation.y)
		bearing = roundi(rad_to_deg(atan2(d.x,-d.y)))
	var state := [kmh,gear,charge,boost,sweet,brake,health,riders,title,target,distance,street,bearing,top,tank,tank_km]
	if state != previous:
		previous = state
		queue_redraw()
		get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE


func _text(s: String, x: float, baseline: float, width: float, px: int, c: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var f := ThemeDB.fallback_font
	while px > 23 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > width:
		px -= 2
	draw_string(f,Vector2(x,baseline),s,align,width,px,c)


func _dial(x: float, val: float, col: Color, label: String, reading: String) -> void:
	var center := Vector2(x,152)
	var start := PI*0.76
	var end := PI*2.24
	var a := lerpf(start,end,clampf(val,0,1))
	draw_circle(center,121,Color("162431"))
	draw_arc(center,117,start,end,64,Color("395060"),10,true)
	if val > 0.0:
		draw_arc(center,117,start,a,64,col,11,true)
	for i in range(25):
		var d := Vector2.RIGHT.rotated(lerpf(start,end,i/24.0))
		draw_line(center+d*106,center+d*(86 if i%4 == 0 else 96),WHITE if i%4 == 0 else SUB,3.8,true)
	var needle := Vector2.RIGHT.rotated(a)
	draw_line(center+needle*48,center+needle*105,ORANGE,6,true)
	_text(reading,x-89,166,178,49,WHITE)
	_text(label,x-94,260,188,30,col)


func _draw() -> void:
	draw_rect(Rect2(0,0,SIZE.x,SIZE.y),Color("0a141f"))
	if pkw:
		# Im Pkw liegt der obere Kranz deutlich tiefer. Alle Ziffern in
		# der freien Zeile zwischen Kranz und Lenkradnabe gruppieren.
		var charge_color := ORANGE if sweet else BLUE
		_text(gear,128,176,112,79,RED if gear == "R" else accent)
		_text(str(kmh),244,187,232,115,WHITE)
		_text("km/h",272,225,176,34,SUB)
		_text(str(charge)+"%",466,160,169,56,WHITE)
		_text("BOOST" if boost else "NITRO",465,202,170,34,charge_color)
		for j in range(20):
			var x := 122+24*j
			draw_rect(Rect2(x,65,20,10),accent if kmh > j*top/20.0 else Color("273e50"))
			draw_rect(Rect2(x,244,20,9),charge_color if charge > j*5 else Color("273e50"))
		if brake:
			_text("STOP",118,218,132,34,RED)
	else:
		_dial(145,kmh/top,accent,"km/h",str(kmh))
		_dial(575,charge/100.0,ORANGE if sweet else BLUE,"BOOST" if boost else "NITRO",str(charge)+"%")
		draw_rect(Rect2(272,14,176,6),accent)
		_text(gear,312,77,96,55,RED if gear == "R" else accent)
		_text(str(kmh),258,181,204,117,WHITE)
		_text("km/h",280,220,160,32,SUB)
		_text("BREMSE" if brake else ("TURBO" if sweet else str(health)+" %"),278,291,164,32,RED if brake else (ORANGE if sweet else SUB))
	# Zweiter Bildschirm rechts. Der Pfeil zeigt direkt zum Ziel, wie die Minikarte.
	draw_rect(Rect2(724,0,556,320),Color("102331"))
	draw_rect(Rect2(742,20,7,48),accent)
	_text(title,767,59,291,40,accent,HORIZONTAL_ALIGNMENT_LEFT)
	_text(distance,1050,59,203,42,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(747,83),Vector2(1256,83),Color("426071"),3)
	if not distance.is_empty():
		var a := deg_to_rad(bearing)
		var path := PackedVector2Array()
		for v in [Vector2(0,-52),Vector2(39,44),Vector2(0,24),Vector2(-39,44)]:
			path.append(Vector2(797,158)+v.rotated(a))
		draw_colored_polygon(path,accent)
	var first := target.get_slice(" (",0)
	var second := target.substr(first.length()).strip_edges()
	if second.is_empty() and first.length() > 15:
		var cut := first.rfind(" ",16)
		if cut < 1:
			cut = first.find("-",7)
		if cut > 0:
			second = first.substr(cut+1)
			first = first.left(cut+1)
	_text(first,862,157 if second else 178,390,48,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	if second:
		_text(second,862,207,390,40,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(724,239,556,81),Color("192f41"))
	_text(street if street else "Dresden",748,293,331,33,SUB,HORIZONTAL_ALIGNMENT_LEFT)
	var status := "%d km" % tank_km if pkw else "%d Pers." % riders
	_text(status,1086,294,164,36,accent,HORIZONTAL_ALIGNMENT_RIGHT)
	# Tank oder Akku als Balken unten
	draw_rect(Rect2(724,308,556,12),Color("273e50"))
	draw_rect(Rect2(724,308,556*tank,12),RED if tank < 0.15 else (Color("4fe08a") if strom else ORANGE))
