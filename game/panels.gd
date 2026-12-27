extends Control
var m
var d
var page=0
var lake=false
var chosen=0
var lang=false
var font
var quality=1
var pending=-1
var timeout=0.0
var rollback
var zoom=1.0
var detail=""
var presets=["بيسي خرا","بيسي متوسط","بيسي تع ناسا"]
var cfg=ConfigFile.new()
var config_path="user://display.cfg"
var listening=0
var bindings={KEY_W:KEY_W,KEY_S:KEY_S,KEY_A:KEY_A,KEY_D:KEY_D,KEY_SPACE:KEY_SPACE,KEY_I:KEY_I,KEY_L:KEY_L,KEY_B:KEY_B,KEY_V:KEY_V,KEY_H:KEY_H,KEY_SHIFT:KEY_SHIFT,KEY_Q:KEY_Q,KEY_F:KEY_F,KEY_C:KEY_C,KEY_M:KEY_M,KEY_E:KEY_E,KEY_R:KEY_R,KEY_G:KEY_G,KEY_P:KEY_P}
var deadzone=.16
var choices=[]
var scroll=0
const DARK=Color("101924f5")
const AQUA=Color("5ceccc")
const GOLD=Color("ffbc5a")
const WHITE=Color("f4f2e9")

func setup(game):
	m=game
	d=m.d
	font=m.art.font
	if game.bench: config_path="user://benchmark.cfg"
	cfg.load(config_path)
	d.ghost.enabled=cfg.get_value("driving","ghost",true)
	bindings=cfg.get_value("controls","keys",bindings)
	deadzone=cfg.get_value("controls","deadzone",.16)
	lang=cfg.get_value("ui","arabic",false)
	quality=clampi(cfg.get_value("video","preset",0),0,2)
	if "--safe" in OS.get_cmdline_user_args(): quality=0
	apply(quality)
	if not cfg.has_section("video") and not m.capture: show_menu("graphics")

func tr2(en,ar):
	return ar if lang else en

func box(x,y,w,h,col=DARK):
	var b=ColorRect.new()
	b.color=col
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(b)
	return b

func text(s,x,y,size=17,col=WHITE,w=450):
	var l=Label.new()
	l.text=s
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",col)
	l.position=Vector2(x,y)
	l.size.x=w
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if lang else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func btn(s,x,y,w,action,active=false,h=44):
	var b=Button.new()
	b.text=s
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",16)
	for state in ["normal","hover","pressed","focus"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("25444c") if state!="normal" or active else Color("213041")
		style.border_width_left=4
		style.border_color=GOLD if active else AQUA if state!="normal" else Color("364753")
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",GOLD if active else WHITE)
	b.pressed.connect(action)
	add_child(b)
	choices.append(b)
	return b

func show_menu(which):
	if which!="keys": listening=0
	if pending>=0 and which!="graphics":
		pending=-1
		apply(quality)
	m.menu=which
	for child in get_children():
		remove_child(child)
		child.queue_free()
	choices=[]
	rollback=null
	queue_redraw()
	if which=="": return
	box(30,112,530,583)
	box(30,112,530,4,AQUA)
	var title={"keys":tr2("Controls","التحكم"),"pause":tr2("Pit stop","توقّف"),"graphics":tr2("Graphics","الرسومات"),"map":tr2("Bouira   /   GPS","البويرة   /   الخريطة"),"garage":tr2("Garage 10","الورشة"),"packs":tr2("Test catalog    •    Offline","كتالوج تجريبي"),"country":tr2("Algeria    /    69","الجزائر    /    69")}
	text(title[which],54,132,26,GOLD,480)
	btn("×",489,132,46,close,false,38)
	match which:
		"keys": controls()
		"pause": pause_page()
		"graphics": graphics()
		"map": map_page()
		"garage": garage()
		"packs": packs()
		"country": country()
	if choices.size()>1: choices[1].grab_focus()

func close():
	detail=""
	show_menu("")

func pause_page():
	btn(tr2("Resume","كمّل"),55,192,480,close,true)
	if d.race<0:
		btn(tr2("Road map","الخريطة"),55,244,235,show_menu.bind("map"))
		btn(tr2("Garage","الورشة"),300,244,235,open_garage)
	else:
		btn(tr2("Abort event","إلغاء السباق"),55,244,480,abort)
	btn(tr2("Graphics","الرسومات"),55,296,235,show_menu.bind("graphics"))
	btn("العربية    /    EN",300,296,235,language)
	btn("ABS    "+str(d.abs_on),55,348,150,toggle.bind("abs_on"))
	btn("TC    "+str(d.tc),215,348,150,toggle.bind("tc"))
	btn("Manual   "+str(d.manual),375,348,160,toggle.bind("manual"))
	btn(tr2("Test catalog","كتالوج تجريبي"),55,400,235,show_menu.bind("packs"))
	btn(tr2("Photo   /   P","صورة   /   P"),300,400,235,m.photo_mode)
	btn(tr2("Save and quit","حفظ وخروج"),55,452,235,m.leave)
	btn(tr2("Controls","التحكم"),300,452,235,show_menu.bind("keys"))
	text("%d CR     /     %d REP     /     %d of 8    %s"%[d.credits,d.rep,range(8).filter(func(i): return d.best.has(str(i))).size(),"CHAMPION" if range(8).all(func(i): return d.best.has(str(i))) else ""],55,514,17,AQUA)
	btn(tr2("Personal ghost","شبح أفضل وقت")+"    /    "+("ON" if d.ghost.enabled else "OFF"),55,632,235,toggle_ghost,d.ghost.enabled,39)
	if d.race<0: btn(tr2("Lake Cup","كأس السد")+"    %d/4"%cup_count(),300,632,235,lake_page,true,39)
	text(detail if detail else "W S   Drive     A D   Steer     SPACE   Handbrake\nI   Engine     B   Flash     V   Wipers     H   Horn\nQ F   Gears     SHIFT   Boost     G   Garage",55,550,15,WHITE,478)

func cup_count():
	return range(8,12).filter(func(i): return d.best.has(str(i))).size()

func toggle_ghost():
	d.ghost.enabled=not d.ghost.enabled
	cfg.set_value("driving","ghost",d.ghost.enabled)
	cfg.save(config_path)
	show_menu("pause")

func lake_page():
	if d.race>=0:
		close()
		return
	lake=true
	show_menu("map")

func controls():
	var names=["Gas","Brake","Left","Right","Handbrake","Ignition","Lights","High beam","Wipers","Horn","Boost","Downshift","Upshift","Camera","Map","Interact","Recover","Garage","Photo"]
	for i in bindings.size():
		var k=bindings.keys()[i]
		btn(names[i]+"    /    "+("…" if listening==k else OS.get_keycode_string(bindings[k])),55+(i%2)*245,188+(i/2)*41,235,listen.bind(k),listening==k,37)
	btn("Dead zone    %d%%"%roundi(deadzone*100),300,557,235,dead_zone,false,37)
	btn("Back",55,624,480,show_menu.bind("pause"))

func dead_zone():
	deadzone=wrapf(deadzone+.05,.06,.36)
	cfg.set_value("controls","deadzone",deadzone)
	cfg.save(config_path)
	show_menu("keys")

func listen(k):
	listening=k
	show_menu("keys")

func bind_key(code):
	if code not in [KEY_ESCAPE,KEY_T]:
		if code in bindings.values(): bindings[bindings.find_key(code)]=bindings[listening]
		bindings[listening]=code
		cfg.set_value("controls","keys",bindings)
		cfg.save(config_path)
	listening=0
	show_menu("keys")

func language():
	lang=not lang
	cfg.set_value("ui","arabic",lang)
	cfg.save(config_path)
	show_menu("pause")

func toggle(k):
	d.set(k,not d.get(k))
	show_menu("pause")

func abort():
	d.abort()
	close()

func apply(i):
	get_viewport().scaling_3d_scale=[.67,.9,1.][i]
	get_viewport().msaa_3d=[0,1,2][i]
	m.art.sun.shadow_enabled=i!=0
	m.art.sun.directional_shadow_max_distance=[35,85,155][i]
	m.art.radius=[325,560,920][i]
	Engine.max_fps=[60,60,0][i]
	if cfg.has_section_key("video","scale") and pending<0 and not "--safe" in OS.get_cmdline_user_args():
		get_viewport().scaling_3d_scale=cfg.get_value("video","scale")
		Engine.max_fps=cfg.get_value("video","cap",60)
		m.art.sun.shadow_enabled=cfg.get_value("video","shadow",quality!=0)

func select_preset(i):
	pending=i
	timeout=15
	apply(i)
	show_menu("graphics")

func override_setting(k):
	if pending<0: pending=quality
	timeout=15
	match k:
		"scale": get_viewport().scaling_3d_scale=wrapf(get_viewport().scaling_3d_scale+.1,.5,1.05)
		"cap": Engine.max_fps={0:30,30:60,60:120,120:0}[Engine.max_fps]
		"shadow": m.art.sun.shadow_enabled=not m.art.sun.shadow_enabled
	show_menu("graphics")

func graphics():
	text(tr2("Live preview    /    GL Compatibility","معاينة مباشرة"),55,184,16,AQUA)
	for i in 3: btn(presets[i],55,226+i*57,480,select_preset.bind(i),i==(pending if pending>=0 else quality),49)
	btn("Scale   %d%%"%roundi(get_viewport().scaling_3d_scale*100),55,418,150,override_setting.bind("scale"))
	btn("FPS   %s"%str(Engine.max_fps if Engine.max_fps else "∞"),215,418,150,override_setting.bind("cap"))
	btn("Shadows   "+str(m.art.sun.shadow_enabled),375,418,160,override_setting.bind("shadow"))
	text(tr2("Changes revert in 15 seconds unless confirmed.","التغييرات تلغى بعد 15 ثانية بلا تأكيد"),55,488,16,WHITE,480)
	rollback=btn(tr2("Confirm and drive","تأكيد"),55,558,480,confirm,true,53)
	btn(tr2("Cancel","إلغاء"),55,625,480,close)

func confirm():
	if pending>=0: quality=pending
	pending=-1
	cfg.set_value("video","preset",quality)
	cfg.set_value("video","scale",get_viewport().scaling_3d_scale)
	cfg.set_value("video","shadow",m.art.sun.shadow_enabled)
	cfg.set_value("video","cap",Engine.max_fps)
	cfg.save(config_path)
	close()

func _process(dt):
	if pending>=0:
		timeout-=dt
		rollback.text=tr2("Confirm","تأكيد")+"    /    "+str(ceili(timeout))
		if timeout<=0: close()

func _input(event):
	if not m or m.menu!="map": return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if not Rect2(581,113,658,473).has_point(event.position): return
		var closest=30
		var idx=-1
		for i in d.LOCAL_NODES:
			var dist=map_pos(d.nodes[i]).distance_to(event.position)
			if dist<closest:
				closest=dist
				idx=i
		if idx>=0: navigate(idx)

func map_tab(is_lake):
	lake=is_lake
	zoom=1.0
	show_menu("map")

func map_page():
	btn(tr2("Bouira","البويرة")+"    01 – 08",55,181,235,map_tab.bind(false),not lake,38)
	btn(tr2("Lake Cup","كأس السد")+"    %d / 4"%cup_count(),300,181,235,map_tab.bind(true),lake,38)
	for i in (range(8,12) if lake else range(8)):
		var e=d.events[i]
		var caption=tr2(e.title,e.ar)
		if i==6 and not d.revealed: caption="Café 10   /   B × 2"
		var record="     %.2f s"%d.best[str(i)] if d.best.has(str(i)) else ""
		var start=1 if i==6 and not d.revealed else e.route[0]
		var y=229+(i-8)*60 if lake else 229+i*41
		btn("%02d    "%(i+1)+caption+record,55,y,480,navigate.bind(start),start==d.target,53 if lake else 37)
	if lake:
		text(tr2("Finish all four for a one-time 3,500 CR bonus.","كمّل الأربعة واربح 3500 نقطة مرة واحدة"),55,476,16,GOLD,475)
		text(tr2("Event 10   /   Race your fastest clean run","السباق 10   /   نافس أحسن وقت سجلته بلا استرجاع"),55,508,15,AQUA,475)
	btn(tr2("Home","الدار"),55,563,150,navigate.bind(0))
	btn(tr2("Viewpoints","المناظر"),215,563,150,view_target)
	btn(tr2("Algeria","الجزائر"),375,563,160,show_menu.bind("country"))
	text(tr2("GPS only   •   Stop at marker and press E","الملاحة فقط   •   توقف واضغط E"),55,630,16,AQUA)
	btn("−",1114,595,46,magnify.bind(-.2))
	btn("+",1170,595,46,magnify.bind(.2))

func view_target():
	for i in d.viewpoints:
		if not d.views.has(i):
			navigate(i)
			return
	navigate(22)

func magnify(v):
	zoom=clampf(zoom+v,.8,2)
	queue_redraw()

func navigate(id):
	if d.race<0:
		d.target=id
		d.locate()
		d.result=""
	close()

func map_pos(pos):
	var center=Vector2(985,-1050).lerp(d.p,clampf(zoom-1,0,1))
	return Vector2(902,401)+(pos-center)*.121*zoom

func map_line(a,b,color):
	var lo=Vector2(584,116)
	var hi=Vector2(1236,642)
	var t0=0.0
	var t1=1.0
	for axis in 2:
		var step=b[axis]-a[axis]
		if is_zero_approx(step):
			if a[axis]<lo[axis] or a[axis]>hi[axis]: return
			continue
		var u=(lo[axis]-a[axis])/step
		var v=(hi[axis]-a[axis])/step
		t0=maxf(t0,minf(u,v))
		t1=minf(t1,maxf(u,v))
	if t1>t0: draw_line(a.lerp(b,t0),a.lerp(b,t1),color,4,true)

func _draw():
	if m==null: return
	if m.menu=="country":
		draw_rect(Rect2(580,112,660,583),DARK)
		for c in m.atlas.locations:
			var q=Vector2(904,199)+m.atlas.locations[c]*.0061
			draw_circle(q,5 if c==10 else 3,GOLD if c==10 else AQUA if m.atlas.first else Color("96a4ad"))
		draw_string(font,Vector2(643,666),"10   •   BOUIRA    /    "+("PROTOTYPE" if m.atlas.first else "68 LOCKED"),0,-1,17,GOLD)
	if m.menu!="map": return
	draw_rect(Rect2(580,112,660,583),DARK)
	for r in d.roads:
		if maxi(r[0],r[1])>=d.LOCAL_NODES: continue
		map_line(map_pos(d.nodes[r[0]]),map_pos(d.nodes[r[1]]),Color("cb9350") if maxi(r[0],r[1])>=37 else Color("8193a1"))
	for i in range(1,d.gps.size()): map_line(map_pos(d.gps[i-1]),map_pos(d.gps[i]),AQUA)
	for i in d.LOCAL_EVENTS:
		var q=map_pos(d.nodes[1 if i==6 and not d.revealed else d.events[i].route[0]])
		if not Rect2(595,128,626,480).has_point(q): continue
		draw_circle(q,12,Color("995522") if i>=8 else Color("225354"))
		draw_string(font,q+Vector2(-12,5),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,24,14,WHITE)
	for i in d.viewpoints:
		if not Rect2(595,128,626,480).has_point(map_pos(d.nodes[i])): continue
		draw_arc(map_pos(d.nodes[i]),14,0,TAU,32,GOLD,2)
	if Rect2(590,122,633,495).has_point(map_pos(d.p)): draw_circle(map_pos(d.p),6,GOLD)
	draw_string(font,Vector2(605,668),"●  You      ◎  View     /     GPS    %.0f m"%d.distance,0,-1,16,AQUA)

func open_garage():
	if d.race<0 and (d.p.length()<14 or m.atlas.nearest_service(d)>=0) and abs(d.speed)<1.39:
		chosen=m.catalog.index(d.car)
		detail=""
		show_menu("garage")
	else:
		detail=tr2("Stop at home to use the garage. M → Home","ارجع للدار وافتح الورشة")
		show_menu("pause")

func cycle(n):
	chosen=wrapi(chosen+n,0,50)
	detail=""
	show_menu("garage")

func garage():
	var row=m.catalog.cars[chosen]
	var ok=m.catalog.available(chosen,d)
	text(row.id+"    /    "+row.name,55,190,22,AQUA)
	text(row.description,55,233,16,WHITE,474)
	text(m.catalog.conditions[chosen] if chosen<10 else "DZ_CARS    •    40 cars    /    $0.50 USD",55,307,16,GOLD,480)
	btn("‹",55,354,69,cycle.bind(-1))
	btn(tr2("Drive","سوق") if ok else tr2("Locked","مغلقة"),134,354,322,select_car,ok)
	btn("›",466,354,69,cycle.bind(1))
	var lvl=d.tune.get(row.id,0)
	text("%s    /    %d km/h    /    %.2f m/s²    /    %d CR"%[row.drive,(row.top+lvl*2)*3.6,row.power+lvl*.5,d.credits],55,409,16)
	btn("Stage %d   →   %s"%[lvl,"+7 km/h   •   500 CR" if lvl<3 else "MAX"],55,450,309,upgrade)
	btn(tr2("Paint","اللون"),375,450,160,paint)
	btn("Plate    %02d"%d.plate,55,504,150,change_plate)
	btn("+ 1 h",215,504,150,wait_hour)
	btn(m.forecasts[d.weather],375,504,160,forecast)
	text(detail if detail else "Zman 72   /   Blue door, olives and water tower by the gravel track.    %d/3"%d.repairs.size(),55,573,16,GOLD,478)
	btn(tr2("Back","رجوع"),55,635,480,close)

func select_car():
	if not m.catalog.available(chosen,d): return
	d.car=m.catalog.cars[chosen].id
	d.parked_id=""
	m.rebuild()
	d.save_game()
	close()

func upgrade():
	var key=m.catalog.cars[chosen].id
	if d.credits>=500 and d.tune.get(key,0)<3 and m.catalog.available(chosen,d):
		d.credits-=500
		d.tune[key]=d.tune.get(key,0)+1
		m.catalog.apply(d)
		d.save_game()
	else: detail="Check credits, access and current stage"
	show_menu("garage")

func change_plate():
	d.plate=d.plate%69+1
	m.rebuild()
	show_menu("garage")

func paint():
	d.color_index=(d.color_index+1)%m.paint.size()
	m.rebuild()
	show_menu("garage")

func forecast():
	d.weather=(d.weather+1)%m.forecasts.size()
	show_menu("garage")

func wait_hour():
	d.clock=fmod(d.clock+60,1440)
	show_menu("garage")

func packs():
	text("TEST ONLY    /    No transactions",55,195,18,AQUA)
	text("DZ_MAP_FULL     •     USD $0.50\nخريطة الجزائر كاملة\n68 additional wilayas • in development",55,254)
	btn("Coverage    /    69",55,368,480,show_menu.bind("country"))
	text("DZ_CARS    •    USD $0.50\nباك السيارات الجزائرية\n40 additional cars • prototype models",55,437)
	text("Independent one-time packs   /   $1.00 total",55,563,16,GOLD)
	btn("Back",55,624,480,show_menu.bind("pause"))

func country():
	for i in 12:
		var idx=page*12+i
		if idx>=69: break
		var row=m.catalog.wilayas[idx]
		var unlocked=m.catalog.contains(row)
		var txt=row.code+"    "+row.ar+"   /   "+row.town
		if unlocked: btn(txt,55,184+i*34,475,navigate.bind(m.atlas.ids[idx+1]),false,32)
		else: text(txt+"   •   LOCKED",55,184+i*34,15,WHITE,475)
	btn("‹",55,622,100,advance.bind(-1))
	btn("Bouira    /    GPS",165,622,260,show_menu.bind("map"))
	btn("›",435,622,100,advance.bind(1))

func advance(n):
	page=wrapi(page+n,0,6)
	show_menu("country")
