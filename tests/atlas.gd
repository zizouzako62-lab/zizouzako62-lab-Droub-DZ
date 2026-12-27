extends SceneTree
func _init():
	var cat=preload("res://game/catalog.gd").new()
	for flag in [false,true]:
		cat.owned=["DZ_MAP_FULL"] if flag else []
		var atlas=preload("res://game/atlas.gd").new()
		var d=preload("res://game/drive.gd").new()
		atlas.build(d,cat)
		assert(atlas.ids.size()==(69 if flag else 1))
		for key in atlas.ids:
			d.target=atlas.ids[key]
			d.locate()
			assert(d.gps.back()==d.nodes[d.target] and d.distance>0)
		for e in d.events:
			for i in range(1,e.route.size()): assert(d.graph.are_points_connected(e.route[i-1],e.route[i]))
		print(atlas.ids.size()," connected hubs / ",d.events.size()," starts")
	print("PASS atlas")
	quit()
