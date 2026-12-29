extends SceneTree
func _init():
	call_deferred("run")

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var ui=game.ui
	var d=game.d
	assert(game.menu=="home" and ui.version=="0.1.2" and ui.lang)
	var before=[d.credits,d.owned_cars.duplicate(),d.car,d.target,d.tune.duplicate(true),d.p]
	ui.show_menu("packs")
	for mode in ["model","region"]:
		if mode=="model": ui.open_models()
		else: ui.show_menu("region")
		for i in (40 if mode=="model" else 7):
			ui.store_cycle(1)
			var labels=ui.get_children().filter(func(x): return x is Label).map(func(x): return x.text)
			for line in ["PayPal — قريبًا","RedotPay — قريبًا","العملات الرقمية (Cryptocurrency) — قريبًا"]: assert(line in labels)
			assert(before==[d.credits,d.owned_cars,d.car,d.target,d.tune,d.p])
			await process_frame
	ui.show_menu("graphics")
	ui.select_preset(1)
	ui.override_setting("cap")
	assert(ui.pending==3)
	var limit=Engine.max_fps
	ui.select_preset(0)
	ui.select_preset(3)
	assert(Engine.max_fps==limit)
	ui.confirm()
	ui.show_menu("graphics")
	ui.override_setting("cap")
	ui._process(16.)
	assert(ui.quality==3 and Engine.max_fps==limit)
	ui.show_menu("fps")
	ui.change_counter(3)
	ui.close()
	assert(ui.quality==3 and ui.cfg.get_value("video","custom")[1]==limit)
	d.credits=9000
	ui.open_market()
	ui.buy_car()
	ui.buy_car()
	assert(d.credits==6240 and game.catalog.available(3,d))
	ui.open_garage()
	ui.upgrade()
	ui.manual(true)
	d.credits=0
	ui.manual(false)
	assert(d.credits==5740 and d.tune.get("F01")==1)
	ui.accept_job(0)
	d.p=d.nodes[47]
	d.engine=true
	d.interact_job()
	ui.show_menu("time")
	ui.set_clock(1140)
	for i in 9:
		ui.choose_weather(1)
		game._physics_process(.5)
		game._process(.5)
	assert(d.clock==1140 and d.job_time==0 and d.credits==5740)
	ui.close()
	game.action(KEY_X)
	assert(d.job==-1)
	print("PASS 47 store previews, custom recall and timeout, market ownership, manual slot, clock and job isolation")
	quit()
