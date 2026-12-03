extends Control
var time: float = 0.0
var scene_id: String = "counter"
var tex: Dictionary = {}
var active: bool = true
var show_mechanisms: bool = false
var backroom_open: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in ["counter","workbench","archive","memory"]:
		tex[key] = load("res://assets/art/"+key+".png")

func _process(delta: float) -> void:
	time += delta
	if active: queue_redraw()

func _draw() -> void:
	draw_texture_rect(tex.get(scene_id,tex["counter"]),Rect2(0,0,1280,720),false)
	if show_mechanisms: draw_mechanisms()
	if scene_id != "memory":
		var start = Vector2(68,56) if scene_id == "counter" else Vector2(44,56)
		if scene_id == "archive": start = Vector2(68,52)
		var wid = 356.0 if scene_id == "counter" else 276.0
		for i in range(40):
			var x = start.x + fmod(i*61.3,wid)
			var y = start.y + fmod(i*34.8+time*(170+i%4*27),290.0)
			draw_line(Vector2(x,y),Vector2(x-2,y+10),Color(0.7,0.84,0.9,0.23),1.0)
	else:
		for i in range(30):
			var x = 100+fmod(i*41.3,350)+sin(time*.4+i)*4
			var y = 150+fmod(i*33.2+time*5,400)
			draw_circle(Vector2(x,y),1.5,Color(1.0,.9,.7,.4))
	# Atmosphere is visual only; hotspots and text remain high-resolution.
	var glow = Color(1.0,.67,.26,.035+.005*sin(time*1.3))
	for r in range(240,20,-30): draw_circle(Vector2(634,205),float(r),glow)
	for edge in range(0,60,6):
		draw_rect(Rect2(edge,edge,1280-edge*2,720-edge*2),Color(0,0,0,.025),false,6)

func draw_mechanisms() -> void:
	if scene_id=="counter":
		draw_rect(Rect2(478,250,295,160),Color("#1f2526"))
		for i in range(6):
			var pos=Vector2(484+(i%3)*95,256+floori(i/3.0)*74)
			draw_rect(Rect2(pos,Vector2(89,68)),Color("#594c3b"))
			for y in [15,38,54]: draw_line(pos+Vector2(6,y),pos+Vector2(79,y+2),Color("#483f32"),2)
	elif scene_id=="workbench":
		draw_rect(Rect2(470,200,325,175),Color("#28333b"))
		draw_rect(Rect2(484,212,296,149),Color("#81928d"))
		for i in range(3):
			var center=Vector2(563+i*62,286)
			draw_circle(center,53,Color(.1,.16,.2,.22))
			draw_arc(center,49,.4+i,TAU+i,48,Color("#d8c8a4"),2)
			draw_circle(center,3,Color("#28333b"))
	elif scene_id=="archive":
		draw_rect(Rect2(535,358,250,116),Color("#413e33"))
		for i in range(5):
			draw_rect(Rect2(541+i*48,364,44,104),Color("#73664c") if i%2==0 else Color("#5c5544"))
			draw_line(Vector2(549+i*48,373),Vector2(551+i*48,458),Color("#484738"),2)
		draw_rect(Rect2(839,103,180,302),Color("#080f16"))
		draw_rect(Rect2(850,116,156,278),Color("#283c42"))
		for x in range(864,1000,22): draw_line(Vector2(x,122),Vector2(x,387),Color("#223037"),2)
		draw_circle(Vector2(882,258),7,Color("#d2b17a"))
		draw_circle(Vector2(994,164),9,Color("#639b9a"))
		if backroom_open:
			draw_rect(Rect2(1055,167,173,223),Color("#0c171d"))
			for x in range(1070,1220,24): draw_line(Vector2(x,174),Vector2(x,382),Color("#596b69"),3)
			draw_rect(Rect2(1070,300,141,14),Color("#a48858"))
