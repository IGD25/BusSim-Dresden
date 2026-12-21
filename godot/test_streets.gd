extends SceneTree
## Durchfahrt ohne Grafikkarte. Erfasst Instanzen und die Arbeit beim Wechsel der Umgebung.
const City = preload("res://city.gd")
const Vehicles = preload("res://vehicles.gd")
const Queue = preload("res://platforms.gd")


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var city := City.new()
	root.add_child(city)
	city.build(2, true)
	var streets := City.Streets.new()
	city.add_child(streets)
	streets.setup(city,2)
	var max_count := 0
	var seen := {}
	var times: Array[int] = []
	for q in [0,1,2,3,4,0]:
		streets.configure(q)
		for i in range(-18,60):
			var p := city.spawn + Vector3(15*i, 0, 3*i)
			var start := Time.get_ticks_usec()
			streets.refresh(p)
			times.append(Time.get_ticks_usec() - start)
			var count := 0
			for k in range(streets.batches.size()):
				var mm: MultiMesh = streets.batches[k]
				assert(mm.visible_instance_count >= 0 and mm.visible_instance_count <= streets.LIMITS[q][k])
				if mm.visible_instance_count:
					seen[k] = true
				count += mm.visible_instance_count
			max_count = maxi(max_count,count)
			streets.refresh(p + Vector3.ONE)
			assert(streets.last == Vector2(p.x, p.z))
		streets.refresh(Vector3(20000,0,20000))
		for mm in streets.batches:
			assert(mm.visible_instance_count == 0)
	times.sort()
	assert(seen.has(streets.SIGNAL) and seen.has(streets.BENCH))
	if FileAccess.file_exists("res://data/streetlife.json"):
		assert(seen.has(1) and seen.has(3) and seen.has(4))
	print("STADT %d Wechsel, Median %d µs, P95 %d µs, max. %d Instanzen, Typen %s" % [times.size(),times[times.size()/2],times[int(times.size()*0.95)],max_count,seen.keys()])
	var view := Vehicles.new()
	root.add_child(view)
	view.setup(300)
	var queue := Queue.new()
	view.platforms = queue
	var stop: Vector3 = city.stop_pos[0]
	queue.update(0.01,city,stop,24,false)
	view.draw_traffic([],[],stop)
	var n := view.torsos.visible_instance_count
	assert(n > 0 and n <= 24 and view.umbrellas.visible_instance_count == 0)
	queue.update(0.01,city,stop,24,true)
	view.draw_traffic([],[],stop)
	assert(view.umbrellas.visible_instance_count <= n)
	queue.depart(city, Vector2(stop.x,stop.z),8)
	queue.update(2.0,city,stop,24,true)
	view.draw_traffic([],[],stop)
	assert(view.torsos.visible_instance_count < n)
	queue.update(51,city,stop,24,false)
	view.draw_traffic([],[],stop)
	assert(view.torsos.visible_instance_count == n)
	queue.update(0.1,city,stop,0,true)
	view.draw_traffic([],[],stop)
	assert(view.torsos.visible_instance_count == 0 and view.umbrellas.visible_instance_count == 0)
	if FileAccess.file_exists("res://data/streetlife.json"):
		city.streets = streets
		streets.configure(1)
		streets.refresh(city.spawn)
		assert(not streets.seats.is_empty())
		queue.update(0.1,city,city.spawn,12,false)
		view.draw_traffic([],[],city.spawn)
		assert(view.torsos.visible_instance_count > 0 and view.torsos.visible_instance_count <= 12)
		for k in range(4):
			var car := Vehicles.car_mesh(k)
			var faces: PackedVector3Array = car.surface_get_arrays(1)[Mesh.ARRAY_NORMAL]
			assert(faces[0].z < 0 and faces[6].z > 0 and faces[12].x < 0 and faces[18].x > 0)
	print("HALT Warten, Abfahrt, Rückkehr und Fußgängerregler OK")
	quit()
