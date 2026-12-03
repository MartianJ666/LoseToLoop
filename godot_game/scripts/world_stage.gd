extends Control
const Geometry=preload("res://scripts/scene_geometry.gd")
var scene_id: String="counter"
var show_mechanisms: bool=false
var backroom_open: bool=false
var photo_found: bool=false
var day: int=1
var time: float=0
var content_bounds=Rect2(0,0,1280,720)
var pointer=Vector2(640,360)
var reduced_motion: bool=false
var effects_density: float=1.0
var personal_motive: bool=false
var memory_texture=preload("res://assets/art/memory.png")
const PAPER=Color("#bba989")
const BRASS=Color("#bca073")

func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not reduced_motion: time+=delta
	pointer=pointer.lerp(Vector2(640,360) if reduced_motion or OS.has_feature("mobile") else get_local_mouse_position(),1-exp(-delta*4))
	queue_redraw()

func poly(points: Array, color: Color) -> void:
	var polygon=PackedVector2Array()
	for p in points: polygon.append(Vector2(p[0],p[1]))
	draw_colored_polygon(polygon,color)

func object(name: String, color: Color) -> void:
	var shape=Geometry.polygon(name)
	var shadow=PackedVector2Array()
	for p in shape: shadow.append(p+Vector2(7,10))
	draw_colored_polygon(shadow,Color(0,0,0,.25))
	draw_colored_polygon(shape,color)
	var edges=shape.duplicate(); edges.append(shape[0])
	draw_polyline(edges,Color(1,.89,.67,.14),1,true)

func disc(center: Vector2, radius: float, label: Color) -> void:
	draw_circle(center+Vector2(4,5),radius,Color(0,0,0,.3))
	draw_circle(center,radius,Color("#0a1419"))
	for r in range(21,int(radius)-2,3): draw_circle(center,r,Color(.37,.49,.5,.13),false,1,true)
	draw_arc(center,radius*.88,-2.8,-2.0,36,Color(.52,.71,.72,.28),4,true)
	draw_arc(center,radius*.84,.7,1.1,20,Color(.82,.67,.4,.15),2,true)
	draw_circle(center,radius*.29,label)
	draw_circle(center,3,Color("#162328"))

func spines(rect: Rect2, rows: int=2) -> void:
	for row in range(rows):
		var y=rect.position.y+row*104
		draw_rect(Rect2(rect.position.x-9,y-4,rect.size.x+18,103),Color("#0e1c21"))
		var x=rect.position.x
		var i=0
		while x<rect.end.x-14:
			var width=9+posmod(i*7+row*3,15)
			var height=58+posmod(i*17+row*13,31)
			var colors=[Color("#435d5c"),Color("#716551"),Color("#4a535f"),Color("#624d4a"),Color("#677267")]
			draw_rect(Rect2(x,y+90-height,width,height),colors[(i+row)%5])
			draw_line(Vector2(x+3,y+94-height),Vector2(x+3,y+88),Color(1,.9,.7,.14),1)
			if i%4==0: draw_line(Vector2(x+4,y+54),Vector2(x+width-3,y+54),Color(.85,.8,.6,.35),2)
			x+=width+3; i+=1
		draw_rect(Rect2(rect.position.x-13,y+91,rect.size.x+26,10),Color("#3c3b32"))
		draw_line(Vector2(rect.position.x-13,y+91),Vector2(rect.end.x+13,y+91),Color(.73,.63,.42,.3),1)

func window_art(rect: Rect2) -> void:
	draw_rect(rect.grow(10),Color("#09141c"))
	draw_rect(rect,Color("#18313e") if day==1 else Color("#2a4047"))
	# Distant rain-lit windows have slower parallax than the room.
	for i in range(17):
		var x=rect.position.x+fmod(i*37.1,rect.size.x-14)
		var y=rect.position.y+60+fmod(i*21.4,rect.size.y-78)
		draw_rect(Rect2(x+pointer.x*.001,y,3+i%3,4),Color(.62,.72,.69,.08+float(i%3)*.035))
	for i in range(roundi(50*effects_density)):
		var x=rect.position.x+fmod(i*57.2,rect.size.x)
		var y=rect.position.y+fmod(i*28.8+time*(35+i%7*8),rect.size.y)
		draw_line(Vector2(x,y),Vector2(x-1,minf(y+9+i%8,rect.end.y)),Color(.64,.83,.89,.12),1,true)
	var cross=rect.position+rect.size*Vector2(.49,.55)
	draw_line(Vector2(cross.x,rect.position.y),Vector2(cross.x,rect.end.y),Color("#112029"),9)
	draw_line(Vector2(rect.position.x,cross.y),Vector2(rect.end.x,cross.y),Color("#112029"),8)
	draw_rect(rect,Color(.46,.58,.6,.28),false,1)
	for i in range(3):
		var x=rect.position.x+30+i*42+pointer.x*.002
		poly([[x,rect.position.y],[x+10,rect.position.y],[minf(x+119,rect.end.x),rect.end.y],[minf(x+78,rect.end.x),rect.end.y]],Color(.58,.7,.68,.025))

func desk(y: float, color: Color) -> void:
	draw_rect(Rect2(content_bounds.position.x,y,content_bounds.size.x,content_bounds.end.y-y),color)
	for row in range(ceili((content_bounds.end.y-y)/27.0)):
		var py=y+row*27
		draw_line(Vector2(content_bounds.position.x,py),Vector2(content_bounds.end.x,py),Color(0,0,0,.21),2)
		for j in range(5):
			var x=fmod(row*143+j*229,1280)
			draw_line(Vector2(x,py+5),Vector2(minf(1280,x+83+j*13),py+7),Color(.66,.53,.36,.07),1)
	draw_rect(Rect2(content_bounds.position.x,y,content_bounds.size.x,7),Color("#5d5544"))

func lamp() -> void:
	var center=Vector2(632,172)
	draw_line(Vector2(632,0),center-Vector2(0,18),Color("#111b1d"),4)
	poly([[596,145],[668,145],[683,172],[582,172]],Color("#777461"))
	draw_line(Vector2(585,174),Vector2(680,174),BRASS,3)
	poly([[590,177],[676,177],[898,575],[371,575]],Color(.83,.64,.34,.025))
	for r in range(270,30,-14): draw_circle(Vector2(633,364),r,Color(1,.72,.35,.007))

func paper_lines(start: Vector2, widths: Array, color: Color) -> void:
	for i in range(widths.size()): draw_line(start+Vector2(0,i*14),start+Vector2(widths[i],i*14+2),color,1.4,true)

func _draw() -> void:
	if scene_id=="counter" and not show_mechanisms:
		draw_texture_rect(preload("res://assets/art/native/room.png"),content_bounds,false)
		return
	if scene_id=="memory":
		var factor=maxf(content_bounds.size.x/memory_texture.get_width(),content_bounds.size.y/memory_texture.get_height())
		var target=memory_texture.get_size()*factor
		draw_texture_rect(memory_texture,Rect2(content_bounds.get_center()-target*.5,target),false,Color(.87,.82,.71))
		for i in range(9):
			var x=129+i*109+sin(time*.13+i)*3
			poly([[x,0],[x+16,0],[x+155,720],[x+80,720]],Color(.93,.84,.55,.017))
		return
	draw_rect(content_bounds,Color("#142127") if scene_id!="archive" else Color("#1b2625"))
	for y in range(0,450,38):
		draw_line(Vector2(0,y),Vector2(1280,y),Color(.55,.64,.61,.035),1)
	for x in range(0,1280,128): draw_line(Vector2(x,0),Vector2(x,440),Color(0,0,0,.06),1)
	match scene_id:
		"counter":
			window_art(Rect2(60,102,362,282))
			spines(Rect2(864,111,326,270),3)
			desk(444,Color("#3b352c"))
			lamp()
			object("无名包裹",Color("#807154"))
			if personal_motive:
				# An empty, wiped cup mark beside the parcel hints at an old habit.
				var ring=PackedVector2Array()
				for i in range(49): ring.append(Vector2(778,534)+Vector2(cos(i*TAU/48)*37,sin(i*TAU/48)*15))
				draw_polyline(ring,Color(.69,.67,.52,.26),2,true)
				draw_line(Vector2(731,560),Vector2(821,562),Color(.64,.61,.48,.13),5,true)
			poly([[175,464],[215,405],[460,446],[438,486],[306,453]],Color("#b09b76"))
			draw_line(Vector2(310,455),Vector2(311,620),Color("#b8a786"),8)
			disc(Vector2(287,537),58,Color("#b29967"))
			object("纸条",PAPER)
			paper_lines(Vector2(510,530),[122,113,68],Color("#766851"))
			object("柜台委托",Color("#aea48e"))
			draw_rect(Rect2(971,466,53,15),Color("#84918c"))
			paper_lines(Vector2(922,503),[143,136,94,146,70],Color("#79715e"))
			if show_mechanisms:
				object("柜台木板",Color("#292e29"))
				for i in range(6):
					var pos=Vector2(484+(i%3)*95,256+floori(i/3.0)*74)
					draw_rect(Rect2(pos,Vector2(89,68)),Color("#625740"))
					for y in [15,38,54]: draw_line(pos+Vector2(6,y),pos+Vector2(79,y+2),Color("#514a37"),1)
		"workbench":
			window_art(Rect2(54,110,283,241))
			spines(Rect2(873,110,318,187),2)
			desk(427,Color("#444136"))
			lamp()
			object("圆片锁扣",Color("#3b5155"))
			draw_rect(Rect2(484,217,296,147),Color("#647773"))
			for i in range(3):
				var center=Vector2(568+i*56,290)
				draw_circle(center,55,Color(.12,.19,.2,.26))
				draw_arc(center,51,.5+i,TAU+i,52,Color("#c4baa0"),1.5,true)
				draw_circle(center,3,Color("#28333b"))
			object("唱机",Color("#56605a"))
			draw_rect(Rect2(488,443,361,161),Color("#283537"))
			disc(Vector2(649,522),85,Color("#a99d7c"))
			draw_circle(Vector2(798,463),7,Color("#a2ae9f"))
			draw_line(Vector2(798,463),Vector2(789,555),Color("#bfc6b1"),4,true)
			draw_line(Vector2(789,555),Vector2(751,576),Color("#bfc6b1"),4,true)
			object("封套残页",Color("#a4977d"))
			paper_lines(Vector2(99,490),[192,125,159],Color("#726954"))
			draw_string(preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf"),Vector2(92,587),"33 ⅓",HORIZONTAL_ALIGNMENT_LEFT,-1,40,Color("#4e5148"))
			object("唱针盒",Color("#788782"))
			for i in range(5):
				draw_rect(Rect2(967+i*38,485,28,105),Color("#384b4c"))
				draw_line(Vector2(980+i*38,501),Vector2(977+i*38,573),Color("#c2c6b1"),2,true)
		"archive":
			window_art(Rect2(58,108,269,269))
			spines(Rect2(378,98,405,260),3)
			desk(395,Color("#323a34"))
			object("后室声控门",Color("#284244"))
			for x in range(855,1001,22): draw_line(Vector2(x,121),Vector2(x,446),Color("#1c3439"),2)
			draw_circle(Vector2(872,324),6,BRASS)
			draw_circle(Vector2(987,178),9,Color("#8aa691") if backroom_open else Color("#566967"))
			if backroom_open:
				object("后室升降机",Color("#10242b"))
				for x in range(1070,1220,24): draw_line(Vector2(x,180),Vector2(x,407),Color("#536e68"),3)
				draw_rect(Rect2(1070,317,141,11),BRASS)
			object("旧抽屉",Color("#736247"))
			for i in range(3):
				draw_rect(Rect2(66,429+i*57,411,49),Color("#847152"))
				draw_line(Vector2(245,451+i*57),Vector2(293,451+i*57),BRASS,4,true)
			object("账本",PAPER)
			paper_lines(Vector2(575,461),[168,147,156],Color("#776f56"))
			object("旧地板",Color("#635a43"))
			for i in range(1,5): draw_line(Vector2(552+i*40,545),Vector2(504+i*60,610),Color("#3c493d"),2,true)
			object("音乐盒",Color("#7e7253"))
			poly([[876,503],[1164,503],[1198,538],[859,538]],Color("#a6936d"))
			draw_rect(Rect2(875,548,303,50),Color("#344943"))
			disc(Vector2(1023,568),35,BRASS)
			if photo_found:
				object("旧照片",Color("#cabda0"))
				draw_texture_rect(memory_texture,Rect2(300,450,141,67),false,Color(.8,.8,.67))
	# The light responds subtly to the cursor, never moving the interaction geometry.
	var light=Vector2(632,327)+(pointer-Vector2(640,360))*.025
	for r in range(195,20,-18): draw_circle(light,r,Color(.85,.72,.45,.004))
	for edge in range(0,96,8): draw_rect(Rect2(edge,edge,1280-edge*2,720-edge*2),Color(0,0,0,.017),false,8)
