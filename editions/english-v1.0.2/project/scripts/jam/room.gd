extends Control
const ROOM=preload("res://assets/art/native/room.png")
const POINTS=[Vector2(178,260),Vector2(270,143),Vector2(78,141)]
const INK=Color("#101c21")
const GOLD=Color("#d4b77c")
signal focused(index: int)
signal activated(index: int)
signal focus_moved(strength: float)
var model: RefCounted
var interactive=false
var reduced_motion=false
var clock=0.0
var warm=0.0
var selected=0
var outside=false
var lights=true
var last_hover=-1
var last_touch=-1000

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
func point(index: int) -> Vector2: return POINTS[index]*size/Vector2(640,360)
func nearest(at: Vector2) -> int:
	var best=-1; var distance=118.0
	for i in range(3):
		var d=at.distance_to(point(i))
		if d<distance: best=i; distance=d
	return best
func _gui_input(event: InputEvent) -> void:
	if not interactive: return
	if event is InputEventMouseMotion:
		var index=nearest(event.position)
		focus_moved.emit(clampf(1.0-event.position.distance_to(point(index))/190.0,.3,1.0) if index>=0 else .25)
		if index>=0 and index!=last_hover:
			last_hover=index; focused.emit(index)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if event.device==-1 or Time.get_ticks_msec()-last_touch<180: return
		var index=nearest(event.position)
		if index>=0: activated.emit(index); accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		last_touch=Time.get_ticks_msec()
		var index=nearest(event.position)
		if index>=0: activated.emit(index); accept_event()
func _process(delta: float) -> void:
	if not reduced_motion: clock+=delta
	var target=float(model.match_count())/3 if model else 0.0
	warm=lerpf(warm,target,1-exp(-delta*3)); queue_redraw()
func _draw() -> void:
	if outside:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#0d2028"))
		for i in range(9):
			var y=size.y*.58+i*size.y*.05
			draw_line(Vector2(0,y),Vector2(size.x,y-25),Color("#243a43"),2,true)
		var door=Rect2(size.x*.34,size.y*.12,size.x*.26,size.y*.66)
		draw_rect(door.grow(9),Color("#293b3c")); draw_rect(door,Color("#152127"))
		draw_rect(Rect2(door.position+Vector2(18,19),Vector2(door.size.x-36,door.size.y*.34)),Color("#b59c66"))
		draw_circle(door.position+Vector2(door.size.x-20,door.size.y*.65),4,GOLD)
		return
	draw_texture_rect(ROOM,Rect2(Vector2.ZERO,size),false,Color(1,1,1,1) if lights else Color(.26,.30,.35,1))
	if model and model.round_index==0 and lights:
		var window=Rect2(Vector2(137,40)*size/Vector2(640,360),Vector2(166,153)*size/Vector2(640,360))
		for i in range(27):
			var p=window.position+Vector2(fposmod(i*37.3,window.size.x),fposmod(i*29.7+clock*19,window.size.y))
			draw_line(p,p+Vector2(-1,7),Color(.65,.84,.87,.18),1,true)
	if warm>.05 and lights:
		var cup=Vector2(310,274)*size/Vector2(640,360)
		draw_rect(Rect2(cup-Vector2(12,13),Vector2(24,24)),Color("#d1b88b"))
		draw_arc(cup+Vector2(13,-1),8,-PI*.6,PI*.6,20,Color("#d1b88b"),3,true)
		for i in range(3):
			var line=PackedVector2Array()
			for j in range(18):
				line.append(cup+Vector2(i*8-10+sin(j*.35+clock*.9+i)*3,-17-j*2))
			draw_polyline(line,Color(.91,.84,.67,warm*.33),1.3,true)
		var note=Rect2(Vector2(370,282)*size/Vector2(640,360),Vector2(68,34))
		draw_rect(note,Color(.82,.72,.53,warm*.8))
		for i in range(3): draw_line(note.position+Vector2(8,10+i*7),note.position+Vector2(53,10+i*7),Color(.2,.21,.18,warm*.45),1,true)
	if not interactive: return
	for i in range(3):
		var pos=point(i)
		var active=i==selected
		var radius=23.0+(sin(clock*2)*1.8 if active and not reduced_motion else 0)
		draw_circle(pos,radius,Color(.06,.11,.12,.82))
		draw_circle(pos,radius,GOLD if active else Color("#b0b7a7"),false,1.6,true)
		if model and int(model.kept[i])>=0:
			draw_arc(pos,radius+5,-PI*.5,PI*1.5,48,Color(GOLD,.6),1.5,true)
		for j in range(5):
			var height=(4+abs(sin(clock*3+j*.8+i))*7) if active and not reduced_motion else 4.0+j%2*4
			draw_line(pos+Vector2(j*5-10,-height*.5),pos+Vector2(j*5-10,height*.5),GOLD,1.7,true)
