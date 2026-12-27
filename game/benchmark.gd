extends Node
# Only launched with --benchmark. Uses a separate configuration and no player saves.
var m
var frames=[]
var last=0
var peak=0
var results=[]
var running=false

func click(control):
	var center=control.get_global_rect().get_center()
	var motion=InputEventMouseMotion.new()
	motion.position=center
	get_viewport().push_input(motion,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=center
		e.pressed=down
		get_viewport().push_input(e,true)
		await get_tree().process_frame

func snap(name2):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://"+name2+".png")

func run(game):
	m=game
	var d=m.d
	d.engine=true
	d.lights=2
	d.wet=1
	d.weather=2
	d.clock=1099
	d.speed=19
	d.rpm=4200
	d.gear=3
	m.art.shutter.position.y=7.4
	d.p=Vector2(0,-95)
	d.locate()
	m.ui.show_menu("graphics")
	await get_tree().process_frame
	await snap("graphics")
	for tier in 3:
		m.ui.show_menu("graphics")
		await get_tree().process_frame
		await click(m.ui.choices[tier+1])
		if m.ui.pending!=tier:
			push_error("Preset click failed")
			get_tree().quit(1)
			return
		await click(m.ui.rollback)
		if m.menu!="" or m.ui.quality!=tier:
			push_error("Confirmation failed")
			get_tree().quit(1)
			return
		frames=[]
		peak=0
		for section in ["street","pass"]:
			var mountain=section=="pass"
			var start=d.nodes[17] if mountain else Vector2(0,-95)
			var dir=start.direction_to(d.nodes[18]) if mountain else Vector2.UP
			d.yaw=dir.angle()+PI/2
			for n in 16:
				d.p=start+dir*n*1.6
				d.locate()
				m.age=n*.08
				await get_tree().process_frame
				if n==2: await snap(section+str(tier))
				var now=Time.get_ticks_usec()
				if n>=5:
					frames.append((now-last)*.001)
					peak=maxi(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
				last=now
		frames.sort()
		var row={"preset":tier,"gpu":RenderingServer.get_video_adapter_name(),"size":str(get_viewport().size),"renderer":RenderingServer.get_current_rendering_method(),"shadow":m.art.sun.shadow_enabled,"msaa":get_viewport().msaa_3d,"scale":get_viewport().scaling_3d_scale,"fps":1000*frames.size()/frames.reduce(func(a,b):return a+b),"low_1pct":1000/frames.back(),"ms":frames,"peak_reported_bytes":peak}
		print(JSON.stringify(row))
		results.append(row)
	FileAccess.open("user://benchmark.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	get_tree().quit()
