extends SceneTree
const Drive=preload("res://game/drive.gd")
const Slot="user://lake.save"

func _init():
	call_deferred("run")

func run():
	var d=Drive.new()
	d.slot=Slot
	# A save from the previous development atlas must not unlock the Lake Cup.
	var out=FileAccess.open(Slot,FileAccess.WRITE)
	out.store_var({"x":0.0,"z":0.0,"car":"F01","best":{"0":60.0,"8":78.0},"repairs":[8],"credits":800})
	out.close()
	d.restore()
	assert(not d.best.has("8") and d.best["12"]==78.0 and d.repairs==[12])
	assert(d.credits==800 and d.best["0"]==60.0)
	d.engine=true
	for id in [8,9,10,11,8]:
		d.p=d.nodes[d.events[id].route[0]]
		d.locate()
		d.speed=5.0/3.6
		assert(d.site()<0)
		d.speed=0
		d.enter()
		assert(d.race==id)
		d.countdown=0
		d.bots.clear()
		var prize=d.events[id].cash
		var initial=d.credits
		var route=d.events[id].route
		for i in range(1,route.size()):
			d.p=d.nodes[route[i]]
			d.tick_race(.1,d.nodes[route[i-1]])
		assert(d.race<0)
		assert(d.credits==initial+prize+(3500 if id==11 else 0))
		d.tick_race(.1,d.p)
		assert(d.credits==initial+prize+(3500 if id==11 else 0))
	var copy=Drive.new()
	copy.slot=Slot
	copy.restore()
	assert(copy.credits==d.credits and copy.repairs==d.repairs)
	assert(copy.ghost.records.has("9"))
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.ui.close()
	m.d=copy
	m.ui.d=copy
	m.ui.lake_page()
	assert(m.menu=="map" and m.ui.lake and m.ui.cup_count()==4)
	var from=copy.p
	m.ui.choices[4].pressed.emit()
	assert(copy.p==from and copy.target==44 and copy.race<0 and m.menu=="")
	copy.engine=true
	copy.p=copy.nodes[44]
	copy.locate()
	copy.enter()
	copy.countdown=0
	copy.elapsed=.02
	m.update_ghost()
	assert(m.echo_car and m.echo_car.visible)
	copy.ghost.split(.16)
	assert(absf(copy.ghost.delta-.06)<.001)
	copy.recover()
	assert(copy.ghost.cut and not copy.ghost.finish(.5,copy.p,copy.yaw,copy.car))
	copy.abort()
	m.update_ghost()
	assert(not m.echo_car.visible)
	m.photo_mode()
	m.action(KEY_SPACE)
	assert(m.photo and not m.orbit_spin)
	m.action(KEY_ESCAPE)
	assert(not m.photo)
	print("PASS Lake Cup, single payout, legacy saves, map, ghost, photo")
	quit()
