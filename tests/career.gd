extends SceneTree
const Drive=preload("res://game/drive.gd")
const Catalog=preload("res://game/catalog.gd")
const DT=1.0/60
var cat=Catalog.new()

func braking_distance(wet):
	var d=Drive.new()
	d.speed=30
	d.wet=wet
	d.weather=3 if wet else 0
	while d.speed>0:
		d.step(DT,-1,0,false,false)
	return d.p.length()

func run(id,car,tunnel=false):
	var d=Drive.new()
	d.slot="user://career-test.save"
	d.car=car
	cat.apply(d)
	d.revealed=true
	d.found=true
	d.engine=true
	d.p=d.nodes[d.events[id].route[0]]
	d.locate()
	d.enter()
	assert(d.race==id)
	trigger(d,180)
	assert(d.elapsed<.02)
	var route=d.events[id].route.duplicate()
	if tunnel: route=[18,19,23,24,25,21,22]
	var last=0
	var stuck=0
	for i in 48000:
		if d.race<0: break
		var dest=d.nodes[route[d.gate]]
		var angle=d.fwd().angle_to(d.p.direction_to(dest))
		var target=7 if d.p.distance_to(dest)<54 or abs(angle)>.13 else 30
		var hand=id==5 and d.p.distance_to(dest)>70 and i%240<60
		var turn=clampf(angle*3,-1,1)
		if hand: turn=.46 if i%240<30 else -.46
		d.step(DT,1 if d.speed<target else -1,turn,hand,false)
		stuck=stuck+1 if last==d.gate else 0
		last=d.gate
		if stuck>4200: break
	print(car," ",d.result,"  ",d.branch,"  ",d.p,"  ",d.gate,"  ",d.drift)
	assert(d.credits>=d.events[id].cash/(1+d.events[id].ai) and d.best.has(str(id)) and d.race<0)
	return d

func trigger(d,count):
	for i in count: d.step(DT,0,0,false,false)

func _init():
	var dry=braking_distance(0)
	var wet=braking_distance(1)
	print("Stopping from 108 km/h  dry ",dry,"  wet ",wet)
	assert(wet>dry)
	var d=Drive.new()
	assert(cat.wilayas.size()==69 and cat.cars.size()==50)
	var keys={}
	for row in cat.cars:
		assert(not keys.has(row.id))
		keys[row.id]=true
	for flags in [[],["DZ_MAP_FULL"],["DZ_CARS"],["DZ_MAP_FULL","DZ_CARS"]]:
		cat.owned=flags
		var extra=40 if "DZ_CARS" in flags else 0
		assert(cat.cars.filter(cat.contains).size()==10+extra)
		assert(cat.wilayas.filter(cat.contains).size()==(69 if "DZ_MAP_FULL" in flags else 1))
		assert(range(50).filter(func(i): return cat.available(i,d)).size()==3+extra)
	cat.owned=[]
	d.car="P40"
	d.tune={"P40":2}
	cat.apply(d)
	assert(d.car=="F01" and d.parked_id=="P40")
	cat.owned=["DZ_CARS"]
	cat.apply(d)
	assert(d.car=="P40" and d.tune.P40==2)
	cat.owned=[]
	d.engine=true
	d.slot="user://rules-test.save"
	d.p=d.nodes[3]
	d.speed=15
	d.enter()
	assert(d.race<0)
	d.speed=0
	d.enter()
	d.abort()
	assert(d.bots.is_empty() and d.credits==0)
	d.p=d.nodes[18]
	d.enter()
	trigger(d,100)
	assert(d.clock==300)
	d.countdown=0
	d.p=d.nodes[19]
	d.tick_race(DT,d.nodes[18])
	assert(d.gate==2)
	d.p=d.nodes[22]
	d.tick_race(DT,d.nodes[21])
	assert(d.race==7 and d.gate==2)
	assert(not d.crossed(Vector2(1,0),Vector2(-1,0),Vector2.ZERO,Vector2.RIGHT))
	d.abort()
	for id in d.LOCAL_EVENTS:
		var race=run(id,"F01")
		d.best.merge(race.best)
		if id in d.TT:
			assert(race.ghost.records.has(str(id)))
			var record = race.ghost.records[str(id)]
			assert(record.splits.size()==race.events[id].route.size()-1)
			var saved=Drive.new()
			saved.slot=race.slot
			saved.restore()
			assert(saved.ghost.records.has(str(id)))
			saved.ghost.start(id,saved.p,saved.yaw)
			assert(saved.ghost.pose(0.1)!=null)
			assert(saved.ghost.pose(record.time+1)==null)
	for id in ["F01","F02","F03"]:
		if id!="F01": run(7,id)
		run(7,id,true)
	d.views=[6,18,22]
	d.repairs=[0,1,2]
	assert(range(50).filter(func(i): return cat.available(i,d)).size()==10)
	d.clock=10
	d.weather=4
	d.car="F06"
	d.save_game()
	var other=Drive.new()
	other.slot=d.slot
	other.restore()
	assert(other.clock==10 and other.weather==4 and other.car==d.car and other.tune==d.tune)
	print("PASS career and ownership")
	quit()
