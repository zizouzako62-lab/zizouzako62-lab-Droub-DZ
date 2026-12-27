extends RefCounted

# Race time drives both capture and playback, so countdown and pause never
# advance the ghost. A bounded 10 Hz recording lives in the normal save.
const PERIOD = 0.1
const LIMIT = 9000
var records = {}
var reference = {}
var samples = PackedVector3Array()
var splits = PackedFloat32Array()
var delta = 0.0
var show_until = -1.0
var key = ""
var cut = false
var enabled = true

func start(event, pos, yaw):
	key = str(event)
	reference = records.get(key, {})
	samples = PackedVector3Array([Vector3(pos.x, pos.y, yaw)])
	splits = PackedFloat32Array()
	show_until = -1.0
	cut = false

func sample(time, pos, yaw):
	if samples.size() >= LIMIT:
		cut = true
		return
	if time + 0.00001 >= samples.size() * PERIOD:
		samples.append(Vector3(pos.x, pos.y, yaw))

func split(time):
	splits.append(time)
	var i = splits.size() - 1
	if reference and i < reference.splits.size():
		delta = time - reference.splits[i]
		show_until = time + 3.4

func finish(time, pos, yaw, car):
	if cut or (reference and time >= reference.time):
		return false
	samples.append(Vector3(pos.x, pos.y, yaw))
	records[key] = {"time": time, "car": car, "samples": samples, "splits": splits}
	return true

func pose(time):
	if not enabled or not reference or time >= reference.time:
		return null
	var frames = reference.samples
	var i = mini(floori(time / PERIOD), frames.size() - 2)
	var span = reference.time - i * PERIOD if i == frames.size()-2 else PERIOD
	var f = clampf((time - i * PERIOD) / maxf(span, 0.00001), 0.0, 1.0)
	var a = frames[i]
	var b = frames[i+1]
	var v = a.lerp(b, f)
	v.z = lerp_angle(a.z, b.z, f)
	return v

func restore(data):
	records.clear()
	if not data is Dictionary: return
	for id in data:
		if id not in ["3","9"]: continue
		var run = data[id]
		if not run is Dictionary or not run.get("time") is float: continue
		if not run.get("samples") is PackedVector3Array or not run.get("splits") is PackedFloat32Array: continue
		if not is_finite(run.time) or run.time <= 0 or run.samples.size() < 2 or run.samples.size() > LIMIT+1: continue
		if absf((run.samples.size()-2)*PERIOD - run.time) > PERIOD+0.001: continue
		if not run.get("car") is String or run.splits.size() > 32: continue
		var valid = true
		for point in run.samples:
			if not point.is_finite():
				valid = false
				break
		if valid: records[id] = run
