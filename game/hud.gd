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
	var d=m.d
	var time="%02d:%02d"%[int(d.clock/60),int(d.clock)%60]
	panel(35,30,270,62)
	panel(35,30,5,62,GOLD)
	txt("DROUB   /   DZ",54,56,20)
	txt("10    BOUIRA     •     البويرة",54,81,15,MINT)
	panel(982,30,263,45)
	txt(time+"    /    "+m.forecasts[d.weather],994,59,17,PAPER,239,HORIZONTAL_ALIGNMENT_CENTER)
	if m.menu!="": return
	if d.race>=0:
		var e=d.events[d.race]
		panel(424,30,432,71)
		txt("%s    •    %d / %d    •    %.2f s"%[e.title,d.position_in_race(),e.ai+1,d.elapsed],434,58,19,GOLD,412,1)
		txt("GATE    %d / %d"%[d.gate,e.route.size()-1],434,87,17,MINT,412,1)
		if d.countdown>0 or d.elapsed<.8: txt(str(ceili(d.countdown)) if d.countdown>0 else "GO",465,288,92,PAPER,350,1)
		if d.wrong: txt("WRONG WAY   /   R",465,180,26,GOLD,350,1)
	draw_circle(Vector2(153,578),111,INK)
	draw_arc(Vector2(153,578),111,0,TAU,100,Color("8faaa9"),2,true)
	for r in d.roads:
		line_clip(project(d.nodes[r[0]]),project(d.nodes[r[1]]),Color("67747c"),5)
	var line=d.gps
	if d.race>=0:
		line=[d.p]
		for j in d.events[d.race].route.slice(d.gate): line.append(d.nodes[j])
	for i in range(1,line.size()): line_clip(project(line[i-1]),project(line[i]),MINT,4)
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
		for i in lines.size(): txt(lines[i],327,697-(lines.size()-i)*30,18,PAPER,611,1)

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
