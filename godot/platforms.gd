extends RefCounted
## Lokale, rein visuelle Warteschlangen. Geld, Sitze und Fahrgäste bestimmt main.gd.
const Veh = preload("res://vehicles.gd")
const Terrain = preload("res://terrain.gd")
const MAX_PEOPLE := 24
const SLOT := [Vector2(0.52,0.84),Vector2(2.36,0.96),Vector2(-1.07,0.14),Vector2(1.43,0.19),Vector2(3.88,0.08)]
var people: Array = []
var seats: Array = []
var previous := Vector2.INF
var limit := -1
var clock := 0.0
var served := {}   # Halt -> [Zeit, Eingestiegene]
var rain := false


func depart(city, xy: Vector2, count: int) -> void:
	if count <= 0:
		return
	var nearest := -1
	var dist := 40.0 * 40.0
	for i in range(city.stop_pos.size()):
		var p: Vector3 = city.stop_pos[i]
		var d := xy.distance_squared_to(Vector2(p.x,p.z))
		if d < dist:
			dist = d
			nearest = i
	if nearest >= 0:
		served[nearest] = [clock, count]


func update(dt: float, city, center: Vector3, budget: int, wet: bool) -> void:
	clock += dt
	rain = wet
	if city.streets:
		seats = city.streets.seats
	var p := Vector2(center.x, center.z)
	if limit == budget and previous.distance_squared_to(p) < 225.0:
		return
	previous = p
	limit = budget
	people.clear()
	if limit == 0:
		return
	var rng := RandomNumberGenerator.new()
	var nearby: Array = []
	for i in range(city.stop_pos.size()):
		var sq := center.distance_squared_to(city.stop_pos[i])
		if sq < 130.0*130.0:
			nearby.append([sq,i])
	nearby.sort_custom(func(a,b): return a[0] < b[0])
	for pair in nearby:
		var id: int = pair[1]
		var b := Basis(Vector3.UP, city.stop_yaw[id])
		var covered: bool = int(city.data["stops"][id][3]) == 1 or hash(str(city.stop_names[id])) % 3 == 0
		rng.seed = 8273 * id + 731
		var amount := rng.randi_range(2, 5) if covered else rng.randi_range(1, 3)
		for j in range(amount):
			if people.size() >= limit:
				return
			var offset: Vector2 = SLOT[j]
			var loc: Vector3 = city.stop_pos[id] + b*Vector3(offset.x,0,offset.y)
			loc.y = Terrain.at(loc.x,loc.z) + 0.15
			var facing := b * Basis(Vector3.UP, rng.randf_range(-0.49,0.49))
			var xf := Transform3D(facing, loc).scaled_local(Vector3.ONE*rng.randf_range(0.87,1.04))
			people.append([id,j,xf,Veh.outfit(rng),covered and j < 2,rng.randf()*TAU])


func draw(view: Veh, index: int, umbrellas: int) -> Vector2i:
	var initial := index
	for pd in people:
		var xf: Transform3D = pd[2]
		var event = served.get(pd[0])
		if event != null:
			var elapsed: float = clock - event[0]
			if elapsed > 50.0:
				served.erase(pd[0])
			elif pd[1] < event[1]:
				var progress := clampf((elapsed - 0.15*pd[1])*1.35,0,1)
				if progress >= 1.0:
					continue
				xf = xf.translated_local(Vector3.FORWARD*(0.78*progress))
		var wave := sin(clock*1.52+pd[5])
		xf = xf.rotated_local(Vector3.UP,0.14*wave)
		view._draw_ped(index,xf,0.05*wave,pd[3])
		if rain and not pd[4]:
			view.draw_umbrella(umbrellas,xf,pd[3][1])
			umbrellas += 1
		index += 1
	# Die Gäste nutzen freie Plätze im selben Instanzpool wie die Wartenden.
	var available := mini(limit - (index - initial), 4 if rain else 12)
	for i in range(mini(available, seats.size())):
		var seat: Array = seats[i]
		var xf: Transform3D = seat[0]
		xf = xf.rotated_local(Vector3.UP,0.12*sin(0.9*clock+seat[2]))
		view.draw_seated(index,xf,seat[1])
		index += 1
	return Vector2i(index, umbrellas)
