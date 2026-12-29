extends SceneTree
const Drive=preload("res://game/drive.gd")

func travel(d,path):
	for id in path:
		var reached=false
		for frame in 7200:
			var diff=d.nodes[id]-d.p
			var last=id==path.back()
			if (last and diff.length()<9 and absf(d.speed)<1.3) or (not last and diff.length()<7):
				reached=true
				break
			var angle=d.fwd().angle_to(diff)
			var cap=clampf((diff.length()-(4 if last else 0))*.46,0 if last else 4,16)
			if absf(angle)>.34: cap=minf(cap,5)
			if id==48 and not d.smooth: cap=minf(cap,11)
			var gas=1 if d.speed<cap-.1 else -1 if d.speed>cap+.1 else 0
			d.step(1./60,gas,clampf(angle*2,-1,1),false,false)
		assert(reached,"Could not reach node "+str(id)+" from "+str(d.p))
		if not reached: return false
	return true

func _init():
	for smooth in [false,true]:
		var d=Drive.new()
		d.slot="user://trip.save"
		d.smooth=smooth
		d.engine=true
		d.credits=400
		assert(d.take_job(0))
		assert(travel(d,[16,47]))
		d.interact_job()
		assert(d.onboard and d.target==48)
		assert(d.nodes[49] in d.gps)
		assert((d.nodes[50] in d.gps)==smooth)
		assert(travel(d,[49,1,50,48] if smooth else [49,48]))
		d.interact_job()
		var earned=d.credits-400
		assert(earned>0 and d.job<0 and d.jobs_done==1)
		d.interact_job()
		d.settle(true)
		assert(d.credits==400+earned)
		var copy=Drive.new()
		copy.slot=d.slot
		assert(copy.restore() and copy.credits==d.credits and copy.jobs_done==1)
		print("Bread ", "smooth" if smooth else "rough","  ",d.mileage,"m, ",d.job_time,"s, ",d.cargo,"%   ",earned," DZD net")
		d.retry()
		assert(d.job==0 and not d.onboard and d.target==47)
		d.cancel_job()
		assert(d.job<0 and d.take_job(1))
		d.p=d.nodes[1]
		d.interact_job()
		d.job_time=240
		d.step(.016,0,0,false,false)
		assert(d.job<0 and d.credits==400+earned)
		assert(not d.take_job(2))
		d.car="F05"
		assert(d.take_job(2))
		d.cancel_job()
		assert(d.take_job(3))
		d.cancel_job()
		d.p=Vector2.ZERO
		d.crash(40)
		assert(d.wear()>=95)
		d.recover()
		assert(d.wear()<95 and d.repair())
		d.tune["F05"]=2
		assert(d.save_game())
		var stream=FileAccess.open(d.slot,FileAccess.WRITE)
		stream.store_8(3)
		stream.close()
		assert(copy.restore() and copy.credits==d.credits and copy.wear()==0)
		d.clock=1439.9
		d.step(1,0,0,false,false)
		assert(d.clock<1)
	print("PASS both bread routes, settlement, cancel, retry, timeout, cargo gate, impact, repair, previous save, midnight")
	quit()
