extends Node3D
var atlas=preload("res://game/atlas.gd").new()
var catalog=preload("res://game/catalog.gd").new()
var ui=preload("res://game/panels.gd").new()
var audio=preload("res://game/motor.gd").new()
var capture="--capture" in OS.get_cmdline_user_args()
var bench="--benchmark" in OS.get_cmdline_user_args()
var wipers=0
var echo_car
var echo_point
var echo_id=""
var lens=0.0
var orbit_height=1.6
var orbit_range=5.4
var orbit_spin=true
var age=0.0
var traffic=[]
var traffic_z=[]
var cafe
var answer=-5.0
var old_car
var d = preload("res://game/drive.gd").new()
var art = preload("res://game/art.gd").new()
var hud = preload("res://game/hud.gd").new()
var camera = Camera3D.new()
var preview
var preview_id=-1
var hero
var rivals = []
var alternate
var marker
var cam = 0
var menu = ""
var photo = false
var forecasts = ["صافي","شوية سحاب","رذاذ","الشتا","عاصفة","ضباب","غبار","ثلج","مغيّم"]
var paint = ["db512b","4281a7","e9d8ab","709779"]
var autosave = 0.0
var frame = 0

func _ready():
	if not capture and not bench:
		if not d.restore():
			d.credits=400
			d.damage["F01"]=12.0
	if capture:
		d.p=Vector2(0,-18)
		if "--pass" in OS.get_cmdline_user_args():
			d.p=d.nodes[17]
			d.yaw=d.p.direction_to(d.nodes[18]).angle()+PI/2
		d.locate()
		d.engine=true
		d.lights=1
		d.speed=15
		for i in 62: d.step(1.0/60,0,0,false,false)
	atlas.build(d,catalog)
	d.locate()
	if d.away!=Vector2.ZERO and atlas.first:
		d.p=d.away
		d.away=Vector2.ZERO
	elif d.near.d>12:
		d.away=d.p
		d.p=Vector2.ZERO
		d.yaw=0
	d.locate()
	add_child(art)
	art.setup(d,atlas)
	rebuild()
	art.shutter.position.y=7.4 if d.p.length()>7 else 2.35
	add_child(audio)
	cafe=art.vehicle("316966",1)
	cafe.position=Vector3(9,0,-375)
	cafe.rotation.y=PI
	old_car=art.vehicle("80513d",5)
	old_car.position=Vector3(577,0,-70)
	for j in 5:
		traffic.append(art.vehicle(paint[j%4],j))
		traffic_z.append(-1450.0+j*260)
	for i in 3:
		rivals.append(art.vehicle(paint[i+1],i+1))
		var parked=art.vehicle(paint[i+1],i+1)
		parked.position=Vector3(-10,0,-1193-6*i)
		parked.rotation.y=1.1
	marker=Node3D.new()
	add_child(marker)
	for s in [-1,1]:
		art.box(marker,Vector3(7.6*s,2,0),Vector3(.29,4,.29),art.mat("41fbd6",0,.5,2))
	alternate=marker.duplicate()
	add_child(alternate)
	add_child(camera)
	camera.far=5500
	camera.fov=65
	add_child(hud)
	hud.m=self
	hud.font=art.font
	add_child(ui)
	ui.setup(self)
	if bench:
		var run=preload("res://game/benchmark.gd").new()
		add_child(run)
		run.call_deferred("run",self)

func rebuild():
	catalog.apply(d)
	if hero: hero.queue_free()
	var row=catalog.cars[catalog.index(d.car)]
	hero=art.vehicle(paint[d.color_index],int(row.body),true,"%02d"%d.plate,row)
	preview_id=-1

func leave():
	if d.race<0: d.save_game()
	get_tree().quit()

func photo_mode():
	ui.close()
	photo=not photo

func prompt():
	if d.save_error: return "Save error   /   تحقق من مساحة التخزين"
	if d.result: return d.result+"     [ E ]"+("  [ T ] Retry" if d.last_result else "")
	if d.wear()>=95 and not d.cosmetic: return "[ R ]   تعطّل الموتور   /   Emergency recovery"
	if d.crank>0: return "•   •   •"
	if not d.engine: return "[ %s ]    شعل الموتور     /     START ENGINE"%OS.get_keycode_string(ui.bindings[KEY_I])
	if d.job>=0:
		var todo="هزّ الطلب" if not d.onboard else "وصّل الطلب"
		if d.job==1: todo="هزّ الراكب" if not d.onboard else "خويا، حبّسلي قدّام الحانوت إذا قدرت."
		if d.job==0 and d.onboard and d.job_time<6: todo="الطريق راه مسدود، نبدّلك الطريق؟"
		return todo+"    [ E ]     •    [ Y ] GPS    •    [ X ]"+("\n"+("الطريق الطويل" if d.smooth else "الطريق القصير") if d.job==0 and d.onboard else "")
	if d.race<0 and d.p.length()<14: return "[ G ]   Garage   /   Choose your starter       [ W ]   Drive"
	if cafe.visible and d.p.distance_to(d.nodes[1])<20: return "Café 10    /    Stop and tap B twice"
	if d.race==5: return "DRIFT     %d / 20    •    SPACE + steer"%d.drift
	if d.race==7:
		return ("Tunnel   ↖      /      Forest   ↗" if d.branch=="" else d.branch)+"     •     %.1f s left"%maxf(0,180-d.elapsed)
	if d.race>=0: return ""
	if d.site()>=0:
		var e=d.events[d.site()]
		var km=0.0
		for i in range(1,e.route.size()): km+=d.nodes[e.route[i-1]].distance_to(d.nodes[e.route[i]])
		if d.site()==6 and not d.revealed: return "Locked    /    Flash twice at Café 10 after dark"
		var extra="05:00  •  180s" if d.site()==7 else "Night" if d.site()==6 else forecasts[d.weather]
		return "%s   /   %s    •    %d DZD\n%.2f km   /   %s   /   Best   %.2f s\n[E]   ENTER     /    %d rivals     /    Open class"%[e.title,e.ar,e.cash,km/1000,extra,d.best.get(str(d.site()),0),e.ai]
	return "[ M ]  GPS      /      [ C ]  Camera      /      [ L ]  Lights      /      [ R ]  Recover"

func _input(e):
	if photo and menu=="" and e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			orbit_range=clampf(orbit_range+(-.5 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .5),3.3,12)
	if photo and menu=="" and e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		orbit_spin=false
		lens+=e.relative.x*.008
		orbit_height=clampf(orbit_height-e.relative.y*.014,.35,6.0)
	if e is InputEventJoypadButton and e.pressed:
		var keys={JOY_BUTTON_A:KEY_E,JOY_BUTTON_X:KEY_I,JOY_BUTTON_Y:KEY_C,JOY_BUTTON_BACK:KEY_M,JOY_BUTTON_START:KEY_ESCAPE}
		if e.button_index in keys and menu=="": action(keys[e.button_index])
		elif menu!="" and e.button_index in [JOY_BUTTON_START,JOY_BUTTON_B]: ui.close()
	if e is InputEventKey and e.pressed and not e.echo:
		if ui.listening:
			ui.bind_key(e.keycode)
			return
		action(ui.bindings.find_key(e.keycode) if e.keycode in ui.bindings.values() else e.keycode)

func action(key):
	if menu=="home" and key in [KEY_W,KEY_I]:
		ui.start_drive()
		return
	if photo and menu=="":
		if key==KEY_T and d.race<0: ui.show_menu("time")
		if key in [KEY_P,KEY_ESCAPE]: photo_mode()
		if key==KEY_SPACE: orbit_spin=not orbit_spin
		return
	if menu!="":
		if key==KEY_ESCAPE or (key==KEY_M and menu=="map"): ui.close()
		return
	match key:
		KEY_I: d.ignition()
		KEY_L: d.lights=(d.lights+1)%4
		KEY_C: cam=(cam+1)%4
		KEY_R: d.recover()
		KEY_T: d.retry()
		KEY_TAB:
			if d.race<0: ui.show_menu("phone")
		KEY_X:
			if d.race>=0: d.abort()
			else: d.cancel_job()
		KEY_Y:
			d.smooth=not d.smooth
			d.locate()
		KEY_G: ui.open_garage()
		KEY_P: photo_mode()
		KEY_V: wipers=(wipers+1)%3
		KEY_B:
			d.flash(age)
			if d.result.begins_with("Two Flashes"): answer=age
		KEY_Q: d.gear=maxi(1,d.gear-1)
		KEY_F: d.gear=mini(6,d.gear+1)
		KEY_E:
			if d.result!="":
				d.result=""
				d.last_result=false
			elif d.job>=0: d.interact_job()
			else: d.enter()
		KEY_ESCAPE: ui.show_menu("pause")
		KEY_M:
			if d.race<0: ui.show_menu("map" if d.job<0 else "phone")

func held(k):
	return Input.is_key_pressed(ui.bindings.get(k,k))

func _physics_process(dt):
	if menu!="" or photo or bench or capture: return
	age+=dt
	var gas=int(held(KEY_W))-int(held(KEY_S))+Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)
	var turn=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
	if absf(turn)<ui.deadzone: turn=0
	turn+=int(held(KEY_D))-int(held(KEY_A))
	if d.race<0 and d.automatic and int(age/240)>int((age-dt)/240):
		d.weather=[1,2,3,1,0,5,4,0,8,6,0,7][int(age/240-1)%12]
	d.traffic.clear()
	if d.race<0:
		for i in traffic.size():
			if not d.night() or i<2: d.traffic.append(Vector2(-3.6,traffic_z[i]))
	d.step(dt,clampf(gas,-1,1),clampf(turn,-1,1),held(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_B),held(KEY_SHIFT))
	if d.race<0:
		for i in traffic.size():
			var z=traffic_z[i]
			if z>=-389 and z< -388 and fmod(d.clock*3,24)<9: continue
			if absf(d.p.x+3.6)<2.6 and d.p.y>z and d.p.y-z<9: continue
			var gap=false
			for other in traffic_z:
				if other>z and other-z<10: gap=true
			if gap: continue
			traffic_z[i]=z+dt*(8+i) if z< -85 else -1450
	autosave+=dt
	if autosave>10 and d.race<0:
		d.save_game()
		autosave=0

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and d.race<0 and not capture and not bench: d.save_game()

func _process(dt):
	art.lighting(d,dt if (menu in ["","graphics"] and not photo) or bench else 0.0)
	if menu=="" and not photo: audio.mix_motor(d,held(KEY_W),held(KEY_H),cam==3)
	cafe.visible=d.night() and d.race<0
	cafe.get_meta("flash").emission_energy_multiplier=8 if age-answer<.8 and int((age-answer)*5)%2==0 else .1
	old_car.visible=d.repairs.size()<3
	old_car.rotation.z=.05*(3-d.repairs.size())
	for i in traffic.size():
		var v=traffic[i]
		v.visible=d.race<0 and (not d.night() or i<2)
		v.position=Vector3(-3.6,0,traffic_z[i])
		v.rotation.y=PI
	update_ghost()
	if photo and menu=="":
		var orbit_turn=int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT))
		if orbit_turn: orbit_spin=false
		lens+=dt*(.42 if orbit_spin else 1.6*orbit_turn)
		orbit_height=clampf(orbit_height+dt*3*(int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN))),.35,6.0)
	var pos=art.world(d.p,.03)
	var forward=Vector3(d.fwd().x,0,d.fwd().y)
	if d.near.r==[48,49]:
		pos.y+=.105*maxf(0,1-absf(fposmod(d.p.x+20,40)-20)/.9)
	hero.position=pos
	hero.rotation.y=-d.yaw
	var slope=art.height(pos.z+forward.z)-art.height(pos.z)
	hero.rotation.x=atan(slope)
	hero.rotation.z=-d.steer*minf(abs(d.speed)*.002,.045)
	var high=held(KEY_B) or d.lights==2
	var on=high or d.lights==1 or (d.lights==3 and (d.clock>1080 or d.clock<400))
	hero.get_meta("head").emission_energy_multiplier=3 if on else .05
	hero.get_meta("stop").emission_energy_multiplier=4 if d.braking else 1 if on else .18
	hero.get_meta("beam").light_energy=13 if high else 6 if on else 0
	for w in hero.get_meta("wheels"):
		w.rotation.x-=dt*d.speed/.36
		if w.position.z<0: w.rotation.y=-d.steer*.43
	for i in 3:
		var car=rivals[i]
		car.visible=i<d.bots.size()
		if car.visible:
			var b=d.bots[i]
			car.position=art.world(b.p)
			car.rotation.y=-b.dir.angle()-PI/2
	var idx=d.target if d.race<0 else d.events[d.race].route[d.gate]
	alternate.visible=d.race==7 and d.gate==2
	if alternate.visible:
		alternate.position=art.world(d.nodes[23])
		alternate.rotation.y=-d.nodes[19].direction_to(d.nodes[23]).angle()-PI/2
	marker.position=art.world(d.nodes[idx])
	marker.visible=not photo and menu==""
	alternate.visible=alternate.visible and not photo
	if d.race>=0: marker.rotation.y=-d.nodes[d.events[d.race].route[d.gate-1]].direction_to(d.nodes[idx]).angle()-PI/2
	else: marker.rotation.y=0
	hero.visible=cam!=3
	camera.position=pos+Vector3.UP*[2.67,1.19,.61,1.25][cam]+forward*[-6.35,1.05,2.15,.4][cam]
	camera.position.y+=slope*[-6.35,1.05,2.15,.4][cam]
	camera.look_at(pos+forward*14+Vector3.UP*(.59+slope*14))
	if menu in ["garage","model","home","market","tune","confirm","packs","region","jobs","graphics","time","fps"] and not photo:
		hero.visible=false
		var show=ui.chosen if menu in ["garage","model","market","tune","confirm"] else catalog.index(d.car)
		if preview_id!=show:
			if preview: preview.queue_free()
			preview_id=show
			var row=catalog.cars[show]
			preview=art.vehicle(paint[d.color_index],int(row.body),true,"%02d"%d.plate,row)
		preview.visible=true
		preview.position=pos
		preview.rotation.y=ui.model_angle if menu=="model" else .86
		if menu=="model": ui.model_angle+=dt*.14
		preview.get_meta("beam").light_energy=0
		camera.position=pos+Vector3(0,1.92,5.2)
		camera.look_at(pos+Vector3(-2.25,.8,0))
	elif preview: preview.visible=false
	if photo:
		hero.visible=true
		camera.position=pos+Vector3(cos(lens)*orbit_range,orbit_height,sin(lens)*orbit_range)
		camera.look_at(pos+Vector3.UP*.82)
	hud.queue_redraw()
	frame+=1
	if capture and frame==8:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://drive.png")
		get_tree().quit()

func update_ghost():
	echo_point=null
	if echo_car: echo_car.visible=false
	if d.race not in d.TT or d.countdown>0 or photo: return
	var pose=d.ghost.pose(d.elapsed)
	if pose==null: return
	echo_point=Vector2(pose.x,pose.y)
	var dist=d.p.distance_to(echo_point)
	if dist<3 or dist>art.radius: return
	var id=d.ghost.reference.car
	if not echo_car or id!=echo_id:
		if echo_car: echo_car.queue_free()
		echo_id=id
		var row=catalog.cars[catalog.index(id)]
		echo_car=art.vehicle("67ffee",int(row.body),false,"10",row)
		var material=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color=Color(.25,.97,1,.26)
		for mesh in echo_car.find_children("*","MeshInstance3D",true,false):
			mesh.material_override=material
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	echo_car.visible=true
	echo_car.position=art.world(echo_point,.04)
	echo_car.rotation.y=-pose.z
	echo_car.rotation.x=atan(art.height(pose.y-cos(pose.z))-art.height(pose.y))
