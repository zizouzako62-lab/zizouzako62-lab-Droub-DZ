extends RefCounted

# Coordinates are east and south in metres. Heading zero faces north.
var nodes = [Vector2.ZERO,Vector2(0,-380),Vector2(0,-800),Vector2(0,-1200),
	Vector2(0,-1500),Vector2(85,-1720),Vector2(300,-1900),Vector2(580,-1900),
	Vector2(800,-1760),Vector2(890,-1510),Vector2(890,-1200),Vector2(460,-1200),
	Vector2(890,-700),Vector2(820,-300),Vector2(580,-80),Vector2(230,-80),Vector2(0,-80)]
var paths = [[0,16,1,2,3,4,5,6,7,8,9,10,11,3],[10,12,13,14,15,16]]
var roads = []
var graph = AStar2D.new()
var events = [{"title":"Houma Sprint","ar":"سباق الحومة","route":[3,4,5,6,7,8,9,10],"cash":1200,"ai":3}]
var p = Vector2.ZERO
var yaw = 0.0
var speed = 0.0
var steer = 0.0
var slip = 0.0
var engine = false
var crank = 0.0
var lights = 0
var rpm = 0.0
var gear = 1
var boost = 1.0
var turbo = 0.0
var braking = false
var clock = 18*60.0+12
var weather = 0
var wet = 0.0
var car = "F01"
var tune = {}
var credits = 0
var rep = 0
var best = {}
var target = 3
var race = -1
var gate = 1
var countdown = 0.0
var elapsed = 0.0
var bots = []
var result = ""
var gps = []
var distance = 0.0
var wrong = false
var near = {}
var manual = false
var tc = true
var abs_on = true
var stats = {"power":6.6,"grip":1.0,"top":49.0}
var away=Vector2.ZERO
var views = []
var found = false
var repairs = []
var revealed = false
var flashes = -10.0
var parked_id = ""
var plate = 10
var color_index = 0
var last_race=-1
var drift = 0.0
var branch = ""
var viewpoints = {6:"Cedar Pass",18:"Tikjda",22:"Tilesdit"}
const LOCAL_EVENTS = 12
const LOCAL_NODES = 51
const TT = [3, 9]
var ghost = preload("res://game/personal_best.gd").new()
var last_result = false
const AUTO = "user://droub012.save"
var slot = AUTO
var job=-1
var last_job=-1
var previous_target=3
var onboard=false
var job_time=0.0
var cargo=100.0
var mileage=0.0
var jobs_done=0
var smooth=false
var stored_sky=[]
var rate=20.0
var intensity=1.0
var visibility=1.0
var transition=20.0
var wind=.25
var automatic=true
var damage={}
var cosmetic=false
var owned_cars=[]
var tyres={}
var traffic=[]
var impact_cooldown=0.0
var save_error=false
const PICKUP=[47,1,3,33]
const DROP=[48,15,22,26]
const FARES=[760,1120,2300,1580]
const BARRIER=Vector2(-105,-210)
const JOBS=["الخبز يبرد!","طاكسي الحومة","حمولة للسد","خضرة للسوق"]


func _init():
	nodes.append_array([Vector2(550,-2150),Vector2(640,-2450),Vector2(850,-2660),Vector2(1130,-2630),Vector2(1340,-2400),Vector2(1430,-2100),Vector2(1110,-2890),Vector2(1420,-2820),Vector2(1510,-2580)])
	paths.append_array([[7,17,18,19,20,21,22,8],[19,23,24,25,21]])
	# City loop and rural connectors. Each gate is an actual graph vertex.
	nodes.append_array([Vector2(-400,-380),Vector2(-740,-720),Vector2(-750,-1200),Vector2(-490,-1510),Vector2(-160,-1530),Vector2(-460,-80),Vector2(-910,200),Vector2(-900,680),Vector2(-490,790),Vector2(-150,575),Vector2(0,280)])
	paths.append_array([[1,26,27,28,29,30,4],[3,28],[26,31,32,33,34,35,36,15],[31,16]])
	events.append_array([
		{"title":"Workshop Circuit","ar":"حلبة الورشة","route":[11,3,4,5,6,7,8,9,10,11,3,4,5,6,7,8,9,10,11],"cash":2100,"ai":3},
		{"title":"Tikjda Climb","ar":"طلعة تيكجدة","route":[7,17,18,19,23,24],"cash":1750,"ai":2},
		{"title":"Tilesdit TT","ar":"سد تلسديت","route":[22,8,9,10,12],"cash":1650,"ai":0},
		{"title":"Gravel Rally","ar":"رالي التراب","route":[12,13,14,15,16],"cash":1600,"ai":2},
		{"title":"Drift • 20 pts","ar":"تحدي الانزلاق","route":[28,29,30,4,3,28],"cash":1850,"ai":0},
		{"title":"Night Duel","ar":"تحدي الليل","route":[26,31,32,33,34,35,36],"cash":2400,"ai":1},
		{"title":"Beat the Sunrise","ar":"سبق الشروق","route":[18,19,20,21,22],"cash":3000,"ai":0}
	])
	# The causeway and the ridge loop are connected to the original lake and rally gates.
	nodes.append_array([Vector2(1530,-2180), Vector2(1750,-2180), Vector2(1970,-2180),
		Vector2(2190,-2180), Vector2(2400,-1870), Vector2(2250,-1470),
		Vector2(1920,-1040), Vector2(1500,-700), Vector2(2880,-1580), Vector2(2530,-870)])
	paths.append_array([[22,37,38,39,40,41,42,43,44,12],[41,45,46,44]])
	events.append_array([
		{"title":"Dam Rush","ar":"سباق السد","route":[37,38,39,40,41,42,43,44,12],"cash":2200,"ai":3},
		{"title":"Westbound TT","ar":"ضد الساعة","route":[44,43,42,41,40,39,38,37,22],"cash":1900,"ai":0},
		{"title":"Wind Farm","ar":"حلبة الرياح","route":[41,45,46,44,43,42,41],"cash":2600,"ai":2},
		{"title":"Bouira Tour","ar":"دورة البويرة","route":[40,39,38,37,22,8,9,10,11,3,4,5,6,7,17,18,19,20,21,22,37,38,39,40],"cash":4500,"ai":3}
	])
	# Keep original node IDs intact, then add the bakery, family home and bypasses.
	nodes.append_array([Vector2(0,-155),Vector2(-210,-265),Vector2(0,-265),Vector2(-210,-380)])
	paths[0].insert(2,47)
	paths[0].insert(3,49)
	paths[4].insert(1,50)
	paths.append_array([[47,48,49],[48,50]])
	build_graph()

func build_graph():
	graph.clear()
	roads.clear()
	for i in nodes.size():
		graph.add_point(i,nodes[i])
	for path in paths:
		for i in range(1,path.size()):
			var a = path[i-1]
			var b = path[i]
			if [a,b]!=[47,48]: graph.connect_points(a,b)
			roads.append([a,b])
	locate()

func fwd():
	return Vector2(sin(yaw),-cos(yaw))

func locate():
	var dist = INF
	for r in roads:
		var q = Geometry2D.get_closest_point_to_segment(p,nodes[r[0]],nodes[r[1]])
		var d = q.distance_to(p)
		if d < dist:
			near = {"q":q,"r":r,"d":d}
			dist = d
	var shortest = INF
	var bypass=smooth and job==0 and onboard and near.r!=[48,49]
	if bypass: graph.disconnect_points(48,49)
	for start in near.r:
		if near.r==[47,48] and (start==48)!=(p.x<BARRIER.x): continue
		var line = [p,near.q]
		line.append_array(graph.get_point_path(start,target))
		var length = 0.0
		for j in range(1,line.size()):
			length += line[j].distance_to(line[j-1])
		if length < shortest:
			shortest = length
			gps = line
	distance = shortest
	if bypass: graph.connect_points(48,49)

func ignition():
	if engine or crank>0:
		engine = false
		crank = 0
	else:
		crank = 0.62

func site():
	if job<0 and race<0 and abs(speed)*3.6<5:
		for i in events.size():
			if nodes[events[i].route[0]].distance_to(p)<13:
				return i
	return -1

func night():
	return clock>=1140 or clock<360

func flash(now):
	if job<0 and race<0 and night() and absf(speed)<1.39 and p.distance_to(nodes[1])<18:
		if now-flashes<1.3:
			revealed=true
			target=26
			result="Two Flashes    /    Night Duel marked on GPS"
			save_game()
		flashes=now

func explore():
	if race>=0: return
	for i in viewpoints:
		if not views.has(i) and p.distance_to(nodes[i])<15:
			views.append(i)
			rep+=25
			credits+=250
			if result=="": result=viewpoints[i]+"   /   +250 DZD"
			save_game()
	if not found and p.distance_to(nodes[14])<15:
		found=true
		result="Zman 72    /    Finish three different events to restore"
		save_game()

func enter():
	var id = site()
	if id<0 or not engine: return
	if id==6 and not revealed:
		result="Locked   /   Double flash at Café 10 after dark"
		return
	stored_sky=[clock,weather,wet,automatic,rate]
	last_job=-1
	automatic=false
	if id in TT:
		clock=720.0
		weather=0
		wet=0.0
		rate=0.0
	if id==6 and not night(): clock=1200
	if id==7:
		clock=300
		events[7].route=[18,19,20,21,22]
	branch=""
	drift=0
	last_result=false
	last_race=id
	race = id
	var e = events[id]
	gate = 1
	elapsed = 0
	countdown = 3
	result = ""
	recover()
	p -= fwd()*3.0
	p += fwd().orthogonal()*1.8
	if race in TT: ghost.start(race, p, yaw)
	for j in e.ai:
		bots.append({"p":nodes[e.route[0]]-fwd()*(3+6*((j+1)/2))+fwd().orthogonal()*(-1.8 if j%2==0 else 1.8),"v":0.0,"i":1,"dir":fwd(),"finish":0.0})

func retry():
	if job>=0 or (last_job>=0 and last_result):
		var again=last_job
		cancel_job()
		take_job(again)
		return
	if last_race<0 or not engine or (race<0 and (not last_result or result=="")): return
	var start=events[last_race].route[0]
	if race<0 and p.distance_to(nodes[events[last_race].route.back()])>24: return
	abort()
	speed=0
	p=nodes[start]
	locate()
	enter()

func abort():
	if not stored_sky.is_empty():
		clock=stored_sky[0]
		weather=stored_sky[1]
		wet=stored_sky[2]
		automatic=stored_sky[3]
		rate=stored_sky[4]
		stored_sky=[]
	last_result = false
	race = -1
	bots.clear()
	wrong = false
	countdown = 0
	result = ""

func recover():
	if job>=0 and onboard: cargo=maxf(0,cargo-12)
	if wear()>=95: damage[car]=80.0
	if race in TT and countdown <= 0: ghost.cut = true
	speed = 0
	slip = 0
	steer = 0
	var dir
	if race>=0:
		var path = events[race].route
		p = nodes[path[gate-1]]
		dir = p.direction_to(nodes[path[gate]])
	else:
		locate()
		p = near.q
		if near.r==[47,48]:
			p=nodes[47 if p.x>BARRIER.x else 48]
			near.r=[47,49] if p.x==0 else [48,50]
		dir = nodes[near.r[0]].direction_to(nodes[near.r[1]])
		if dir.dot(fwd())<0: dir = -dir
	yaw = dir.angle()+PI/2

func crossed(a,b,o,dir):
	var before = (a-o).dot(dir)
	var after = (b-o).dot(dir)
	if before>=0 or after<0: return false
	return a.lerp(b,-before/(after-before)).distance_to(o)<=11.5

func position_in_race():
	var rank = 1
	if race>=0:
		var goal = nodes[events[race].route[gate]]
		for b in bots:
			if b.i>gate or (b.i==gate and b.p.distance_to(goal)<p.distance_to(goal)): rank+=1
	return rank

func tick_race(dt,old):
	if race<0 or countdown>0: return
	elapsed += dt
	if race in TT: ghost.sample(elapsed,p,yaw)
	var e = events[race]
	var path = e.route
	for j in bots.size():
		var b = bots[j]
		if b.finish: continue
		var end = nodes[path[b.i]]
		var along = nodes[path[b.i-1]].direction_to(end)
		var prev = b.p
		var cap = (21+j*2.7)*(1-wet*0.17)*(0.76 if path[b.i-1] in [12,13,14] else 1.0)
		if b.i+1<path.size() and prev.distance_to(end)<35+j*4:
			cap *= 0.55+0.45*maxf(0,along.dot(end.direction_to(nodes[path[b.i+1]])))
		b.v = move_toward(b.v,cap,(4+j*0.35 if b.v<cap else 8)*dt)
		b.dir = prev.direction_to(end+along.orthogonal()*(j-1)*2.6+along*1.2)
		b.p += b.dir*b.v*dt
		if crossed(prev,b.p,end,along):
			b.i+=1
			if b.i==path.size(): b.finish=elapsed
	if race==5: drift+=abs(slip)*abs(speed)*dt
	if race==7 and gate==2 and branch=="":
		for opt in [20,23]:
			if crossed(old,p,nodes[opt],nodes[19].direction_to(nodes[opt])):
				branch="Forest" if opt==20 else "Tunnel"
				if opt==23: e.route=[18,19,23,24,25,21,22]
				gate+=1
				return
		return
	var goal = nodes[path[gate]]
	var dir = nodes[path[gate-1]].direction_to(goal)
	wrong = speed>2 and fwd().dot(p.direction_to(goal))< -0.25
	if crossed(old,p,goal,dir):
		if race in TT: ghost.split(elapsed)
		if gate+1<path.size():
			gate+=1
		else:
			if (race==7 and (elapsed>=180 or branch=="")) or (race==5 and drift<20):
				abort()
				last_result=true
				result="Challenge missed   /   T to retry"
				return
			if found and not repairs.has(race): repairs.append(race)
			var rank = position_in_race()
			var prize = int(e.cash/rank)
			var championship = race<8 and not best.has(str(race)) and range(8).all(func(i): return i==race or best.has(str(i)))
			var lake_cup = race in range(8,12) and not best.has(str(race)) and range(8,12).all(func(i): return i==race or best.has(str(i)))
			var recorded = race in TT and ghost.finish(elapsed, p, yaw, car)
			if championship: prize+=5000
			if lake_cup: prize+=3500
			credits += prize
			rep += 100/rank
			best[str(race)] = minf(best.get(str(race),INF),elapsed)
			abort()
			result = "%s   /   #%d     %.2f s     +%d DZD" % [e.title,rank,elapsed,prize]
			last_result=true
			if recorded: result+="   •   Ghost saved"
			if lake_cup: result="LAKE CUP   /   +%d DZD"%prize
			if championship: result="BOUIRA CHAMPION   /   +%d DZD"%prize
			save_game()

func step(dt,gas,turn,hand,nitro):
	if crank>0:
		crank = maxf(0,crank-dt)
		if crank==0:
			engine = true
			rpm = 2000
	if countdown>0:
		countdown = maxf(0,countdown-dt)
		return
	clock = fmod(clock+rate*dt/60.0,1440)
	impact_cooldown=maxf(0,impact_cooldown-dt)
	if race<0 and wear()>=95 and not cosmetic: engine=false
	wet=move_toward(wet,intensity if weather in [2,3,4] else 0.0,dt/maxf(.01,transition)*(1.0 if weather in [2,3,4] else .24))
	var old = p
	var v = absf(speed)
	var drive_type=stats.get("drive","FWD")
	var grip = stats.grip*(1-0.36*wet)*(0.64 if near.r[0] in [12,13,14] else 0.58 if near.d>8 else 1.0)
	if weather==7: grip*=.81 if tyres.get(car,0)==2 else .57
	if near.r==[48,49]: grip*=.8
	if (near.r==[48,49] or near.r[0] in [12,13,14]) and tyres.get(car,0)==1: grip*=1.22
	steer = move_toward(steer,turn,dt*(4.6 if turn==0 else 2.75))
	braking = gas*speed<0
	if drive_type=="AWD" and near.r[0] in [12,13,14]: grip*=1.22
	var active = engine and nitro and boost>0 and gas>0 and race<0
	boost = clampf(boost+dt*(-0.33 if active else 0.07),0,1)
	turbo = move_toward(turbo,clampf(rpm/4800,0,1) if engine and gas>0 else 0.0,dt*1.4)
	if braking or hand:
		speed = move_toward(speed,0,dt*(6.3 if hand else 10.5 if abs_on else 9.1)*grip)
	elif engine and gas!=0:
		var ratio = maxf(0,1-v/(stats.top if gas>0 else 10))
		var power = stats.power*(1+0.13*turbo)*(1.65 if active else 1.0)
		if onboard: power*=.74 if job==2 else .95
		if race<0 and not cosmetic: power*=1.0-.004*wear()
		if manual: power *= clampf(1-absf(gear-(1+v/10))*0.4,0.12,1)
		speed += dt*gas*minf(power*sqrt(ratio),9*grip)
	speed = move_toward(speed,0,dt*(0.42+v*v*0.00048+(3 if near.d>8 else 0)))
	if not manual: gear = clampi(1+int(v/10),1,6)
	var rev = 840+v*520*stats.get("rpm_ratio",1.0)/(1+(gear-1)*0.75)
	rpm = move_toward(rpm,clampf(6300 if hand and gas>0 else rev,820,7350) if engine else 360 if crank else 0,dt*5100)
	var spin = steer*clampf(speed/6,-1,1)*(1.95/(1+v*0.044))*grip
	spin*=2.43/stats.get("wheelbase",2.43)
	yaw += spin*dt*(1.5 if hand else 1.0)
	slip = lerpf(slip,spin*(0.52 if hand else 0.08 if tc else 0.22)*(1.23 if drive_type=="RWD" else 1.0),minf(1,dt*6))
	p += fwd().rotated(-slip)*speed*dt
	locate()
	if race<0:
		var barrier=absf(p.x+105)<9 and absf(p.y+210)<7
		var wall=p.y> -8.0 and (absf(p.x)>3.7 or p.y>6.1) and old.length()<10.0
		var collision=barrier or wall
		for vehicle in traffic:
			if p.distance_squared_to(vehicle)<10 and old.distance_squared_to(vehicle)>p.distance_squared_to(vehicle):
				collision=true
				break
		if collision:
			p=old
			crash(absf(speed))
			speed*=-.1
			locate()
	if race>=0 and near.d>11:
		p=old
		speed*=-.18
		locate()
	elif race<0 and near.d>10.4:
		var normal=p.direction_to(near.q)
		p=near.q-normal*10.39
		crash(absf(fwd().dot(normal)*speed))
		speed*=.65
		locate()
	if onboard:
		job_time+=dt
		mileage+=old.distance_to(p)
		var shock=maxf(0,absf(spin*speed)-6)*.7+(2 if braking and v>10 else 0)
		if near.r==[48,49]: shock+=maxf(0,v-7)*.35
		cargo=maxf(0,cargo-shock*dt)
		if cargo<=0 or job_time>=240: settle(false)
	var free_drive=race<0
	tick_race(dt,old)
	if free_drive and job<0 and not last_result: explore()

func wear():
	return float(damage.get(car,0.0))

func crash(force):
	if force<1 or impact_cooldown>0: return
	impact_cooldown=.55
	damage[car]=minf(100,wear()+minf(98,force*force*.082))
	if onboard: cargo=maxf(0,cargo-force*2.5)
	if wear()>=95 and not cosmetic: engine=false
	save_game()

func repair_cost():
	return ceili(wear()*3.65)

func repair():
	if credits<repair_cost() or absf(speed)>1.39 or minf(p.length(),p.distance_to(nodes[3]))>15: return false
	credits-=repair_cost()
	damage[car]=0.0
	save_game()
	return true

func take_job(id):
	if race>=0 or job>=0 or id<0 or id>=JOBS.size(): return false
	if id==2 and car not in ["F05","F10"]: return false
	job=id
	last_job=id
	last_race=-1
	last_result=false
	previous_target=target
	target=PICKUP[id]
	onboard=false
	job_time=0.0
	cargo=100.0
	mileage=0.0
	result=""
	locate()
	return true

func cancel_job():
	if job<0: return
	job=-1
	onboard=false
	target=previous_target
	result=""
	last_result=false
	locate()

func interact_job():
	if job<0 or not engine or absf(speed)*3.6>=5 or p.distance_to(nodes[target])>13: return
	if onboard:
		settle(true)
	else:
		onboard=true
		target=DROP[job]
		locate()

func settle(success):
	if not onboard or job<0: return
	var gross=int(FARES[job]*(.35+.45*cargo/100.0+.2*clampf(1-(job_time-60)/120,0,1))) if success else 0
	var fuel=mini(gross,int(12+mileage*(.084 if job==2 else .055)))
	cancel_job()
	if success:
		credits+=gross-fuel
		jobs_done+=1
		rep+=int(cargo*.25)
		result="%.0f s    •    %d%%    /    %d DZD  −  %d fuel  =  +%d DZD"%[job_time,cargo,gross,fuel,gross-fuel]
	else: result="فات الوقت ولا تضرّرت الحمولة"
	last_result=true
	save_game()

func save_game(destination=""):
	var path=destination if destination!="" else slot
	var state = {"format":3,"damage":damage,"cosmetic":cosmetic,"owned_cars":owned_cars,"tyres":tyres,"jobs_done":jobs_done,"rate":rate,"intensity":intensity,"visibility":visibility,"wind":wind,"transition":transition,"automatic":automatic,"smooth":smooth,"ghosts":ghost.records, "target":target if job<0 else previous_target,"away":away,"x":p.x,"z":p.y,"yaw":yaw,"car":car,"credits":credits,"rep":rep,"clock":clock,"weather":weather,"wet":wet,"best":best,"tune":tune,"views":views,"revealed":revealed,"repairs":repairs,"found":found,"parked_id":parked_id,"color_index":color_index,"plate":plate}
	save_error=true
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	if not f: return false
	f.store_var(state)
	f.flush()
	var err=f.get_error()
	f.close()
	if err!=OK: return false
	var dir=DirAccess.open("user://")
	if FileAccess.file_exists(path):
		var check=FileAccess.open(path,FileAccess.READ)
		var ok=false
		if check and check.get_length()>=4 and check.get_length()<8000000:
			var old=check.get_var()
			ok=old is Dictionary and old.has_all(["car","x","z"])
		check=null
		if ok and dir.copy(path,path+".bak")!=OK: return false
	save_error=dir.rename(path+".new",path)!=OK
	return not save_error

func restore(source=""):
	var path=source if source!="" else slot
	var candidates=[path,path+".bak"]
	if path==AUTO and not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):
		candidates.append_array(["user://bouira.save","user://bouira.save.bak"])
	for name in candidates:
		if not FileAccess.file_exists(name): continue
		var f = FileAccess.open(name,FileAccess.READ)
		if not f or f.get_length() < 4 or f.get_length()>8000000: continue
		var s = f.get_var()
		if not s is Dictionary or not s.has_all(["car","x","z"]): continue
		if not s.car is String or not (s.x is float or s.x is int) or not (s.z is float or s.z is int): continue
		if not Vector2(s.x,s.z).is_finite(): continue
		p = Vector2(s.x,s.z)
		for k in ["damage","cosmetic","owned_cars","tyres","jobs_done","rate","intensity","visibility","wind","transition","automatic","smooth","target","away","yaw","car","credits","rep","clock","weather","wet","best","tune","views","revealed","repairs","found","parked_id","color_index","plate"]:
			if not s.has(k): continue
			if typeof(s[k]) == typeof(get(k)): set(k,s[k])
			elif get(k) is float and s[k] is int: set(k,float(s[k]))
		# Old debug atlas events started at 8. Leave those records separate from the cup.
		if s.get("format",1) == 1:
			var migrated={}
			for k in best:
				var idx=int(k)
				migrated[str(idx+4 if idx>=8 else idx)]=best[k]
			best=migrated
			for i in repairs.size():
				if repairs[i]>=8: repairs[i]+=4
			if target>=37: target=3
		ghost.restore(s.get("ghosts",{}))
		weather=clampi(weather,0,8)
		color_index=clampi(color_index,0,3)
		if not graph.has_point(target): target=3
		locate()
		return true
	return false
