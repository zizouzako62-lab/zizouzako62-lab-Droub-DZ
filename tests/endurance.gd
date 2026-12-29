extends SceneTree
func _init():
	var d=preload("res://game/drive.gd").new()
	d.slot="user://endurance.save"
	d.engine=true
	var itinerary=[16,47,49,1,2,3,4,5,6,7,8,9,10,11]
	var gate=0
	var distance=0.0
	var stopped=0
	for frame in 108000:
		var id=itinerary[gate]
		var delta=d.nodes[id]-d.p
		if delta.length()<(8 if id in [3,10] else 5):
			gate+=1
			if gate==itinerary.size(): gate=5
			id=itinerary[gate]
			delta=d.nodes[id]-d.p
		var angle=d.fwd().angle_to(delta)
		var cap=clampf(delta.length()*.31,5,24)
		if (id in [3,10] and delta.length()<30) or absf(angle)>.25: cap=5
		var gas=1 if d.speed<cap else -1 if d.speed>cap+1 else 0
		var old=d.p
		d.step(1./60,gas,clampf(angle*2.8,-1,1),false,false)
		distance+=d.p.distance_to(old)
		stopped=stopped+1 if absf(d.speed)<.25 else 0
		assert(stopped<300 and d.near.d<=10.41)
		if frame%600==0:
			assert(d.save_game())
			var other=preload("res://game/drive.gd").new()
			other.slot=d.slot
			assert(other.restore() and other.p==d.p and other.damage==d.damage)
	assert(distance>20000)
	print("PASS 1800 simulated seconds, %d m, 180 save checks, no resets"%distance)
	quit()
