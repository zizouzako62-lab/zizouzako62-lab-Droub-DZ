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
var slot = "user://bouira.save"

func _init():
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
			graph.connect_points(a,b)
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
	for start in near.r:
		var line = [p,near.q]
		line.append_array(graph.get_point_path(start,target))
		var length = 0.0
		for j in range(1,line.size()):
			length += line[j].distance_to(line[j-1])
		if length < shortest:
			shortest = length
			gps = line
	distance = shortest

func ignition():
	if engine or crank>0:
		engine = false
		crank = 0
	else:
		crank = 0.62

func site():
	if race<0 and abs(speed)*3.6<5:
		for i in events.size():
			if nodes[events[i].route[0]].distance_to(p)<13:
				return i
	return -1

func enter():
	var id = site()
	if id<0 or not engine: return
	race = id
	var e = events[id]
	gate = 1
	elapsed = 0
	countdown = 3
	result = ""
	recover()
	p -= fwd()*3.0
	p += fwd().orthogonal()*1.8
	for j in e.ai:
		bots.append({"p":nodes[e.route[0]]-fwd()*(3+6*((j+1)/2))+fwd().orthogonal()*(-1.8 if j%2==0 else 1.8),"v":0.0,"i":1,"dir":fwd(),"finish":0.0})

func abort():
	race = -1
	bots.clear()
	wrong = false
	countdown = 0
	result = ""

func recover():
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
	var e = events[race]
	var path = e.route
	for j in bots.size():
		var b = bots[j]
		if b.finish: continue
		var end = nodes[path[b.i]]
		var along = nodes[path[b.i-1]].direction_to(end)
		var prev = b.p
		var cap = (21+j*2.7)*(1-wet*0.17)
		if b.i+1<path.size() and prev.distance_to(end)<35+j*4:
			cap *= 0.55+0.45*maxf(0,along.dot(end.direction_to(nodes[path[b.i+1]])))
		b.v = move_toward(b.v,cap,(4+j*0.35 if b.v<cap else 8)*dt)
		b.dir = prev.direction_to(end+along.orthogonal()*(j-1)*2.6+along*1.2)
		b.p += b.dir*b.v*dt
		if crossed(prev,b.p,end,along):
			b.i+=1
			if b.i==path.size(): b.finish=elapsed
	var goal = nodes[path[gate]]
	var dir = nodes[path[gate-1]].direction_to(goal)
	wrong = speed>2 and fwd().dot(p.direction_to(goal))< -0.25
	if crossed(old,p,goal,dir):
		if gate+1<path.size():
			gate+=1
		else:
			var rank = position_in_race()
			var prize = int(e.cash/rank)
			credits += prize
			rep += 100/rank
			best[str(race)] = minf(best.get(str(race),INF),elapsed)
			abort()
			result = "%s   /   #%d     %.2f s     +%d CR" % [e.title,rank,elapsed,prize]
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
	clock = fmod(clock+dt/3.0,1440)
	wet = move_toward(wet,1.0 if weather in [2,3,4] else 0.0,dt*(0.05 if weather in [2,3,4] else 0.012))
	var old = p
	var v = absf(speed)
	var grip = stats.grip*(1-0.36*wet)*(0.58 if near.d>8 else 1.0)
	steer = move_toward(steer,turn,dt*(4.6 if turn==0 else 2.75))
	braking = gas*speed<0
	var active = engine and nitro and boost>0 and gas>0 and race<0
	boost = clampf(boost+dt*(-0.33 if active else 0.07),0,1)
	turbo = move_toward(turbo,clampf(rpm/4800,0,1) if engine and gas>0 else 0.0,dt*1.4)
	if braking or hand:
		speed = move_toward(speed,0,dt*(6.3 if hand else 10.5 if abs_on else 9.1)*grip)
	elif engine and gas!=0:
		var ratio = maxf(0,1-v/(stats.top if gas>0 else 10))
		var power = stats.power*(1+0.13*turbo)*(1.65 if active else 1.0)
		if manual: power *= clampf(1-absf(gear-(1+v/10))*0.4,0.12,1)
		speed += dt*gas*minf(power*sqrt(ratio),9*grip)
	speed = move_toward(speed,0,dt*(0.42+v*v*0.00048+(3 if near.d>8 else 0)))
	if not manual: gear = clampi(1+int(v/10),1,6)
	var rev = 840+v*520/(1+(gear-1)*0.75)
	rpm = move_toward(rpm,clampf(6300 if hand and gas>0 else rev,820,7350) if engine else 360 if crank else 0,dt*5100)
	var spin = steer*clampf(speed/6,-1,1)*(1.95/(1+v*0.044))*grip
	yaw += spin*dt*(1.5 if hand else 1.0)
	slip = lerpf(slip,spin*(0.52 if hand else 0.08 if tc else 0.22),minf(1,dt*6))
	p += fwd().rotated(-slip)*speed*dt
	locate()
	if near.d>11 or (p.y>2.2 and abs(p.x)<8):
		p = old
		speed *= -0.18
		locate()
	tick_race(dt,old)

func save_game():
	var state = {"x":p.x,"z":p.y,"yaw":yaw,"car":car,"credits":credits,"rep":rep,"clock":clock,"weather":weather,"wet":wet,"best":best,"tune":tune}
	var f = FileAccess.open(slot+".new",FileAccess.WRITE)
	if not f: return
	f.store_var(state)
	f.close()
	var dir = DirAccess.open("user://")
	if dir.file_exists(slot): dir.rename(slot,slot+".bak")
	dir.rename(slot+".new",slot)

func restore():
	for name in [slot,slot+".bak"]:
		if not FileAccess.file_exists(name): continue
		var s = FileAccess.open(name,FileAccess.READ).get_var()
		if s is Dictionary and s.has("car"):
			p = Vector2(s.x,s.z)
			for k in s:
				if k not in ["x","z"]: set(k,s[k])
			locate()
			return
