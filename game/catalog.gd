extends RefCounted
const CATALOGS = ["DZ_MAP_FULL","DZ_CARS"]
var cars = JSON.parse_string(FileAccess.get_file_as_string("res://data/cars.json"))
var wilayas = JSON.parse_string(FileAccess.get_file_as_string("res://data/wilayas.json"))
var owned = []
var conditions = ["Starter","Starter","Starter","Finish Houma Sprint","Finish Gravel Rally","Find blue door, then finish 3 different events","Finish Workshop Circuit","Finish Tikjda Climb","Finish Tilesdit TT","Visit all 3 viewpoints"]

func _init():
	if OS.is_debug_build():
		for item in CATALOGS:
			if ("--"+item) in OS.get_cmdline_user_args(): owned.append(item)

func contains(row):
	return row.get("pack",row.get("package"))=="FREE" or owned.has(row.get("pack",row.get("package")))

func available(i,d):
	if i>=10: return contains(cars[i])
	if cars[i].id in d.owned_cars: return true
	return [true,true,true,d.best.has("0"),d.best.has("4"),d.repairs.size()>=3,d.best.has("1"),d.best.has("2"),d.best.has("3"),d.views.size()>=3][i]

func index(id):
	for i in cars.size():
		if cars[i].id==id: return i
	return 0

func apply(d):
	var i=index(d.car)
	if not available(i,d):
		d.parked_id=d.car
		d.car="F01"
		d.p=Vector2.ZERO
		d.yaw=0
		d.locate()
	elif d.parked_id!="" and available(index(d.parked_id),d):
		d.car=d.parked_id
		d.parked_id=""
	d.stats=cars[index(d.car)].duplicate()
	var level=d.tune.get(d.car,0)
	d.stats.power+=.5*level
	d.stats.grip+=.025*level
	d.stats.top+=level*2
