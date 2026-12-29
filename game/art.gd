extends Node3D

var mats = {}
var batches = {}
var rng = RandomNumberGenerator.new()
var asphalt
var light_mat
var signals=[]
var ridge
var grain
var shutter
var cars = []
var font
var env = Environment.new()
var sky_shader = ShaderMaterial.new()
var sun = DirectionalLight3D.new()
var chunks = []
var rotors = []
var radius = 530
var t = 0.0

func mat(color,metal=0.0,rough=0.86,glow=0.0):
	var key = str([color,metal,rough,glow])
	if not mats.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(color)
		m.metallic = metal
		m.roughness = rough
		if glow>0:
			m.emission_enabled = true
			m.emission = Color(color)
			m.emission_energy_multiplier = glow
		if metal>0.25:
			m.clearcoat_enabled = true
			m.clearcoat = 0.85
		mats[key] = m
	return mats[key]

func mesh(parent,shape,pos,m):
	var n = MeshInstance3D.new()
	n.mesh = shape
	n.material_override = m if m is Material else mat(m)
	n.position = pos
	parent.add_child(n)
	return n

func box(parent,pos,size,color,angle=0.0):
	var shape = BoxMesh.new()
	shape.size = size
	var n = mesh(parent,shape,pos,color)
	n.rotation.y = angle
	return n

# Batch static geometry in spatial cells, sharing one draw per material and cell.
func block(pos,size,color,angle=0.0,tilt=0.0,kind=0):
	var key = Vector2i(floor(pos.x/170),floor(pos.z/170))
	if not batches.has(key): batches[key] = {}
	var m = color if color is Material else mat(color)
	var group = [m,kind]
	if not batches[key].has(group): batches[key][group] = []
	batches[key][group].append(Transform3D(Basis.from_euler(Vector3(tilt,angle,0)).scaled_local(size),pos))

func flush():
	for cell in batches:
		var root = Node3D.new()
		add_child(root)
		chunks.append([root,Vector2(cell)*170+Vector2(85,85)])
		for g in batches[cell]:
			var items = batches[cell][g]
			var mm = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var shape
			if g[1]==0:
				shape = BoxMesh.new()
			else:
				shape = CylinderMesh.new()
				shape.radial_segments = 8
				shape.rings = 1
				shape.height = 1
				shape.top_radius = [0.5,0.5,0.025,0.36][g[1]]
			shape.material = g[0]
			mm.mesh = shape
			mm.instance_count = items.size()
			for i in items.size(): mm.set_instance_transform(i,items[i])
			var item = MultiMeshInstance3D.new()
			item.multimesh = mm
			root.add_child(item)
	batches.clear()

func label(parent,txt,pos,scale_px,angle=0.0):
	var l = Label3D.new()
	l.font = font
	l.text = txt
	l.font_size = 64
	l.outline_size = 5
	l.pixel_size = scale_px/64
	l.position = pos
	l.rotation.y = angle
	l.visibility_range_end = 145
	parent.add_child(l)
	return l

func height(z):
	return clampf(-z-1900,0,1200)*0.065

func world(v,h=0.0):
	return Vector3(v.x,height(v.y)+h,v.y)

func setup(d,atlas):
	font = FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.fallbacks = [load("res://art/NotoKufiArabic-Bold.ttf")]
	rng.seed = 1010
	var we = WorldEnvironment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	sky_shader.shader = load("res://art/sky.gdshader")
	env.sky.sky_material = sky_shader
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffefda")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sky_affect = 0.04
	we.environment = env
	add_child(we)
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85
	asphalt = mat("474853",0.08,0.84)
	grain = NoiseTexture2D.new()
	grain.noise = FastNoiseLite.new()
	grain.noise.frequency=.32
	grain.seamless=true
	grain.as_normal_map=true
	grain.bump_strength=3
	asphalt.normal_enabled=true
	asphalt.normal_texture=grain
	asphalt.normal_scale=.22
	asphalt.uv1_scale=Vector3(5,9,5)
	light_mat = mat("ffdf9f",0,0.7,1.5)
	box(self,Vector3(0,-1,-1700),Vector3(9000,1.4,9000),"88774f")
	var hillside=box(self,Vector3(-1510,37.7,-2500),Vector3(5480,1.8,1202.54),"7e784d")
	hillside.rotation.x=atan(.065)
	box(self,Vector3(0,76.7,-3800),Vector3(8500,1.8,1400),"767349")
	mountains()
	for r in d.roads:
		if atlas.first and maxi(r[0],r[1])>=atlas.first:
			intercity(d.nodes[r[0]],d.nodes[r[1]])
		else: road(d.nodes[r[0]],d.nodes[r[1]],r,d)
	services(d,atlas)
	garage()
	workshop()
	districts(d)
	lake_route(d)
	market_street()
	flush()

func mountains():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev = []
	for j in 11:
		var ring = []
		for i in 281:
			var a = TAU*i/280
			var r = 2500+j*110+rng.randf_range(-100,100)
			var y = -75+j*(55+23*sin(a*9)+18*sin(a*23)+19*cos(a*6))+rng.randf_range(-45,45)
			ring.append(Vector3(r*sin(a),y,-r*cos(a)-1300))
		ring[280] = ring[0]
		if j>0:
			for i in 280:
				for pt in [prev[i],ring[i],prev[i+1],ring[i],ring[i+1],prev[i+1]]:
					st.set_color(Color("e9d9cf") if pt.y>694 else Color("595874").lerp(Color("947a76"),j/14.0))
					st.add_vertex(pt)
		prev = ring
	st.generate_normals()
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	ridge=mesh(self,st.commit(),Vector3.ZERO,m)

func road(a,b,r,d):
	var length = a.distance_to(b)
	var dir = a.direction_to(b)
	var angle = -dir.angle()-PI/2
	var right = Vector3(-dir.y,0,dir.x)
	var causeway = r[0] in [37,38,39]
	var count = ceili(length/28.0)
	for i in count:
		var q = a.lerp(b,(i+0.5)/count)
		var mid = world(q)
		var slope = atan2(height(q.y+dir.y*10)-height(q.y-dir.y*10),20)
		var span = length/count/cos(slope)
		var gravel = r[0] in [12,13,14] or r==[48,49]
		if mid.y>.1 and not causeway:
			block(mid-Vector3.UP*50.3,Vector3(40,100,span+1.5),"816844",angle,slope)
		block(mid-Vector3.UP*0.17,Vector3(22,.27,span+1.0),"a98964",angle,slope)
		block(mid-Vector3.UP*.112,Vector3(16,.224,span+.14),"a78158" if gravel else asphalt,angle,slope)
		if not gravel:
			for side in [-1,1]:
				block(mid+right*7.25*side+Vector3.UP*.018,Vector3(.14,.02,span),"d6cfc1",angle,slope)
			for j in [-1,0,1]:
				block(mid+Vector3.UP*.018+Vector3(dir.x,tan(slope),dir.y)*j*span/3,Vector3(.16,.021,4),"eee0bd",angle,slope)
		if causeway: continue
		if i%2==0 and q.y>=-1900:
			var base = mid+right*8.65
			block(base+Vector3.UP*3.6,Vector3(.13,7.2,.13),"434452")
			block(base-right+Vector3.UP*7.2,Vector3(2.1,.12,.15),"434452",angle)
			block(base-right*1.95+Vector3.UP*7.13,Vector3(.92,.12,.35),light_mat,angle)
		for side in [-1,1]:
			var pos = mid+right*side*19
			if absf(q.y+155)<27 or q.distance_to(a)<26 or q.distance_to(b)<26: continue
			if q.x==0 and (q.y> -60 or abs(q.y+1200)<65 or abs(q.y+640)<64): continue
			if q.y>=-1510 and not gravel and rng.randf()<0.79:
				building(pos,angle+side*PI/2)
			else:
				for k in 5:
					tree(pos+right*side*rng.randf_range(-4,60)+Vector3(dir.x,0,dir.y)*rng.randf_range(-12,12),q.y< -1700)
	for i in [a,b]:
		block(world(i,-.12),Vector3(16.1,.226,16.1),asphalt,0,0,1)

func building(pos,angle):
	var basis = Basis(Vector3.UP,angle+PI)
	var levels = rng.randi_range(2,5)
	var tint = ["ddb892","d28a60","ebd5ae","afa89a","eab789"][rng.randi_range(0,4)]
	block(pos+Vector3.UP*(levels*1.6-.4),Vector3(18,levels*3.2+.8,13),tint,angle)
	block(pos+Vector3.UP*levels*3.2,Vector3(18.5,.3,13.5),"eed9ba",angle)
	block(pos+Vector3.UP*(levels*3.2+.8),Vector3(1.6,1.8,1.6),"517282",0,0,1)
	for i in levels:
		for k in [-6,-2,2,6]:
			var at = pos+basis*Vector3(k,1.55+i*3.2,6.52)
			if i==0:
				block(at,Vector3(3.5,2.96,.2),"53696c",angle)
				block(at+Vector3.UP*1.37,Vector3(3.9,.23,1.3),"ad4c34",angle)
			else:
				block(at,Vector3(1.65,1.78,.18),light_mat if rng.randf()<.22 else "364854",angle)
				block(at+basis*Vector3(0,-.87,.28),Vector3(2.3,.13,.8),"eed9ba",angle)
				block(at+basis*Vector3(0,0,.08),Vector3(.09,1.78,.07),"eed9ba",angle)
			if i==1 and k>0:
				block(at+basis*Vector3(0,-.54,.92),Vector3(3.7,.8,.2),tint,angle)

func tree(pos,pine):
	pos.y=height(pos.z)
	var h = rng.randf_range(3,6)
	block(pos+Vector3.UP*(h*.5-.3),Vector3(.45,h,.45),"644431",0,0,1)
	for i in 3:
		var s = h*(1.25-i*.21)
		var base = pos+Vector3.UP*h*(.78+.32*i)
		block(base,Vector3(s,h*(1.2 if pine else .61),s),["354734","4e643d","728149"][i],0,0,2 if pine else 3)

func garage():
	for s in [-1,1]:
		block(Vector3(5*s,2.6,0),Vector3(.32,5.5,17),"99725a")
		block(Vector3(4.8*s,.64,0),Vector3(.24,1.3,17),"2a5158")
		block(Vector3(3.9*s,3.7,0),Vector3(.18,.13,14),light_mat)
		for z in [-7,-3,1,5]:
			block(Vector3(4.72*s,2.1,z),Vector3(.3,4.4,.33),"384653")
			block(Vector3(3.9*s,.42,z),Vector3(1.3,.84,1.3),"343039",0,0,1)
		for z in range(-120,-10,8):
			block(Vector3(8.6*s,.16,z),Vector3(.55,.35,4),"eee2d5")
			block(Vector3(8.6*s,.16,z+4),Vector3(.55,.35,4),"bd4231")
	block(Vector3(0,4.8,0),Vector3(10.4,.32,17),"393740")
	block(Vector3(0,2.4,8.5),Vector3(10,5,.32),"ba8d6a")
	block(Vector3(0,.013,0),Vector3(9.7,.02,17),mat("59545a",.18,.35))
	shutter = box(self,Vector3(0,2.35,-8.3),Vector3(9.6,4.7,.18),"3e555e")
	label(shutter,"دروب    DZ",Vector3(0,0,.12),1.08)
	for s in [-1,1]:
		building(Vector3(s*18,0,-22),-s*PI/2)
		tree(Vector3(s*11,0,-42),false)
		tree(Vector3(s*12,0,-58),false)
	block(Vector3(9,2,-52),Vector3(.13,4,.13),"505764")
	block(Vector3(9,3.25,-52),Vector3(6,2,.2),"166351")
	label(self,"10    البويرة\nBOUIRA",Vector3(9,3.25,-51.86),.6)
	for x in [-8.1,8.1]:
		block(Vector3(x,2,-378),Vector3(.12,4,.12),"212830")
		block(Vector3(x,4,-378),Vector3(.64,1.7,.4),"1c2224")
		for k in 3:
			var lamp=mat(["fd301e","ffa833","41ed7f"][k],0,.41,.1).duplicate()
			signals.append(lamp)
			box(self,Vector3(x,4.5-.5*k,-377.77),Vector3(.38,.37,.06),lamp)
	for s in [-1,1]:
		block(Vector3(10.7*s,3,-640),Vector3(.8,6.3,85),"797674")
		for j in range(-678,-600,8):
			block(Vector3(7*s,5.9,j),Vector3(1.4,.2,1),light_mat)
	block(Vector3(0,6.6,-640),Vector3(34,1.3,85),"a39682")

func workshop():
	block(Vector3(-17,3,-1200),Vector3(2,6,45),"21696d")
	for i in 12:
		block(Vector3(-15.93,2.5,-1220+3.6*i),Vector3(.1,3,1.55),"e4984c",0,.55)
	block(Vector3(-15.82,3.1,-1200),Vector3(.1,2,14),"1e323a")
	label(self,"ورشة   •   ATELIER   10",Vector3(-15.72,3.1,-1200),1,PI/2)
	for s in [-1,1]:
		block(Vector3(8*s,2.7,-1200),Vector3(.35,5.4,.35),"203440")
	block(Vector3(0,5.6,-1200),Vector3(17,1.65,.34),"174948")
	label(self,"الورشة     /     ATELIER  10",Vector3(0,5.6,-1199.8),.77)

func lighting(d,dt):
	t+=dt
	for rotor in rotors:
		rotor.visible=rotor.position.distance_to(world(d.p))<radius+120
		if rotor.visible: rotor.rotate_z(dt*(.45 if d.weather!=4 else .78))
	var seconds=fmod(d.clock*3,24)
	for i in signals.size():
		signals[i].emission_energy_multiplier=4.0 if i%3==(0 if seconds<9 else 1 if seconds>21 else 2) else 0.0
	ridge.position=world(d.p)+Vector3(0,0,1300)
	if d.engine or t>0: shutter.position.y = move_toward(shutter.position.y,7.4,dt*2.5)
	for c in chunks: c[0].visible = c[1].distance_to(d.p)<radius
	var h = sin((d.clock/60.0-6.45)*PI/12)
	if d.clock<720: h=sin((d.clock/60.0-5.75)*PI/12)
	var day = smoothstep(-.13,.15,h)
	var cloud = [0,.45,.64,.78,.88,.61,.35,.76,.94][d.weather]*d.intensity
	var dir = Vector3(.36,h,-.94).normalized()
	sky_shader.set_shader_parameter("day",day)
	sky_shader.set_shader_parameter("sun",dir)
	sky_shader.set_shader_parameter("clouds",cloud)
	sun.look_at(-dir,Vector3.UP)
	sun.light_color = Color("ffb478").lerp(Color("fff6e5"),clampf(h*1.8,0,1))
	sun.light_energy = day*(1-cloud)*2.1
	env.fog_density = .00036+.009*(1-d.visibility)+(.005 if d.weather==5 else .00064*cloud)
	env.fog_light_color = Color("273352").lerp(Color("ffd3ac").lerp(Color("b4cad8"),maxf(h,cloud)),day)
	env.ambient_light_energy = .32+day*.74
	env.ambient_light_color = Color("879fcd").lerp(Color("f7e3d1"),day)
	light_mat.emission_energy_multiplier = 3.5-day*3
	asphalt.roughness = .86-.68*d.wet
	asphalt.albedo_color = Color("484851").lerp(Color("242836"),d.wet)
	if d.weather==7: asphalt.albedo_color=asphalt.albedo_color.lerp(Color("d1dce3"),.62*d.intensity)

# Cross sections define the hood, shoulders, belt line and roof.
func shell(root,sections,m):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last = []
	for s in sections:
		var z = s[0]
		var w = s[1]
		var a = s[2]
		var b = s[3]
		var ring = []
		for x in [Vector2(-w+.08,a),Vector2(-w,a+.075),Vector2(-w+.02,b-.075),Vector2(-w+.11,b),Vector2(w-.11,b),Vector2(w-.02,b-.075),Vector2(w,a+.075),Vector2(w-.08,a)]:
			ring.append(Vector3(x.x,x.y,z))
		for i in 8:
			var j = (i+1)%8
			if last:
				for v in [last[i],ring[i],ring[j],last[i],ring[j],last[j]]: st.add_vertex(v)
			if s==sections.front() or s==sections.back():
				for v in [Vector3(0,(a+b)/2,z),ring[i],ring[j]]: st.add_vertex(v)
		last = ring
	st.generate_normals()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mesh(root,st.commit(),Vector3.ZERO,m)

func vehicle(tint,id=0,hero=false,plate="10",spec={}):
	var car = Node3D.new()
	add_child(car)
	var body = mat(tint,.46,.24)
	var trim = mat("141824",.13,.5)
	var glass = mat("223344",.39,.12)
	var silver = mat("a6a9a5",.7,.3)
	var roof = [1.54,1.29,1.47,1.43,1.76,1.33,1.57,1.88,1.24,1.99][id%10]
	var rear = [1.63,.76,1.48,.87,.15,.67,1.57,1.79,.39,1.91][id%10]
	var length_scale = [1.,1.14,1.06,1.15,1.26,1.1,.83,1.16,1.07,1.2][id%10]
	if spec:
		length_scale=spec.wheelbase/2.568
		if spec.pack=="DZ_CARS":
			var code=int(spec.id.substr(1))
			roof+=((code*7)%9-4)*.023
			rear+=((code*11)%9-4)*.052
			if code in [6,22,34]: roof=2.1
			if code in [16,33,35,37]: rear=.24
			if code in [17,18,27,30,40]: roof=1.18
			if code in [10,11,15,21,28,29,30,38,39,40]:
				box(car,Vector3(0,1.19,1.88),Vector3(2.07,.06,.3),trim)
				for s in [-1,1]: box(car,Vector3(s*.61,1.05,1.87),Vector3(.045,.28,.08),trim)
			if code==24:
				box(car,Vector3(0,roof+.12,0),Vector3(.68,.21,.31),"f8b940")
				label(car,"TAXI",Vector3(0,roof+.12,.17),.14)
			if code in [7,8,19,20,35,36]:
				for s in [-1,1]:
					box(car,Vector3(.66*s,roof+.1,0),Vector3(.065,.11,1.45),trim)
			if code in [5,23,36]: rear=1.74
	car.scale = Vector3(1+(id%4)*.024,1,length_scale)
	shell(car,[[-2.03,.79,.25,.69],[-1.84,.91,.21,.79],[-.77,.94,.21,.91],[1.48,.94,.22,.96],[1.96,.88,.27,.9]],body)
	shell(car,[[-1.04,.85,.79,.94],[-.37,.748,.88,roof],[rear-.19,.744,.88,roof],[rear+.18,.855,.865,1.01]],glass)
	shell(car,[[-.43,.748,roof-.085,roof+.014],[rear-.13,.756,roof-.086,roof+.028]],body)
	var rubber = mat("17171d")
	var shade=mat("100f1a").duplicate()
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color=Color(0.018,.012,.025,.64)
	box(car,Vector3(0,.022,0),Vector3(1.83,.01,3.9),shade)
	var wheels = []
	var stop = mat("ff2722",.13,.23,1.1).duplicate()
	var head = mat("fff4cf",.14,.28,.15).duplicate()
	for side in [-1,1]:
		box(car,Vector3(side*.75,(roof+.91)/2,.13),Vector3(.12,roof-.9,.105),trim)
		box(car,Vector3(side*.767,(roof+.91)/2,rear),Vector3(.13,roof-.84,.135),body).rotation.x=-.52
		box(car,Vector3(side*.78,(roof+.9)/2,-.704),Vector3(.085,sqrt(pow(roof-.9,2)+.47),.085),body).rotation.x=.82
		box(car,Vector3(side*.96,.97,-.68),Vector3(.26,.135,.18),body)
		box(car,Vector3(side*.93,.29,0),Vector3(.08,.14,2.36),trim)
		box(car,Vector3(side*.93,.815,.17),Vector3(.045,.055,.21),silver)
		box(car,Vector3(side*.594,.633,-2.025),Vector3(.39,.13,.044),head)
		box(car,Vector3(side*.64,.73,1.975),Vector3(.423,.146,.07),stop)
		box(car,Vector3(side*.67,.737,2.014),Vector3(.25,.032,.014),mat("ffbd82",0,.4,1))
		for end in [-1,1]:
			var pivot = Node3D.new()
			car.add_child(pivot)
			pivot.position = Vector3(.846*side,.362,1.284*end)
			wheels.append(pivot)
			for k in 3:
				var cyl = CylinderMesh.new()
				cyl.height = [.248,.26,.269][k]
				cyl.top_radius = [.362,.246,.155][k]
				cyl.bottom_radius = cyl.top_radius
				cyl.radial_segments = 24
				cyl.rings = 1
				mesh(pivot,cyl,Vector3.ZERO,[rubber,silver,trim][k]).rotation.z=PI/2
			if hero:
				for i in 5:
					box(pivot,Vector3(.139*side,0,0),Vector3(.025,.4,.031),silver).rotation.x = i*PI/5
	box(car,Vector3(0,.43,1.97),Vector3(1.68,.125,.09),trim)
	box(car,Vector3(0,.59,2),Vector3(.64,.156,.045),"ffb42d")
	box(car,Vector3(0,.922,1.916),Vector3(1.65,.042,.074),body)
	box(car,Vector3(0,1.043,1.8),Vector3(.74,.032,.032),trim).rotation.z=.085
	box(car,Vector3(-.61,.241,1.958),Vector3(.24,.098,.157),silver)
	box(car,Vector3(-.61,.241,2.04),Vector3(.185,.067,.01),trim)
	box(car,Vector3(0,.807,1.99),Vector3(.105,.105,.036),silver).rotation.z=.785
	box(car,Vector3(0,.31,-2.02),Vector3(1.51,.16,.08),trim)
	if id%10 in [1,2,8]: box(car,Vector3(0,1.04,1.88),Vector3(1.87,.075,.31),trim)
	car.set_meta("flash",head)
	if hero:
		var l = label(car,"4125  126  "+plate,Vector3(0,.59,2.027),.084)
		l.modulate = Color.BLACK
		l.outline_size = 0
		car.set_meta("wheels",wheels)
		car.set_meta("stop",stop)
		car.set_meta("head",head)
		var beam = SpotLight3D.new()
		beam.position = Vector3(0,.74,-2.1)
		beam.rotation.x = -.14
		beam.spot_angle=35
		beam.spot_range=54
		beam.spot_attenuation=.6
		beam.light_color=Color("ffeabc")
		car.add_child(beam)
		car.set_meta("beam",beam)
	return car

func districts(d):
	for pair in [[26,"Lakhdaria  /  الأخضرية"],[28,"Aïn Bessem  /  عين بسام"],[33,"Sour El Ghozlane  /  سور الغزلان"],[10,"M’Chedallah  /  مشدالة"],[18,"Tikjda  /  تيكجدة"],[22,"Tilesdit  /  تلسديت"],[1,"CAFÉ 10  /  قهوة"]]:
		var at=world(d.nodes[pair[0]]+Vector2(11,-13))
		block(at+Vector3.UP*2,Vector3(.17,4,.17),"546369")
		block(at+Vector3.UP*3.7,Vector3(12,1.4,.22),"155554")
		label(self,pair[1],at+Vector3(0,3.7,.14),.64)
	for i in d.viewpoints:
		var at=world(d.nodes[i])
		for side in [-1,1]:
			block(at+Vector3(9*side,2.5,0),Vector3(.25,5,.25),mat("ffba47",0,.4,1.6))
	box(self,Vector3(1840,9,-2180),Vector3(630,.75,550),mat("267188",.22,.18))
	for i in 30:
		tree(Vector3(1490+rng.randf_range(-12,12),8,-2110+i*6),true)
	for x in [1382,2665]:
		var hill=box(self,Vector3(x,37.7,-2500),Vector3(286 if x<1500 else 1020,1.8,1202.54),"7e784d")
		hill.rotation.x=atan(.065)
	block(Vector3(575,7,-48),Vector3(2.2,15,2.2),"b8a584",0,0,1)
	block(Vector3(575,15,-48),Vector3(8,5,8),"f5d1ae",0,0,3)
	block(Vector3(575,18,-48),Vector3(8.3,1.3,8.3),"a5543a",0,0,2)
	block(Vector3(579,2,-64),Vector3(12,5,4),"d4a56c")
	block(Vector3(579,2,-66.1),Vector3(4.2,4,.24),"416993")
	for i in 7: tree(Vector3(510+i*8,0,-62),false)
	var a=d.nodes[23]
	var b=d.nodes[24]
	var dir=a.direction_to(b)
	var yaw=-dir.angle()-PI/2
	for i in range(2,14):
		var mid=world(a.lerp(b,i/16.0))
		for side in [-1,1]:
			block(mid+Basis(Vector3.UP,yaw)*Vector3(10.6*side,3,0),Vector3(.7,7,21),"6c645c",yaw)
		block(mid+Vector3.UP*6.5,Vector3(23,1,21),"706961",yaw)
		block(mid+Vector3.UP*5.95,Vector3(3,.15,.55),light_mat,yaw)

func intercity(a,b):
	var dir=a.direction_to(b)
	var yaw=-dir.angle()-PI/2
	var right=Vector3(-dir.y,0,dir.x)
	var count=ceili(a.distance_to(b)/92)
	for i in count:
		var p=a.lerp(b,float(i)/count)
		var q=a.lerp(b,float(i+1)/count)
		var mid=(world(p)+world(q))*.5
		var tilt=atan2(height(q.y)-height(p.y),p.distance_to(q))
		var span=world(p).distance_to(world(q))
		var desert=mid.z>11000
		block(mid-Vector3.UP*.14,Vector3(18,.28,span+.15),asphalt,yaw,tilt)
		block(mid-Vector3.UP*52,Vector3(430,103.6,span+2),"c78f50" if desert else "97845b",yaw,tilt)
		for s in [-1,1]:
			block(mid+Vector3.UP*.02+right*7.5*s,Vector3(.17,.02,span),"eee0bd",yaw,tilt)
			block(mid+right*10*s+Vector3.UP*.45,Vector3(.16,1,.19),"eee0bd",yaw)
			if desert:
				block(mid+right*s*rng.randf_range(40,120),Vector3(74,rng.randf_range(5,27),64),"d99a56",0,0,2)
			else: tree(mid+right*s*rng.randf_range(19,44),mid.z<0)
		for t2 in range(-3,4):
			block(mid+Vector3.UP*.017+Vector3(dir.x,tan(tilt),dir.y)*span*t2/7,Vector3(.17,.02,4),"eee0bd",yaw,tilt)

func services(d,atlas):
	for idx in atlas.service:
		var row=atlas.service[idx]
		var at=world(d.nodes[idx])
		block(at-Vector3.UP*.15,Vector3(28,.28,28),asphalt,0,0,1)
		for side in [-1,1]:
			block(at+Vector3(10*side,3.2,0),Vector3(.35,6.4,.35),"243440")
		block(at+Vector3.UP*6,Vector3(20,2.6,.3),"14524c")
		var title=row.code+"    "+row.ar+"\n"+row.town
		for face in [-1,1]:
			label(self,title,at+Vector3(0,6,.19*face),.77,0 if face==1 else PI)
		building(at+Vector3(24,0,22),PI/2)
		building(at+Vector3(-24,0,-24),-PI/2)

func lake_route(d):
	var teal = mat("1f6968",.21,.46)
	var trim = mat("ebd9ae",.15,.54)
	var lamp = mat("62ffdb",0,.45,2.6)
	var z = d.nodes[37].y
	var deck = height(z)
	# Three spans with twin pylons, fans of cables and luminous lane edges.
	for x in range(1530,2190,22):
		for side in [-1,1]:
			var centre=Vector3(x+11,deck,z+side*8.8)
			block(centre+Vector3.UP*.35,Vector3(22,.72,.46),teal)
			block(centre+Vector3.UP*.8,Vector3(22,.1,.18),trim)
			block(centre+Vector3.UP*.5,Vector3(3,.12,.52),lamp)
			block(centre-Vector3.UP,Vector3(22,1.9,.65),teal)
	for x in [1750,1970]:
		block(Vector3(x,deck+29,z),Vector3(4,1.8,23),teal)
		for side in [-1,1]:
			var foot=Vector3(x,deck,z+side*10.2)
			block(foot+Vector3.UP*9,Vector3(3.6,50,2.2),trim)
			block(foot+Vector3.UP*33,Vector3(3.7,1,2.3),lamp)
			for j in range(1,6):
				for direction in [-1,1]:
					var high=foot+Vector3.UP*(18+j*2)
					var low=foot+Vector3(19*j*direction,0,0)
					var cable=box(self,high.lerp(low,.5),Vector3(low.distance_to(high),.17,.17),trim)
					cable.rotation.z=atan2(high.y-low.y,high.x-low.x)
	for x in [1650,1850,2050]:
		var buoy=Vector3(x,10,-2115)
		block(buoy,Vector3(2,2,2),"d56037",0,0,1)
		block(buoy+Vector3.UP*1.5,Vector3(.32,1,.32),lamp)
	for i in 6:
		var base=Vector3(2520+i*72,0,-1690+i*125)
		if i<3: base.x-=140
		else: base.x+=150
		var h=33+i*2
		block(base+Vector3.UP*h*.5,Vector3(2.6,h,2.6),trim,0,0,3)
		block(base+Vector3.UP*h,Vector3(3,3,6),teal)
		var rotor=Node3D.new()
		add_child(rotor)
		rotor.position=base+Vector3(0,h,3.3)
		rotor.rotation.z=i*.9
		for n in 3:
			var arm=Node3D.new()
			rotor.add_child(arm)
			arm.rotation.z=TAU*n/3
			box(arm,Vector3(0,8,0),Vector3(1.12,16,.56),trim)
			box(arm,Vector3(0,16,0),Vector3(1.14,2,.58),"dd5732")
		rotors.append(rotor)
	for pair in [[37,"جسر السد   /   DAM RUSH"],[40,"دورة البويرة   /   TOUR"],[41,"حلبة الرياح   /   WIND FARM"],[44,"ضد الساعة   /   WESTBOUND"]]:
		var at=world(d.nodes[pair[0]])
		var facing=PI/2 if pair[0] in [37,40] else 0.0
		var basis=Basis(Vector3.UP,facing)
		for side in [-1,1]:
			block(at+basis*Vector3(side*9,3,0),Vector3(.4,6,.4),teal,facing)
			label(self,pair[1],at+basis*Vector3(0,6.4,side*.22),.66,facing if side==1 else facing+PI)
		block(at+Vector3.UP*6.4,Vector3(19,1.8,.38),teal,facing)
		block(at+Vector3.UP*5.5,Vector3(19,.11,.42),lamp,facing)

func market_street():
	# Bakery, striped awning, bread rack and family entrance.
	block(Vector3(15,3.7,-155),Vector3(10,7.4,16),"d6b984")
	block(Vector3(9.91,2,-155),Vector3(.18,3.5,12),"24414a")
	for z in [-160,-157,-154,-151]:
		block(Vector3(9.72,1.8,z),Vector3(.12,3,2.5),mat("f3be73",0,.4,.6))
	for i in 22:
		block(Vector3(9,3.9,-161+i*.56),Vector3(2.4,.2,.56),"aa442b" if i%2==0 else "fff3cb",0,0)
	block(Vector3(9.87,5,-155),Vector3(.22,1.8,13),"a4412d")
	label(self,"مخبزة الحومة     /     PAIN",Vector3(9.72,5,-155),.79,-PI/2)
	block(Vector3(8.9,.54,-151),Vector3(.95,1.08,2),"835339")
	for i in 8: block(Vector3(8.8,1.18,-151.82+i*.23),Vector3(.77,.16,.18),"edac54",0,0,1)
	block(Vector3(-223,3,-265),Vector3(8,6,13),"cbb79a")
	block(Vector3(-218.9,1.3,-265),Vector3(.2,2.6,2.4),"17666c")
	label(self,"دار العائلة",Vector3(-218.7,3.5,-265),.68,PI/2)
	for x in [-200,-160,-120,-80,-40]:
		block(Vector3(x,.038,-265),Vector3(1.25,.12,14),"e5b23f")
		for k in range(-6,7,2): block(Vector3(x,.108,-265+k),Vector3(.96,.024,1),"363b3f")
	for i in range(-2,3):
		var center=Vector3(-105+i*1.5,0,-210-i*3)
		block(center+Vector3.UP*1.4,Vector3(3,.27,3.7),"e65b34" if i%2==0 else "ffe8bf",-.48)
		block(center+Vector3.UP*2.9,Vector3(3.4,.23,4.1),"276c59",-.48)
		for side in [-1,1]: block(center+Vector3(0,1.4,side*1.4),Vector3(.11,3,.11),"704635")
	signpost(Vector3(-97,3,-205),1.09,"السوق   •   الطريق مسدود")
	signpost(Vector3(-113,3,-215),1.09+PI,"السوق   •   الطريق مسدود")
	signpost(Vector3(-16,2.6,-272),PI/2,"مهلًا   /   25")
	for at in [Vector3(8.45,0,-148),Vector3(-9.6,0,-38),Vector3(-8.5,0,-365)]:
		block(at+Vector3.UP*1.16,Vector3(.51,.78,.4),"efe0c4" if at.x>0 else "356b72",0,0,1)
		block(at+Vector3.UP*1.74,Vector3(.34,.39,.35),"b37954",0,0,1)
		for s in [-1,1]: block(at+Vector3(.13*s,.45,0),Vector3(.2,.89,.22),"29374c")
		block(at+Vector3.UP*1.95,Vector3(.38,.14,.38),"ffffff",0,0,1)
	var lamp=OmniLight3D.new()
	lamp.position=Vector3(1.8,3.8,-2)
	lamp.light_color=Color("ffe1ad")
	lamp.omni_range=10
	lamp.light_energy=1.75
	add_child(lamp)
	for i in 16: box(shutter,Vector3(0,-2.2+i*.29,.102),Vector3(9.5,.028,.025),"586c71")

func signpost(pos,angle,words):
	block(pos,Vector3(7,1.4,.2),"a53726",angle)
	label(self,words,pos+Vector3(sin(angle),0,cos(angle))*.15,.55,angle)
