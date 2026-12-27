extends SceneTree
const Drive=preload("res://game/drive.gd")
const dt=1.0/60

func drive(d,gas=0,steer=0):
	d.step(dt,gas,steer,false,false)

func _init():
	var d=Drive.new()
	d.slot="user://loop-test.save"
	d.lights=1
	for i in 100: d.step(dt,1,0,false,true)
	assert(d.p==Vector2.ZERO)
	d.ignition()
	for i in 40: drive(d)
	assert(d.engine)
	for i in 5400:
		drive(d,1 if d.distance>d.speed*d.speed/21+6 else -1)
		if d.site()==0: break
		if d.distance<13:
			d.enter()
			assert(d.race<0 or d.site()<0)
	assert(d.site()==0)
	d.enter()
	assert(d.bots.size()==3)
	for i in 7200:
		if d.race<0: break
		var dest=d.nodes[d.events[0].route[d.gate]]
		var angle=d.fwd().angle_to(d.p.direction_to(dest))
		var target=16 if d.p.distance_to(dest)<36 or abs(angle)>.12 else 30
		drive(d,1 if d.speed<target else -1,clampf(angle*3,-1,1))
	print(d.result," at ",d.p," gate ",d.gate)
	assert(d.credits>0 and d.race<0 and d.bots.is_empty())
	var restored=Drive.new()
	restored.slot=d.slot
	restored.restore()
	assert(restored.credits==d.credits and restored.p==d.p and restored.best==d.best)
	d.tick_race(dt,d.p)
	assert(restored.credits==d.credits)
	print("PASS first drive, sprint, reward and reload")
	quit()
