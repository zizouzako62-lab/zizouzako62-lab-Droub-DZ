extends SceneTree
func _init():
	call_deferred("check")

func check():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var ui=game.ui
	var d=game.d
	ui.show_menu("graphics")
	for i in 3:
		ui.choices[i+1].pressed.emit()
		assert(ui.pending==i)
		ui.rollback.pressed.emit()
		assert(ui.quality==i and ui.pending<0)
		ui.show_menu("graphics")
	ui.select_preset(0)
	ui._process(16)
	assert(ui.pending<0 and game.art.sun.shadow_enabled)
	game.action(KEY_M)
	ui.navigate(3)
	assert(d.p==Vector2.ZERO and d.race<0)
	game.action(KEY_G)
	ui.cycle(2)
	ui.select_car()
	assert(d.car=="F03")
	for name in ["pause","map","garage","country","packs","keys","graphics"]:
		ui.show_menu(name)
		await process_frame
	ui.close()
	game.action(KEY_I)
	for i in 60: game._physics_process(1.0/60)
	assert(d.engine)
	game.action(KEY_ESCAPE)
	var start=d.clock
	game._physics_process(1.0)
	assert(d.clock==start)
	ui.show_menu("keys")
	ui.listen(KEY_W)
	ui.bind_key(KEY_UP)
	assert(ui.bindings[KEY_W]==KEY_UP)
	ui.close()
	print("PASS menus, map, rollback and garage")
	quit()
