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
var presets=["بيسي تع حاج عومار","لباس بيه","بيسي تاع ناسا","إعدادات تاعك"]
var custom=[.9,60,true,1,560]
var accepted=[]
var fps_on=true
var fps_position=0
var fps_size=15
var fps_detail=false
var fps_bg=true
var model_angle=.82
var region=0
var manual_slot=1
var adjusting=false
var time_buffer=""
var back_to="home"
var version=ProjectSettings.get_setting("application/config/version")
var tried=false
var original_size=Vector2i.ZERO
var original_mode=0
var safe=false
var cfg=ConfigFile.new()
var config_path="user://display012.cfg"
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
	if cfg.load(config_path)!=OK and not game.bench:
		var previous=ConfigFile.new()
		if previous.load("user://display.cfg")==OK:
			for section in ["driving","controls"]:
				if previous.has_section(section):
					for key in previous.get_section_keys(section): cfg.set_value(section,key,previous.get_value(section,key))
	custom=cfg.get_value("video","custom",custom)
	accepted=custom.duplicate()
	fps_on=cfg.get_value("ui","fps",true)
	fps_position=cfg.get_value("ui","position",0)
	fps_size=cfg.get_value("ui","size",15)
	fps_detail=cfg.get_value("ui","expanded",false)
	fps_bg=cfg.get_value("ui","back",true)
	d.ghost.enabled=cfg.get_value("driving","ghost",true)
	bindings=cfg.get_value("controls","keys",bindings)
	deadzone=cfg.get_value("controls","deadzone",.16)
	lang=cfg.get_value("ui","arabic",true)
	quality=clampi(cfg.get_value("video","preset",0),0,3)
	safe="--safe" in OS.get_cmdline_user_args()
	if safe: quality=0
	if DisplayServer.get_name()!="headless" and (safe or cfg.has_section_key("video","resolution")):
		get_window().size=Vector2i(1280,720) if safe else cfg.get_value("video","resolution")
		get_window().mode=Window.MODE_WINDOWED if safe else cfg.get_value("video","mode",0)
	apply(quality)
	if not m.capture and not m.bench: show_menu("home")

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
	l.add_theme_constant_override("line_spacing",0)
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
		style.set_corner_radius_all(7)
		style.border_width_right=4 if lang else 0
		style.border_width_left=0 if lang else 4
		style.border_color=GOLD if active else AQUA if state!="normal" else Color("364753")
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",GOLD if active else WHITE)
	b.pressed.connect(action)
	add_child(b)
	choices.append(b)
	return b

func show_menu(which):
	if which!="keys": listening=0
	if which!="time":
		adjusting=false
		time_buffer=""
	if which in ["home","pause","garage","phone"]: back_to=which
	if which=="graphics" and m.menu!="graphics":
		original_size=get_window().size
		original_mode=get_window().mode
		tried=false
	if pending>=0 and which!="graphics":
		pending=-1
		custom=accepted.duplicate()
		if tried:
			get_window().mode=original_mode
			if original_mode==Window.MODE_WINDOWED: get_window().size=original_size
		apply(quality)
	m.menu=which
	for child in get_children():
		remove_child(child)
		child.queue_free()
	choices=[]
	rollback=null
	queue_redraw()
	if which=="": return
	var bg=Panel.new()
	bg.position=Vector2(30,104)
	bg.size=Vector2(530,590)
	var base=StyleBoxFlat.new()
	base.bg_color=Color("0c1724f5")
	base.set_corner_radius_all(16)
	base.shadow_size=12
	base.shadow_color=Color(0,0,0,.35)
	bg.add_theme_stylebox_override("panel",base)
	bg.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(bg)
	box(437,104,95,4,AQUA)
	var title={"keys":tr2("Controls","التحكم"),"pause":tr2("Pit stop","توقّف"),"graphics":tr2("Graphics","الرسومات"),"map":tr2("Bouira   /   GPS","البويرة   /   الخريطة"),"garage":tr2("Garage 10","الورشة"),"packs":tr2("Test catalog    •    Offline","كتالوج تجريبي"),"country":tr2("Algeria    /    69","الجزائر    /    69")}
	title.merge({"tune":"تعديل السيارة","home":"دروب  DZ","jobs":tr2("Work","نحوس على خدمة"),"time":tr2("Time & weather","الوقت والطقس"),"phone":tr2("Phone","التليفون"),"garage":tr2("Garage","الڨاراج"),"graphics":tr2("Graphics","الغرافيك"),"map":tr2("Bouira • GPS","وين نروحو؟"),"packs":"متجر دروب DZ","model":"متجر دروب DZ","region":"متجر دروب DZ","market":tr2("Used cars","سوق السيارات المستعملة"),"profiles":tr2("Profiles","الحفظ"),"fps":"FPS   /   الغرافيك","confirm":tr2("Confirm","نأكّد؟")},true)
	text(title[which],55 if not lang else 110,118,25,GOLD,420)
	btn("×",55 if lang else 489,123,44,close,false,37)
	match which:
		"tune": tune_preview()
		"home": home()
		"jobs": work()
		"phone": phone()
		"time": clock_menu()
		"fps": counters()
		"profiles": profiles()
		"model","region": store_detail(which=="model")
		"market": market()
		"confirm": purchase()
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
	btn(tr2("Resume","كمّل من وين حبست"),55,192,480,close,true)
	if d.job>=0:
		btn(tr2("Abandon job","نحبس الخدمة"),55,244,480,cancel_work)
	elif d.race<0:
		btn(tr2("Road map","وين نروحو؟"),55,244,235,show_menu.bind("map"))
		btn(tr2("Garage","الڨاراج"),300,244,235,open_garage)
	else:
		btn(tr2("Abort event","إلغاء السباق"),55,244,480,abort)
	btn(tr2("Graphics","الغرافيك"),55,296,235,show_menu.bind("graphics"))
	btn("العربية    /    EN",300,296,235,language)
	btn("ABS    "+str(d.abs_on),55,348,150,toggle.bind("abs_on"))
	btn("TC    "+str(d.tc),215,348,150,toggle.bind("tc"))
	btn("Manual   "+str(d.manual),375,348,160,toggle.bind("manual"))
	btn("متجر دروب DZ",55,400,235,show_menu.bind("packs"))
	btn(tr2("Photo   /   P","صورة   /   P"),300,400,235,m.photo_mode)
	btn(tr2("Save and quit","حفظ وخروج"),55,452,235,m.leave)
	btn(tr2("Controls","التحكم"),300,452,235,show_menu.bind("keys"))
	text("%d DZD     /     %d REP     /     %d of 8    %s"%[d.credits,d.rep,range(8).filter(func(i): return d.best.has(str(i))).size(),"CHAMPION" if range(8).all(func(i): return d.best.has(str(i))) else ""],55,514,17,AQUA)
	btn(tr2("Personal ghost","شبح أفضل وقت")+"    /    "+("ON" if d.ghost.enabled else "OFF"),55,632,235,toggle_ghost,d.ghost.enabled,39)
	if d.race<0 and d.job<0: btn(tr2("Lake Cup","كأس السد")+"    %d/4"%cup_count(),300,632,235,lake_page,true,39)
	if d.race<0:
		btn(tr2("Clock & sky","الوقت والطقس"),55,556,235,show_menu.bind("time"))
		btn(tr2("Phone","التليفون"),300,556,235,show_menu.bind("phone"))
	if detail: text(detail,55,601,13,GOLD,475)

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
	if code not in [KEY_ESCAPE,KEY_T,KEY_X,KEY_Y,KEY_TAB]:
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
	var settings=[[.77,30,false,0,325],[.95,60,true,1,560],[1.,0,true,2,920],custom][i]
	get_viewport().scaling_3d_scale=settings[0]
	get_viewport().msaa_3d=settings[3]
	m.art.sun.shadow_enabled=settings[2]
	m.art.sun.directional_shadow_max_distance=155 if i==2 else 85
	m.art.radius=settings[4]
	Engine.max_fps=settings[1]

func default_video():
	custom=[.9,60,true,1,560]
	select_preset(0)

func select_preset(i):
	pending=i
	timeout=15
	apply(i)
	show_menu("graphics")
	choices[i+1].grab_focus()

func override_setting(k):
	var v=get_viewport()
	custom=[v.scaling_3d_scale,Engine.max_fps,m.art.sun.shadow_enabled,v.msaa_3d,m.art.radius]
	var caps=[20,25,30,35,40,45,60,75,90,120,144,165,240,0]
	match k:
		"scale": custom[0]=.5 if custom[0]>=.995 else minf(1.0,custom[0]+.05)
		"cap": custom[1]=caps[(caps.find(custom[1])+1)%caps.size()]
		"shadow": custom[2]=not custom[2]
		"aa": custom[3]=(custom[3]+1)%3
	select_preset(3)
	choices[5+["scale","cap","shadow","aa"].find(k)].grab_focus()

func resolution():
	var sizes=[Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
	var window=get_window()
	var idx=sizes.find(window.size)
	if window.mode!=Window.MODE_WINDOWED:
		window.mode=Window.MODE_WINDOWED
		window.size=sizes[0]
	elif idx==2:
		window.mode=Window.MODE_FULLSCREEN
	else: window.size=sizes[idx+1]
	tried=true
	select_preset(quality if pending<0 else pending)

func graphics():
	var selected=quality if pending<0 else pending
	for i in 4:
		btn(presets[i],55+(i%2)*245,179+(i/2)*51,235,select_preset.bind(i),selected==i,46)
	text(["720p   •   LOW","BALANCED","HIGH","CUSTOM"][selected]+"    /    GL Compatibility",55,285,14,AQUA,475)
	btn("Scale   %d%%"%roundi(get_viewport().scaling_3d_scale*100),55,321,235,override_setting.bind("scale"))
	btn("FPS   %s"%str(Engine.max_fps if Engine.max_fps else "∞"),300,321,235,override_setting.bind("cap"))
	btn("Shadows   "+str(m.art.sun.shadow_enabled),55,371,235,override_setting.bind("shadow"))
	btn(["MSAA   OFF","MSAA   2×","MSAA   4×"][get_viewport().msaa_3d],300,371,235,override_setting.bind("aa"))
	btn("%d × %d"%[get_window().size.x,get_window().size.y],55,421,235,resolution)
	btn("FPS    /    HUD",300,421,235,show_menu.bind("fps"))
	text("نخليو هاد الإعدادات؟" if pending>=0 else tr2("Live preview","معاينة مباشرة"),55,482,17,GOLD,478)
	rollback=btn("طبّق",55,538,480,confirm,true,54)
	btn("رجّع كيما كان",55,611,235,default_video)
	btn(tr2("Cancel","رجوع"),300,611,235,close)

func confirm():
	if pending>=0: quality=pending
	pending=-1
	accepted=custom.duplicate()
	if not safe:
		cfg.set_value("video","preset",quality)
		cfg.set_value("video","custom",accepted)
		if tried:
			cfg.set_value("video","resolution",get_window().size)
			cfg.set_value("video","mode",get_window().mode)
		cfg.save(config_path)
	close()

func _process(dt):
	if pending>=0:
		timeout-=dt
		rollback.text="طبّق    /    "+str(ceili(timeout))
		if timeout<=0: close()

func _input(event):
	if not m: return
	if m.menu=="graphics" and ((event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]) or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT])):
		var inc=event.keycode==KEY_LEFT if event is InputEventKey else event.button_index==JOY_BUTTON_DPAD_LEFT
		select_preset(wrapi((quality if pending<0 else pending)+(1 if inc else -1),0,4))
		get_viewport().set_input_as_handled()
	if m.menu=="time":
		if event is InputEventKey and event.pressed and not event.echo and event.keycode>=KEY_0 and event.keycode<=KEY_9:
			time_buffer+=str(event.keycode-KEY_0)
			if time_buffer.length()==4:
				var mins=int(time_buffer.substr(2))
				var hours=int(time_buffer.substr(0,2))
				if mins<60 and hours<24: d.clock=float(hours*60+mins)
				time_buffer=""
			show_menu("time")
		if event is InputEventMouseButton:
			adjusting=event.pressed and Rect2(585,150,655,330).has_point(event.position)
		if adjusting and (event is InputEventMouseMotion or event is InputEventMouseButton):
			var a=event.position-Vector2(908,470)
			d.clock=clampf(atan2(maxf(.01,-a.y),-a.x)/PI*1440,0,1439)
			show_menu("time")
		return
	if m.menu!="map": return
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
		text(tr2("Finish all four for a one-time 3,500 DZD bonus.","كمّل الأربعة واربح 3500 نقطة مرة واحدة"),55,476,16,GOLD,475)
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
	if d.race<0 and d.job<0:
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
	if m.menu=="time": sky_arc()
	if m.menu=="region": postcard()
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
	if d.race<0 and d.job<0 and (d.p.length()<14 or m.atlas.nearest_service(d)>=0) and abs(d.speed)<1.39:
		chosen=m.catalog.index(d.car)
		detail=""
		show_menu("garage")
	else:
		detail=tr2("Stop at home to use the garage. M → Home","ارجع للدار وافتح الورشة")
		show_menu("pause")

func cycle(n):
	chosen=wrapi(chosen+n,0,50 if m.catalog.owned.has("DZ_CARS") else 10)
	detail=""
	show_menu("garage")

func garage():
	var row=m.catalog.cars[chosen]
	var ok=m.catalog.available(chosen,d)
	text(row.id+"    /    "+row.name,55,190,22,AQUA)
	text(row.description,55,233,16,WHITE,474)
	text(m.catalog.conditions[chosen] if chosen<10 else "سيارات جديدة — قريبًا",55,307,16,GOLD,480)
	btn("‹",55,354,69,cycle.bind(-1))
	btn(tr2("Drive","سوق") if ok else tr2("Locked","مغلقة"),134,354,322,select_car,ok)
	btn("›",466,354,69,cycle.bind(1))
	var lvl=d.tune.get(row.id,0)
	text("%s    /    %d km/h    /    %.2f m/s²    /    %d DZD"%[row.drive,(row.top+lvl*2)*3.6,row.power+lvl*.5,d.credits],55,409,16)
	btn("Stage %d   →   %s"%[lvl,"+7 km/h   •   500 DZD" if lvl<3 else "MAX"],55,450,309,review_upgrade)
	btn(tr2("Paint","اللون"),375,450,160,paint)
	btn("Plate    %02d"%d.plate,55,504,150,change_plate)
	btn("متجر دروب DZ",215,504,150,show_menu.bind("packs"))
	btn(tr2("Market","السوق"),375,504,160,open_market)
	btn("تصليح    %d DZD"%d.repair_cost(),55,557,235,fix)
	btn(["Road","Gravel","Snow"][d.tyres.get(row.id,0)],300,557,235,tire)
	text(detail if detail else "نصلّحلك غير اللازم ولا نديرولها مراجعة كاملة؟",55,602,14,GOLD,478)
	btn(tr2("Back","رجوع"),55,641,235,close,false,36)
	btn(tr2("Clock & sky","الوقت والطقس"),300,641,235,show_menu.bind("time"),false,36)

func select_car():
	if not m.catalog.available(chosen,d): return
	d.car=m.catalog.cars[chosen].id
	d.parked_id=""
	m.rebuild()
	d.save_game()
	close()

func review_upgrade():
	var row=m.catalog.cars[chosen]
	var level=d.tune.get(row.id,0)
	if level>=3 or not m.catalog.available(chosen,d) or d.credits<500:
		detail=tr2("Check balance, ownership or stage.","شوف الرصيد والمرحلة والسيارة")
		show_menu("garage")
		return
	show_menu("tune")

func tune_preview():
	var row=m.catalog.cars[chosen]
	var level=d.tune.get(row.id,0)
	var speed=(row.top+2*level)*3.6
	text(row.name+"    /    Stage %d"%[level+1],55,193,22,AQUA,475)
	text("%.1f  →  %.1f km/h     •     +0.5 m/s²"%[speed,speed+7.2],55,268,18,WHITE,475)
	text("%d  −  500  =  %d DZD"%[d.credits,d.credits-500],55,341,19,GOLD,475)
	btn(tr2("Confirm","نأكّد"),55,449,230,upgrade,true)
	btn(tr2("Cancel","نرجع"),300,449,235,show_menu.bind("garage"))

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
	btn("ولايات جديدة — قريبًا",55,200,480,show_menu.bind("region"),true,62)
	btn("سيارات جديدة — قريبًا",55,278,480,open_models,false,62)
	text("الشراء مازال ما تفتحش. تقدر تشوف واش راه جاي وترجع تلعب.",55,386,18,GOLD,470)
	btn("رجوع للڨاراج",55,605,480,store_back)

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

func home():
	text("BOUIRA   •   10    /    "+version+"     —     من الحومة للقمّة",55,166,16,AQUA,475)
	btn(tr2("Free drive","نخرج ندور"),55,214,480,start_drive,true,54)
	btn(tr2("Work","نحوس على خدمة"),55,279,480,show_menu.bind("jobs"),false,51)
	btn(tr2("Mountain trip","نوجد لتيكجدة"),55,341,480,mountain,false,51)
	btn(tr2("Garage","الڨاراج"),55,409,235,open_garage)
	btn(tr2("Career","من الحومة للقمّة"),300,409,235,show_menu.bind("map"))
	btn(tr2("Graphics","الغرافيك"),55,463,235,show_menu.bind("graphics"))
	btn(tr2("Time & weather","الوقت والطقس"),300,463,235,show_menu.bind("time"))
	btn("متجر دروب DZ",55,517,235,show_menu.bind("packs"))
	btn(tr2("Continue","كمّل من وين حبست"),300,517,235,close)
	text("%s    /    %d DZD    •    %d / 12"%[m.catalog.cars[m.catalog.index(d.car)].name,d.credits,d.best.size()],55,584,16,GOLD,475)
	text("W A S D   •   [ I ]  الموتور     /    [ TAB ]  التليفون",55,633,15,WHITE,475)

func start_drive():
	if not d.engine and d.crank==0: d.ignition()
	close()

func mountain():
	navigate(18)
	start_drive()

func phone():
	if d.job<0:
		btn(tr2("Work","نحوس على خدمة"),55,188,480,show_menu.bind("jobs"),true)
		btn(tr2("Map","وين نروحو؟"),55,244,235,show_menu.bind("map"))
		btn(tr2("Garage","الڨاراج"),300,244,235,open_garage)
	else:
		btn(tr2("Abandon","نحبس الخدمة"),55,188,480,cancel_work)
		btn(tr2("Switch route","نبدّل الطريق"),55,244,480,switch_route)
	btn(tr2("Time and weather","الوقت والطقس"),55,300,235,show_menu.bind("time"))
	btn("متجر دروب DZ",300,300,235,show_menu.bind("packs"))
	btn(tr2("Camera","تصويرة"),55,356,235,m.photo_mode)
	btn(tr2("Save slots","الحفظ"),300,356,235,show_menu.bind("profiles"))
	btn(tr2("Repair","تصليح")+"   •   %d DZD"%d.repair_cost(),55,413,235,fix)
	btn(tr2("Market","سوق السيارات"),300,413,235,open_market)
	text(detail if detail else "%d DZD    /    %d REP    /    %d خدمات"%[d.credits,d.rep,d.jobs_done],55,485,16,GOLD,475)
	btn(tr2("Return","نرجع نسوق"),55,615,480,close)

func cancel_work():
	d.cancel_job()
	close()

func switch_route():
	d.smooth=not d.smooth
	d.locate()
	close()

func work():
	for j in 4:
		btn(tr2(["Hot bread","Taxi","Freight","Farm produce"][j],d.JOBS[j])+"    /    ≤ %d DZD"%d.FARES[j],55,183+j*60,480,accept_job.bind(j),j==0,50)
	btn(tr2("Long and smooth","طويل ومليح") if d.smooth else tr2("Short and bumpy","قصير بالحفر"),55,434,480,change_route)
	text(detail if detail else "حبّس تحت العلامة واضغط  E  باش تهزّ الطلب وتوصّلو.\nY   بدّل الطريق     •     X   حبّس الخدمة",55,509,16,AQUA,472)
	btn(tr2("Back","رجوع"),55,616,480,show_menu.bind(back_to))

func change_route():
	d.smooth=not d.smooth
	show_menu("jobs")

func accept_job(id):
	if d.take_job(id): start_drive()
	else:
		detail=tr2("Bring a pickup or van.","لازم شاحنة ولا فورڨون")
		show_menu("jobs")

func profiles():
	btn("‹",55,197,80,choose_slot.bind(-1))
	btn("SLOT    %02d"%manual_slot,147,197,298,choose_slot.bind(1),true)
	btn("›",455,197,80,choose_slot.bind(1))
	btn(tr2("Save","نسجّل"),55,263,235,manual.bind(true))
	btn(tr2("Load","نحمّل"),300,263,235,manual.bind(false))
	btn(tr2("Cosmetic damage","ضرر شكلي فقط")+"    "+str(d.cosmetic),55,330,480,damage_mode)
	text(detail,55,402,16,GOLD,475)
	btn(tr2("Back","رجوع"),55,610,480,show_menu.bind("phone"))

func damage_mode():
	d.cosmetic=not d.cosmetic
	show_menu("profiles")

func choose_slot(n):
	manual_slot=1+wrapi(manual_slot-1+n,0,3)
	detail=""
	show_menu("profiles")

func manual(write):
	var path="user://manual012-%d.save"%manual_slot
	if d.job>=0: detail=tr2("Finish your job first","كمّل الخدمة قبل")
	elif write: detail="OK" if d.save_game(path) else "Save error"
	elif d.restore(path):
		d.engine=false
		d.crank=0
		d.speed=0.0
		d.result=""
		d.last_result=false
		m.rebuild()
		close()
		return
	else: detail=tr2("Empty slot","الخانة فارغة")
	show_menu("profiles")

func fix():
	detail="OK" if d.repair() else tr2("Stop at home or the workshop and check your balance.","حبّس فالدار ولا فالورشة وشوف واش عندك")
	show_menu(m.menu)

func tire():
	var key=m.catalog.cars[chosen].id
	if m.catalog.available(chosen,d): d.tyres[key]=(d.tyres.get(key,0)+1)%3
	show_menu("garage")

func open_market():
	if d.job>=0 or d.p.length()>14 or absf(d.speed)>1.39:
		detail="ارجع للدار باش تشري"
		show_menu("phone")
		return
	chosen=3
	show_menu("market")

func market():
	var row=m.catalog.cars[chosen]
	var price=1500+420*chosen
	text(row.name+"     /     "+row.drive,55,190,22,AQUA,475)
	text("%d DZD     •     %d km/h    •    %.2f m/s²"%[price,row.top*3.6,row.power],55,252,18,GOLD,475)
	btn("‹",55,337,85,slide_market.bind(-1))
	btn("›",450,337,85,slide_market.bind(1))
	if m.catalog.available(chosen,d):
		btn(tr2("Drive","نسوق"),150,337,290,select_car)
	elif d.credits>=price: btn(tr2("Buy","نشري"),150,337,290,show_menu.bind("confirm"),true)
	else: text(tr2("Insufficient DZD","الدراهم ما تكفيش"),150,338,17,GOLD,275)
	text("DZD    %d"%d.credits,55,412,18,WHITE,470)
	btn(tr2("Return","رجوع للڨاراج"),55,606,480,open_garage)

func slide_market(n):
	chosen=wrapi(chosen+n,3,10)
	if chosen==5: chosen+=n
	show_menu("market")

func purchase():
	text(m.catalog.cars[chosen].name+"   /   %d DZD"%(1500+420*chosen),55,240,22,GOLD,475)
	btn(tr2("Confirm","نأكّد"),55,334,235,buy_car,true)
	btn(tr2("Cancel","نرجع"),300,334,235,show_menu.bind("market"))

func buy_car():
	var price=1500+420*chosen
	if chosen in [3,4,6,7,8,9] and d.credits>=price and not m.catalog.available(chosen,d):
		d.credits-=price
		d.owned_cars.append(m.catalog.cars[chosen].id)
		d.save_game()
	show_menu("market")

func store_back():
	if d.p.length()<14 and absf(d.speed)<1.39 and d.job<0 and d.race<0: open_garage()
	else: close()

func open_models():
	chosen=10
	show_menu("model")

func store_detail(model):
	var names=["الجزائر","وهران","بجاية","قسنطينة","تيزي وزو","سطيف","تمنراست"]
	var row=m.catalog.cars[chosen]
	text("سيارات جديدة — قريبًا" if model else "ولايات جديدة — قريبًا",55,175,17,AQUA,475)
	btn("‹",55,224,69,store_cycle.bind(-1))
	btn(row.name if model else names[region],135,224,320,store_cycle.bind(1),true)
	btn("›",465,224,70,store_cycle.bind(1))
	if model:
		btn("Rotate   /   %s    /    %.2f m    •    %d km/h"%[row.drive,row.wheelbase,row.top*3.6],55,284,480,rotate_model)
	else: text("رسم تصوّري    /    CONCEPT ART",55,293,16,WHITE,475)
	text("طرق الدفع",55,350,18,GOLD,475)
	for i in 3:
		text(["PayPal — قريبًا","RedotPay — قريبًا","العملات الرقمية (Cryptocurrency) — قريبًا"][i],55,396+i*40,16,WHITE,475)
	text("الشراء مازال ما تفتحش. تقدر تشوف واش راه جاي وترجع تلعب.",55,528,15,AQUA,473)
	btn("رجوع للڨاراج",55,620,235,store_back)
	btn("رجوع",300,620,235,show_menu.bind("packs"))

func store_cycle(n):
	if m.menu=="region": region=wrapi(region+n,0,7)
	else: chosen=wrapi(chosen+n,10,50)
	show_menu(m.menu)

func rotate_model():
	model_angle+=PI/4

func postcard():
	var rand=RandomNumberGenerator.new()
	rand.seed=111+region
	for i in 100: draw_rect(Rect2(601,144+i*4,600,5),Color("356885").lerp(Color("ffb769"),i*.013))
	draw_circle(Vector2(1022,309),73,GOLD)
	for layer in 4:
		var points=PackedVector2Array([Vector2(601,574)])
		for j in 101:
			var x=601+j*6
			var y=350+layer*48+sin(j*.115+region*4+layer)*42
			points.append(Vector2(x,y))
			if region<3 and layer==2:
				var top=y-rand.randf_range(15,102)
				draw_rect(Rect2(x-1,top,8,574-top),Color("244256"))
		points.append(Vector2(1201,574))
		draw_colored_polygon(points,(Color("d88543") if region==6 else Color("437888")).darkened(layer*.2))
	if region<3:
		draw_rect(Rect2(601,495,600,79),Color("166a80"))
		for j in 40: draw_line(Vector2(rand.randf_range(900,1000),496+j*2),Vector2(rand.randf_range(1000,1100),496+j*2),Color("fec37288"),1.3)
	if region==3:
		draw_rect(Rect2(601,399,600,9),DARK)
		for x in [801,1001]:
			draw_rect(Rect2(x,280,8,294),DARK)
			for j in range(-4,5): draw_line(Vector2(x+4,286),Vector2(x+4+j*23,399),DARK,2)

func clock_menu():
	text("%02d:%02d     /     "%[int(d.clock/60),int(d.clock)%60]+(time_buffer if time_buffer!="" else "HHMM"),55,177,18,AQUA,475)
	for i in 4: btn(["06:00","12:00","19:00","00:00"][i],55+121*i,224,115,set_clock.bind([360,720,1140,0][i]))
	btn("− 15",55,281,145,set_clock.bind(d.clock-15))
	btn("× %d"%d.rate,208,281,164,timer_rate)
	btn("+ 15",380,281,155,set_clock.bind(d.clock+15))
	btn("‹",55,339,65,choose_weather.bind(-1))
	btn("تلقائي" if d.automatic else m.forecasts[d.weather],129,339,330,choose_weather.bind(1),true)
	btn("›",470,339,65,choose_weather.bind(1))
	for i in 4:
		var field=["intensity","wind","visibility","wet"][i]
		btn(["الشدة","الريح","الرؤية","بلل الطريق"][i]+"    %d%%"%roundi(100*d.get(field)),55+245*(i%2),396+52*(i/2),235,adjust_sky.bind(field))
	btn("Transition     %d s"%d.transition,55,512,480,adjust_sky.bind("transition"))
	btn("طبّق",55,610,480,close,true)

func set_clock(value):
	d.clock=fposmod(value,1440)
	time_buffer=""
	show_menu("time")

func timer_rate():
	var steps=[0.,1.,2.,5.,10.,20.]
	d.rate=steps[(steps.find(d.rate)+1)%steps.size()]
	show_menu("time")

func choose_weather(n):
	var i=wrapi((-1 if d.automatic else d.weather)+n,-1,9)
	d.automatic=i<0
	if i>=0: d.weather=i
	show_menu("time")

func adjust_sky(field):
	if field=="transition": d.transition=fmod(d.transition+5,65)
	else: d.set(field,roundf(fmod(d.get(field)+.1,1.1)*10)/10)
	show_menu("time")

func sky_arc():
	var origin=Vector2(908,470)
	draw_arc(origin,275,PI,TAU,90,WHITE,3,true)
	for i in 25:
		var dir=Vector2.LEFT.rotated(i*PI/24)
		draw_line(origin+dir*263,origin+dir*(241 if i%6==0 else 255),AQUA,3,true)
	draw_circle(origin+Vector2.LEFT.rotated(PI*d.clock/1440)*275,18,GOLD)
	draw_string(font,Vector2(608,535),"%02d:%02d"%[int(d.clock/60),int(d.clock)%60],HORIZONTAL_ALIGNMENT_CENTER,600,48,WHITE)

func counters():
	btn("ورّي الـFPS من الفوق    /    "+str(fps_on),55,190,480,change_counter.bind(0),fps_on)
	btn(["Left","Center","Right"][fps_position],55,248,480,change_counter.bind(1))
	btn("Aa    %d"%fps_size,55,306,480,change_counter.bind(2))
	btn("Details    /    "+str(fps_detail),55,364,480,change_counter.bind(3))
	btn("Background    /    "+str(fps_bg),55,422,480,change_counter.bind(4))
	btn("رجوع",55,606,480,show_menu.bind("graphics"))

func change_counter(i):
	match i:
		0: fps_on=not fps_on
		1: fps_position=(fps_position+1)%3
		2: fps_size=12 if fps_size>=20 else fps_size+1
		3: fps_detail=not fps_detail
		4: fps_bg=not fps_bg
	for key in ["fps","position","size","expanded","back"]:
		cfg.set_value("ui",key,{"fps":fps_on,"position":fps_position,"size":fps_size,"expanded":fps_detail,"back":fps_bg}[key])
	cfg.save(config_path)
	show_menu("fps")
