extends Node3D
var d = preload("res://game/drive.gd").new()
var art = preload("res://game/art.gd").new()
var hud = preload("res://game/hud.gd").new()
var camera = Camera3D.new()
var hero
var rivals = []
var marker
var cam = 0
var menu = ""
var photo = false
var forecasts = ["Clear","Clouds","Drizzle","Rain","Storm","Fog","Dust"]
var paint = ["db512b","4281a7","e9d8ab","709779"]
var autosave = 0.0
var frame = 0

func _ready():
	d.restore()
	add_child(art)
	art.setup(d)
	hero=art.vehicle(paint[0],0,true)
	for i in 3:
		rivals.append(art.vehicle(paint[i+1],i+1))
		var parked=art.vehicle(paint[i+1],i+1)
		parked.position=Vector3(-10,0,-1193-6*i)
		parked.rotation.y=1.1
	marker=Node3D.new()
	add_child(marker)
	for s in [-1,1]:
		art.box(marker,Vector3(7.6*s,2,0),Vector3(.29,4,.29),art.mat("41fbd6",0,.5,2))
	add_child(camera)
	camera.far=5500
	camera.fov=65
	add_child(hud)
	hud.m=self
	hud.font=art.font

func prompt():
	if d.crank>0: return "•   •   •"
	if not d.engine: return "[ I ]    شعل الموتور     /     START ENGINE"
	if d.result: return d.result
	if d.race>=0: return ""
	if d.site()>=0:
		var e=d.events[d.site()]
		return "%s   /   %s    •    %d CR\n[E]   ENTER     /    %d rivals     /    Open class"%[e.title,e.ar,e.cash,e.ai]
	return "[ M ]  GPS      /      [ C ]  Camera      /      [ L ]  Lights      /      [ R ]  Recover"

func _input(e):
	if not (e is InputEventKey and e.pressed and not e.echo): return
	match e.keycode:
		KEY_I: d.ignition()
		KEY_L: d.lights=(d.lights+1)%4
		KEY_C: cam=(cam+1)%4
		KEY_R: d.recover()
		KEY_E:
			d.result=""
			d.enter()
		KEY_ESCAPE: d.abort()
		KEY_M: d.target=0 if d.target==3 else 3

func held(k):
	return Input.is_key_pressed(k)

func _physics_process(dt):
	if menu!="" or photo: return
	d.step(dt,int(held(KEY_W))-int(held(KEY_S)),int(held(KEY_D))-int(held(KEY_A)),held(KEY_SPACE),held(KEY_SHIFT))
	autosave+=dt
	if autosave>10 and d.race<0:
		d.save_game()
		autosave=0

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and d.race<0: d.save_game()

func _process(dt):
	art.lighting(d,dt)
	var pos=art.world(d.p,.03)
	var forward=Vector3(d.fwd().x,0,d.fwd().y)
	hero.position=pos
	hero.rotation.y=-d.yaw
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
	marker.position=art.world(d.nodes[idx])
	if d.race>=0: marker.rotation.y=-d.nodes[d.events[d.race].route[d.gate-1]].direction_to(d.nodes[idx]).angle()-PI/2
	else: marker.rotation.y=0
	hero.visible=cam!=3
	camera.position=pos+Vector3.UP*[2.67,1.19,.61,1.25][cam]+forward*[-6.35,1.05,2.15,.4][cam]
	camera.look_at(pos+forward*14+Vector3.UP*.59)
	hud.queue_redraw()
	frame+=1
	if "--capture" in OS.get_cmdline_user_args() and frame==12:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/workspace/scratch/drive.png")
		get_tree().quit()
