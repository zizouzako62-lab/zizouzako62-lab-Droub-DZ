extends CanvasLayer

# Present a lightweight first frame before loading the 3D scene or compiling its shaders.
const GAME = "res://main.tscn"
var status: Label
var progress: ColorRect
var failed = false

func _ready():
	if DisplayServer.get_name()=="headless":
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	status = Label.new()
	progress = ColorRect.new()
	var bg=ColorRect.new()
	bg.color=Color("101924")
	bg.size=Vector2(1280,720)
	add_child(bg)
	var title=Label.new()
	title.text="DROUB   /   DZ   "+ProjectSettings.get_setting("application/config/version")
	title.position=Vector2(390,248)
	title.add_theme_font_size_override("font_size",54)
	title.add_theme_color_override("font_color",Color("ffbc5a"))
	add_child(title)
	var track=ColorRect.new()
	track.color=Color("283848")
	track.position=Vector2(390,362)
	track.size=Vector2(500,5)
	add_child(track)
	progress.color=Color("5ceccc")
	track.add_child(progress)
	status.position=Vector2(390,392)
	status.add_theme_font_size_override("font_size",19)
	add_child(status)
	await stage(45,"10    /    BOUIRA      •      Loading game")
	var scene=load(GAME) as PackedScene
	if not scene:
		fail_start("Game files unavailable")
		return
	await stage(210,"10    /    BOUIRA      •      Building roads and garage")
	var game=scene.instantiate()
	if not game:
		fail_start("Scene unavailable")
		return
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	await stage(435,"10    /    BOUIRA      •      Preparing first frame")
	queue_free()

func stage(width,message):
	status.text=message
	progress.size=Vector2(width,5)
	await RenderingServer.frame_post_draw

func fail_start(reason):
	failed=true
	progress.color=Color("ff7064")
	status.text=reason+"\nClose the game and download the full EXE again."

func _input(event):
	if failed and event.is_action_pressed("ui_cancel"):
		get_tree().quit()
