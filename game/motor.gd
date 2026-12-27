extends AudioStreamPlayer
var phase=0.0
var whine=0.0
var horn_phase=0.0
var feedback=PackedFloat32Array()
var cursor=0
var voice
var noise=RandomNumberGenerator.new()

func _ready():
	if DisplayServer.get_name()=="headless": return
	feedback.resize(2700)
	var s=AudioStreamGenerator.new()
	s.mix_rate=22050
	s.buffer_length=.18
	stream=s
	play()
	voice=get_stream_playback()

func mix_motor(d,gas,horn,cockpit):
	if not voice: return
	var samples=voice.get_frames_available()
	var buffer=PackedVector2Array()
	buffer.resize(samples)
	var echo=absf(d.p.x)<11 and absf(d.p.y+640)<43
	var freq=d.rpm/60*(1.7+int(d.car.substr(1))%5*.14)
	var gain=(.068 if cockpit else .12) if d.engine or d.crank>0 else 0.0
	var wind=abs(d.speed)*(.00032 if cockpit else .00068)
	for i in samples:
		phase=fmod(phase+freq*TAU/22050,TAU*2)
		whine=fmod(whine+(760+800*d.turbo)*TAU/22050,TAU)
		horn_phase=fmod(horn_phase+402*TAU/22050,TAU)
		var motor=sin(phase)+.41*sin(2*phase)+.24*sin(phase*3.5)+.22*sin(phase*.5)
		var sample=gain*(motor*(1.4 if gas else .76)+.1*d.turbo*sin(whine))
		sample+=noise.randf_range(-1,1)*(wind+absf(d.slip)*.1+(.022 if d.weather in [2,3,4] else 0.0))
		if horn: sample+=.14*(sin(horn_phase)+.36*sin(horn_phase*2))
		if echo: sample+=feedback[cursor]*.48
		feedback[cursor]=sample
		cursor=(cursor+1)%feedback.size()
		buffer[i]=Vector2.ONE*sample
	voice.push_buffer(buffer)
