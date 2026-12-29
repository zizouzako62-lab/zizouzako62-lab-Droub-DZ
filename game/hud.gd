extends Control
var m
var font
const INK = Color("111923eb")
const MINT = Color("5ceccc")
const GOLD = Color("ffbc5a")
const PAPER = Color("fff5df")

func panel(x,y,w,h,c=INK):
	draw_rect(Rect2(x,y,w,h),c)

func txt(s,x,y,size=18,color=PAPER,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font,Vector2(x,y),str(s),align,w,size,color)

func project(p):
	var d=m.d
	return Vector2(153,578)+(p-d.p).rotated(-d.yaw)*.27

func _draw():
	if not m or m.photo: return
	atmosphere()
	var d=m.d
	var time="%02d:%02d"%[int(d.clock/60),int(d.clock)%60]
	panel(35,30,270,62)
	panel(35,30,5,62,GOLD)
	txt("DROUB   /   DZ",54,56,20)
	txt("v"+m.ui.version,222,55,14,GOLD)
	txt("10    BOUIRA     •     البويرة",54,81,15,MINT)
	panel(982,30,263,45)
	txt(time+"    /    "+m.forecasts[d.weather],994,59,17,PAPER,239,HORIZONTAL_ALIGNMENT_CENTER)
	if m.ui.fps_on and reading!="":
		var size=m.ui.fps_size
		var w=font.get_string_size(reading,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+22
		var x=[35,(1280-w)*.5,1245-w][m.ui.fps_position]
		if m.ui.fps_bg: panel(x,0,w,27)
		txt(reading,x+10,20,size,MINT)
	if m.menu!="": return
	if d.job>=0:
		panel(416,31,448,73)
		txt(d.JOBS[d.job],425,60,20,GOLD,430,1)
		txt("%.0f m    /    %d%%    /    %d s    •    %d DZD"%[d.distance,d.cargo,maxf(0,240-d.job_time),d.credits],425,88,16,MINT,430,1)
	if d.race<0 and d.wear()>0:
		panel(972,510,273,35)
		txt("REPAIR    %d DZD    /    %d%%"%[d.repair_cost(),d.wear()],980,534,15,GOLD,255,1)
	if d.race>=0:
		var e=d.events[d.race]
		panel(424,30,432,71)
		txt("%s    •    %d / %d    •    %.2f s"%[e.title,d.position_in_race(),e.ai+1,d.elapsed],434,58,19,GOLD,412,1)
		var lap="LAP %d / 2     •     "%(1 if d.gate<=9 else 2) if d.race==1 else ""
		txt(lap+"GATE    %d / %d"%[d.gate,e.route.size()-1],434,87,17,MINT,412,1)
		if d.countdown>0 or d.elapsed<.8: txt(str(ceili(d.countdown)) if d.countdown>0 else "GO",465,288,92,PAPER,350,1)
		if d.wrong: txt("WRONG WAY   /   R",465,180,26,GOLD,350,1)
		if d.race in d.TT and d.countdown<=0:
			var info=m.ui.tr2("First clean run","أول محاولة")
			var accent=MINT
			if d.ghost.reference:
				info="PB    %.2f s"%d.ghost.reference.time
				if d.elapsed<d.ghost.show_until:
					info+="     %+.2f s"%d.ghost.delta
					if d.ghost.delta>0: accent=GOLD
			if d.ghost.cut: info=m.ui.tr2("Recovery   /   ghost paused","لن تحفظ هذه المحاولة")
			panel(480,107,320,37)
			txt(info,486,132,16,accent,308,1)
	draw_circle(Vector2(153,578),111,INK)
	draw_arc(Vector2(153,578),111,0,TAU,100,Color("8faaa9"),2,true)
	for r in d.roads:
		line_clip(project(d.nodes[r[0]]),project(d.nodes[r[1]]),GOLD if r==[47,48] else Color("67747c"),5)
	var line=d.gps
	if d.race>=0:
		line=[d.p]
		for j in d.events[d.race].route.slice(d.gate): line.append(d.nodes[j])
	for i in range(1,line.size()): line_clip(project(line[i-1]),project(line[i]),MINT,4)
	if m.echo_point!=null:
		var dot=project(m.echo_point)
		if dot.distance_to(Vector2(153,578))<103:
			draw_circle(dot,6,Color("0d2536"))
			draw_circle(dot,4,Color("76efff"))
	draw_colored_polygon(PackedVector2Array([Vector2(153,565),Vector2(163,589),Vector2(153,585),Vector2(143,589)]),GOLD)
	var dist=d.distance if d.race<0 else d.p.distance_to(line[1])
	txt("%.0f m"%dist,65,665,17,PAPER,176,1)
	panel(972,551,273,136)
	panel(972,551,273,3,MINT if d.engine else GOLD)
	txt("%03d"%roundi(absf(d.speed)*3.6),986,620,56)
	txt("KM/H",1115,617,15)
	txt("R" if d.speed<0 else str(d.gear) if d.engine else "N",1195,614,34,GOLD)
	for j in 30:
		panel(990+j*8,633,6,9,(GOLD if j>24 else MINT) if j<d.rpm/250 else Color("414853"))
	txt("%d RPM   %.1f BAR   %s"%[d.rpm,d.turbo,["OFF","LOW","HIGH","AUTO"][d.lights]],990,669,15)
	panel(990,677,235*d.boost,3,GOLD)
	var prompt=m.prompt()
	if prompt!="":
		var lines=prompt.split("\n")
		panel(315,666-lines.size()*30,635,23+lines.size()*30)
		panel(315,666-lines.size()*30,4,23+lines.size()*30,GOLD)
		for i in lines.size(): txt(lines[i],327,697-(lines.size()-i)*30,15 if lines[i].length()>56 else 18,PAPER,611,1)

func line_clip(a,b,c,width):
	var o=Vector2(153,578)
	var v=a.direction_to(b)
	var mid=(o-a).dot(v)
	var dist=(o-a).cross(v)
	if absf(dist)>107: return
	var ext=sqrt(107*107-dist*dist)
	var x=maxf(0,mid-ext)
	var y=minf(mid+ext,a.distance_to(b))
	if x<y: draw_line(a+x*v,a+y*v,c,width,true)

func atmosphere():
	var d=m.d
	var a=m.age
	if d.weather in [2,3,4]:
		var density=int([90,190,350,190][m.ui.quality]*d.intensity)
		if d.weather==2: density/=3
		for i in density:
			var x=fmod(137.254*i+72*d.wind*a,1280)
			var y=fmod(241.69*i+860*a,720)
			draw_line(Vector2(x,y),Vector2(x-3,y+13),Color(.77,.86,.95,.44),1)
		if d.weather==4 and fmod(a,13)<.09: panel(0,0,1280,720,Color(1,1,1,.32))
	if d.weather==7:
		for i in int(180*d.intensity):
			draw_circle(Vector2(fposmod(i*273.2+a*60*d.wind,1280),fposmod(i*181.28+a*(90+i%100),720)),1.2+i%3,Color(.92,.96,1,.7))
	if d.weather==6: panel(0,0,1280,720,Color(.96,.63,.25,.24))
	if m.cam!=3: return
	var sweep=sin(a*(2 if m.wipers==1 else 5))*1.13
	if d.wet>.1 and d.weather in [2,3,4]:
		for i in 220:
			var pos=Vector2(fmod(i*785.1,1280),fmod(i*92.88+a*30,635))
			if not m.wipers or pos.y<104 or fmod(a+i*.31,3)>2.7:
				draw_circle(pos,2+i%4,Color(.7,.88,.97,.18))
				draw_arc(pos,2+i%4,.22,1.75,6,Color(1,1,1,.5),1)
	for x in [372,901]:
		var origin=Vector2(x,638)
		var dir=Vector2.UP.rotated(sweep if m.wipers else -1.46)
		draw_line(origin,origin+dir*445,Color("192027"),6,true)
	panel(0,615,1280,105,Color("1f232e"))
	panel(0,604,1280,15,Color("353746"))
	for s in [-1,1]:
		var x=640+s*630
		draw_line(Vector2(x,620),Vector2(x-205*s,0),Color("21202a"),46,true)
	panel(0,0,1280,22,Color("1b202b"))
	draw_arc(Vector2(636,776),209,PI,TAU,56,Color("13141c"),35,true)
	draw_arc(Vector2(636,776),209,4.64,4.78,8,GOLD,34,true)
	txt(m.catalog.cars[m.catalog.index(d.car)].name,526,643,16,dashboard_color(),220,1)

func dashboard_color():
	return MINT if m.d.engine else Color.GRAY

var samples=[]
var sample_timer=0.0
var reading=""
var prev_ms=0
func _process(_dt):
	var now=Time.get_ticks_usec()
	if prev_ms:
		var interval=(now-prev_ms)/1000000.0
		if interval>0.0: samples.append(interval)
		if samples.size()>240: samples.pop_front()
		sample_timer+=interval
	prev_ms=now
	if sample_timer>=.25 and not samples.is_empty() and m and m.ui.fps_on:
		sample_timer=0.0
		var mean=samples.reduce(func(a,b): return a+b,0.0)/samples.size()
		reading="%.0f FPS"%(1.0/mean)
		if m.ui.fps_detail:
			var sorted=samples.duplicate()
			sorted.sort()
			var count=ceili(samples.size()*.01)
			var total=0.0
			for i in count: total+=sorted[-i-1]
			reading+="    %.1f ms   •   1%% low %.1f    %d×%d"%[1000*mean,count/total,get_window().size.x,get_window().size.y]
