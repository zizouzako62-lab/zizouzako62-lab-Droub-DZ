extends SceneTree
const Catalog=preload("res://game/catalog.gd")
const Drive=preload("res://game/drive.gd")
func _init():
	var cat=Catalog.new()
	var d=Drive.new()
	d.slot="user://restore-test.save"
	d.car="P30"
	d.tune={"P30":3,"F01":1}
	d.best={"0":82.1}
	d.credits=3500
	d.save_game()
	cat.owned=["DZ_CARS"]
	for i in 50:
		d.car=cat.cars[i].id
		if i>=10: assert(cat.available(i,d))
		d.views=[6,18,22]
		d.repairs=[0,1,2]
		d.best={"0":82.1,"1":1,"2":1,"3":1,"4":1}
		cat.apply(d)
		assert(d.stats.id==cat.cars[i].id)
		d.engine=true
		d.speed=0
		for j in 30: d.step(1.0/60,1,0,false,false)
		assert(d.speed>0)
	d.restore()
	assert(d.car=="P30" and d.tune.P30==3)
	cat.owned=[]
	cat.apply(d)
	d.save_game()
	var offline=Drive.new()
	offline.slot=d.slot
	offline.restore()
	assert(offline.car=="F01" and offline.parked_id=="P30")
	cat.owned=["DZ_CARS"]
	cat.apply(offline)
	assert(offline.car=="P30" and offline.credits==3500 and offline.best["0"]==82.1)
	assert(cat.available(49,offline))
	print("PASS vehicle catalog and restored test pack")
	quit()
