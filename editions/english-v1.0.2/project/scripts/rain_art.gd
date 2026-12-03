extends Control
const Geometry=preload("res://scripts/rain_geometry.gd")
var chapter: RefCounted
var mode: String="room"
var time: float=0
var pulse: float=0
const GOLD=Color("#d3a367")
const INK=Color("#19262c")
const PAPER=Color("#d9c7a3")
const NOTES=[0,2,1,3,2]
const ROOM=preload("res://assets/art/native/room.png")
const MEMORY=preload("res://assets/art/native/memory.png")
const BENCH=preload("res://assets/art/native/bench.png")
const PHOTO=preload("res://assets/art/native/archive-photo.png")
const FIGURE=preload("res://assets/art/native/door-figure.png")
const BODY=preload("res://assets/art/native/door-body.png")
const TIMBER=preload("res://assets/art/native/door-timber.png")
const WRAP=preload("res://assets/art/native/parcel-paper.png")
var memory_scene: AtlasTexture
var pixel_captions: Array=[]
var caption_transform=Transform2D.IDENTITY
var pointer=Vector2.ZERO
var entered: float=0

func _init() -> void:
	# The old memory SVG includes a solid-color matte around the illustration.
	# Extend the illustration's edges instead of reproducing that visible frame.
	memory_scene=AtlasTexture.new(); memory_scene.atlas=MEMORY
	memory_scene.region=Rect2(0,0,640,360); memory_scene.filter_clip=true

func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not chapter.host.preferences.reduced_motion: time+=delta
	entered=minf(1,entered+delta*2)
	var look=(get_local_mouse_position()-Vector2(640,360)).clamp(Vector2(-640,-360),Vector2(640,360))*Vector2(.002,.0015)
	pointer=Vector2.ZERO
	pulse=maxf(0,pulse-delta*3); queue_redraw()

func poly(points: Array,color: Color) -> void:
	var p=PackedVector2Array()
	for v in points: p.append(Vector2(v[0],v[1]))
	draw_colored_polygon(p,color)

func panel(r: Rect2,color: Color,radius: int=6) -> void:
	var style=StyleBoxFlat.new(); style.bg_color=color; style.set_corner_radius_all(0)
	style.border_color=Color(1,.9,.7,.16); style.set_border_width_all(1)
	draw_style_box(style,r)

func text(at: Vector2,value: String,font_size: int=20,color: Color=GOLD,width: float=-1.0,height: float=-1.0) -> void:
	pixel_captions.append({"at":caption_transform*at,"value":value,"font_size":font_size,"color":color,"width":width,"height":height})

func disc(c: Vector2,r: float,label_color: Color=GOLD) -> void:
	draw_circle(c+Vector2(5,8),r,Color(0,0,0,.35))
	draw_circle(c,r,Color("#101a20"))
	for groove in range(16,int(r)-4,8): draw_circle(c,groove,Color("#23596c"),false,4,false)
	draw_arc(c,r*.85,-2.7,-1.9,40,Color(.7,.84,.83,.28),4,false)
	draw_circle(c,r*.26,label_color); draw_circle(c,3.5,INK)

func wood(r: Rect2,color: Color=Color("#88563f")) -> void:
	panel(Rect2(r.position+Vector2(7,10),r.size),Color(0,0,0,.22),4)
	panel(r,color,3)
	draw_line(r.position+Vector2(2,2),Vector2(r.end.x-2,r.position.y+2),color.lightened(.18),4,false)
	draw_line(Vector2(r.end.x-2,r.position.y+3),r.end-Vector2(2,2),color.darkened(.26),4,false)
	for i in range(2,int(r.size.y),9):
		draw_line(r.position+Vector2(5,i),r.position+Vector2(r.size.x-5,i+sin(i)*2),Color(0,0,0,.09),4,false)

	for i in range(int(r.size.x*r.size.y/280)):
		var px=fmod(i*47.0+13,r.size.x-12)+6
		var py=fmod(i*29.0+7,r.size.y-8)+4
		var length=minf(4+i%19,r.size.x-px-3)
		draw_line(r.position+Vector2(px,py),r.position+Vector2(px+length,py),color.lightened(.14) if i%3==0 else color.darkened(.12),2,false)

func bell(c: Vector2,scale_value: float=1,untied: bool=false) -> void:
	var swing=sin(time*3)*.03 if untied and chapter.listening else 0.0
	set_art_transform(c,swing,Vector2.ONE*scale_value)
	var sprite=preload("res://assets/art/native/bell-free.png") if untied else preload("res://assets/art/native/bell-tied.png")
	draw_texture_rect(sprite,Rect2(-32,-72,64,176),false)
	set_art_transform(Vector2.ZERO)


func photo(r: Rect2) -> void:
	draw_rect(Rect2(r.position+Vector2(7,9),r.size),Color(0,0,0,.28))
	panel(r,Color("#d9c7a3"),2)
	if mode=="photo" and chapter.photo_back: return
	draw_texture_rect(PHOTO,r.grow(-12),false)
	for edge in range(4): draw_line(r.position+Vector2(8+edge*17,4),r.position+Vector2(19+edge*17,4),Color("#bcae91"),2,false)

func paper_fold(points: Array, shade: float) -> void:
	var vertices=PackedVector2Array(); var uv=PackedVector2Array()
	for point in points:
		var at=Vector2(point[0],point[1]); vertices.append(at)
		uv.append((at-Vector2(248,231))/Vector2(730,327))
	draw_polygon(vertices,PackedColorArray([Color(shade,shade,shade,1)]),uv,WRAP)
	var edge=vertices.duplicate(); edge.append(vertices[0])
	draw_polyline(edge,Color("#816f52"),2,false)

func paper_surface(r: Rect2,tint: Color) -> void:
	draw_rect(Rect2(r.position+Vector2(5,7),r.size),Color(0,0,0,.24))
	draw_texture_rect(WRAP,r,false,tint)
	draw_line(r.position+Vector2(3,3),Vector2(r.end.x-3,r.position.y+3),tint.lightened(.22),2,false)
	draw_line(Vector2(r.position.x+3,r.end.y-3),r.end-Vector2(3,3),tint.darkened(.25),2,false)

func sleeve(r: Rect2,closed: bool=false) -> void:
	paper_surface(r,Color("#9ca58e"))
	poly([[r.position.x,r.position.y],[r.get_center().x,r.position.y+25],[r.end.x,r.position.y]],Color("#44534a"))
	for side in [r.position.x+8,r.end.x-8]:
		draw_line(Vector2(side,r.position.y+28),Vector2(side,r.end.y-9),Color("#61705f"),2,false)
	if closed:
		draw_line(r.position+Vector2(9,29),Vector2(r.end.x-9,r.position.y+29),Color("#69745f"),2,false)
		paper_surface(Rect2(r.get_center()-Vector2(20,12),Vector2(40,24)),Color("#d8c7a3"))
		draw_circle(r.get_center(),5,Color("#986746"))

func seam_loupe() -> void:
	var r=Rect2(95,250,220,86) if chapter.loupe_expanded else Rect2(95,250,192,67)
	draw_rect(r,Color("#102129")); draw_rect(r,Color("#72877e"),false,2)
	var seam=chapter.inspected_seam
	var a=Geometry.seam_angle(seam)
	for side in range(2):
		var slot=posmod(seam-1+side,6)
		var id=int(chapter.model.pieces[slot])
		if id<0: continue
		for groove in range(4):
			var points=PackedVector2Array()
			for n in range(17):
				var u=float(n)/16
				var angle=a+lerpf(-.14,0,u) if side==0 else a+lerpf(0,.14,u)
				var delta=Geometry.piece_radius(165,groove,angle,int(chapter.model.rotations[id]))-165*(.32+groove*.16)
				points.append(Vector2(r.position.x+6+(side+u)*(r.size.x-12)*.5,r.position.y+12+groove*(r.size.y-25)/3+delta*1.8))
			draw_polyline(points,Color("#c6cdb2"),2,false)
	draw_line(Vector2(r.get_center().x,r.position.y+1),Vector2(r.get_center().x,r.end.y-1),Color(GOLD,.4),2,false)
	var tip=Vector2(420,389)+Vector2.from_angle(a)*145
	draw_arc(tip,13,0,TAU,24,GOLD,2,false)

func repair_preview() -> void:
	var id=chapter.held_piece if chapter.dragging else chapter.selected_piece
	if id<0: return
	var at=chapter.drag_position
	var target=chapter.target_sector(at)
	var center=Vector2(420,389)
	if target>=0:
		var fits=chapter.model.piece_fits(id,target)
		var tint=GOLD if fits else Color("#c18169")
		var outline=Geometry.sector_outline(center,165,id,int(chapter.model.rotations[id]))
		draw_colored_polygon(outline,Color(tint,.16))
		draw_polyline(outline,Color(tint,.8),2,false)
		if not fits:
			draw_polyline(Geometry.sector_outline(center,168,target),Color(PAPER,.45),2,false)
			return
		for groove in range(4):
			var line=PackedVector2Array()
			for n in range(27):
				var angle=Geometry.seam_angle(target)+TAU/6*n/26.0
				line.append(center+Vector2.from_angle(angle)*Geometry.piece_radius(165,groove,angle,int(chapter.model.rotations[id])))
			draw_polyline(line,Color(PAPER,.65),2,false)
	var slot=target if target>=0 else chapter.model.pieces.find(id)
	if slot<0: return
	for seam in [slot,posmod(slot+1,6)]:
		var direction=Vector2.from_angle(Geometry.seam_angle(seam))
		draw_line(center+direction*38,center+direction*167,Color(GOLD,.7),2,false)

func melody_position() -> int:
	if not chapter.listening or chapter.playback_kind!="first": return -1
	var p=chapter.host.audio.record_player
	if not is_instance_valid(p) or not p.playing: return -1
	var age=preload("res://scripts/audio_clock.gd").position(p)+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
	var starts=[.2,1.0,1.8,2.6,3.4,4.2,5.8]
	for i in range(6,-1,-1):
		if age>=starts[i] and age<starts[i]+.7: return i
	return -1

func scene_texture(texture: Texture2D,picture: Rect2) -> void:
	# Reflect edge scenery at the same pixel density, instead of stretching a thin strip.
	# Gameplay coordinates and the complete central picture stay unchanged.
	var bounds: Rect2=chapter.host.content_bounds.grow(5)
	var tex=texture.get_size()
	var ratio=tex/picture.size
	var xs=[bounds.position.x,picture.position.x,picture.end.x,bounds.end.x]
	var ys=[bounds.position.y,picture.position.y,picture.end.y,bounds.end.y]
	for row in range(3):
		for col in range(3):
			var dest=Rect2(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row])
			if dest.size.x<=0 or dest.size.y<=0: continue
			var span=dest.size*ratio
			var src=Rect2(Vector2(tex.x-span.x if col==2 else 0,tex.y-span.y if row==2 else 0),span)
			set_art_transform(dest.get_center(),0,Vector2(1 if col==1 else -1,1 if row==1 else -1))
			draw_texture_rect_region(texture,Rect2(-dest.size*.5,dest.size),src)
			set_art_transform(Vector2.ZERO)


func room() -> void:
	var m=chapter.model
	scene_texture(ROOM,Rect2(Vector2.ZERO,Vector2(1280,720)))
	draw_circle(Vector2(443,407),5,Color("#d6a75d"))
	draw_circle(Vector2(443,407),2,INK)
	draw_rect(Rect2(442,409,2,5),INK)
	for i in range(26):
		var x=294+fmod(i*41.7,273); var y=158+fmod(i*17.6+time*(19+i%5),156)
		draw_line(Vector2(x,y),Vector2(x-2,y+8),Color(.7,.86,.89,.12),4,false)
	if not m.has("lifted"):
		if chapter.motion=="lift":
			var lift=chapter.phase
			var y=lerpf(637,479,lift)
			wood(Rect2(570,y,181,119),Color("#dfa066"))
			draw_line(Vector2(658,y),Vector2(658,y+119),PAPER,5.0,false)
			poly([[541,y+115],[558,y+78],[568,y+76],[576,y+102],[586,y+119],[567,y+153]],Color("#9b8f75"))
			poly([[770,y+117],[763,y+83],[753,y+81],[746,y+104],[736,y+119],[753,y+153]],Color("#9b8f75"))
		else:
			parcel_edge()

	elif not m.has("parcel"):
		wood(Rect2(570,479,181,119),Color("#dfa066"))
		draw_line(Vector2(658,479),Vector2(658,598),PAPER,9.0,false)
	else:
		wood(Rect2(592,479,157,108),Color("#88563f")); panel(Rect2(615,498,111,68),Color("#f1c486"))
		if m.has("box"): wood(Rect2(615,584,112,32),Color("#423829"))
		photo(Rect2(790,469,123,111))
		panel(Rect2(976,492,127,76),PAPER,2); draw_line(Vector2(991,511),Vector2(1087,511),INK,1)
		if m.has("second") and not m.has("repaired"):
			disc(Vector2(1016,547),37,Color("#9e6e3f")); draw_line(Vector2(994,518),Vector2(1030,578),PAPER,1)
		if m.has("tag"): panel(Rect2(801,596,108,27),PAPER,1)
	if m.has("filed"):
		sleeve(Rect2(590,476,170,127),true)
		paper_surface(Rect2(797,590,119,35),Color("#d4c4a3"))
		draw_circle(Vector2(806,601),3,INK)
		draw_line(Vector2(815,602),Vector2(900,602),Color("#7b806a"),2,false)
	draw_texture_rect(preload("res://assets/art/native/ledger-stand.png"),Rect2(1108,496,104,111),false)
	bell(Vector2(191,162),.58,m.has("tag"))

func staff(r: Rect2,ids: Array,labels: bool=false) -> void:
	panel(r,Color("#d9c7a3"),2)
	# Only the boundary conditions survived on this torn sheet.
	for i in range(6): draw_line(r.position+Vector2(19,28+i*14),Vector2(r.end.x-19,r.position.y+28+i*14),Color("#9c937a"),2,false)
	draw_circle(r.position+Vector2(26,28),7,INK,false,2,false)
	draw_line(r.position+Vector2(26,28),r.position+Vector2(64,28),INK,3,false)
	draw_line(Vector2(r.end.x-64,r.position.y+98),Vector2(r.end.x-26,r.position.y+98),INK,3,false)
	poly([[r.end.x-30,r.position.y+93],[r.end.x-20,r.position.y+98],[r.end.x-30,r.position.y+103]],INK)
	poly([[r.position.x+93,r.position.y],[r.position.x+101,r.position.y+27],[r.position.x+90,r.position.y+49],[r.position.x+105,r.position.y+70],[r.position.x+99,r.end.y],[r.end.x-88,r.end.y],[r.end.x-99,r.position.y+83],[r.end.x-92,r.position.y+42],[r.end.x-100,r.position.y]],Color("#323c33"))

func book(slot: int,id: int,at: Vector2,selected: bool=false) -> void:
	var colors=[Color("#716953"),Color("#755948"),Color("#52685f"),Color("#5c6268"),Color("#827256")]
	wood(Rect2(at,Vector2(88,257)),colors[id])
	var ports=chapter.model.book_ports(id)
	if chapter.motion=="book_flip" and chapter.selected_book==slot and chapter.phase>.5: ports.reverse()
	for n in range(6): draw_line(at+Vector2(4,100+n*20),at+Vector2(84,100+n*20),Color(PAPER,.15),2,false)
	var left=at+Vector2(0,100+int(ports[0])*20)
	var right=at+Vector2(88,100+int(ports[1])*20)
	var points=PackedVector2Array([left,left+Vector2(20,0),at+Vector2(43,150),right-Vector2(18,0),right])
	draw_polyline(points,GOLD if slot<chapter.model.connected_books() else Color("#a7b3a2"),3,false)
	for p in [left,right]: draw_circle(p,4,Color("#182a2a")); draw_circle(p,2,GOLD)
	for n in [21,30,231]: draw_line(at+Vector2(11,n),at+Vector2(76,n),Color(PAPER,.32),2,false)
	text(at+Vector2(24,60),["雨","店","归","候","留"][id],20,PAPER)
	if selected:
		draw_line(at+Vector2(13,-8),at+Vector2(75,-8),GOLD,2,false)
		draw_line(at+Vector2(13,265),at+Vector2(75,265),GOLD,2,false)
	if chapter.motion=="book_flip" and chapter.selected_book==slot:
		draw_rect(Rect2(at.x+44-absf(cos(chapter.phase*PI))*42,at.y,absf(cos(chapter.phase*PI))*84,257),Color("#4e5549",.7))

func sector(c: Vector2,r: float,id: int,rotation_steps: int=0,ghost: bool=false) -> void:
	var start=id*TAU/6.0-PI/2+rotation_steps*TAU/6
	var points=PackedVector2Array([c])
	for i in range(19): points.append(c+Vector2.from_angle(start+i*TAU/108)*r)
	var color=Color("#1e353d") if id<3 else Color("#80552f")
	if ghost: color=Color(.15,.24,.25,.42)
	draw_colored_polygon(points,color)
	points.append(c); draw_polyline(points,Color(GOLD,.22),4,false)
	if ghost: return
	for g in range(4):
		var groove=PackedVector2Array()
		for j in range(27):
			var a=Geometry.seam_angle(id)+(TAU/6)*j/26
			var rr=Geometry.groove_radius(r,g,a)
			groove.append(c+Vector2.from_angle(a+rotation_steps*TAU/6)*rr)
		draw_polyline(groove,Color(.75,.79,.66,.6 if not ghost else .2),4,false)

func placed_sector(c: Vector2,r: float,slot: int,id: int) -> void:
	var start=slot*TAU/6-PI/2
	var points=PackedVector2Array([c])
	for i in range(19): points.append(c+Vector2.from_angle(start+i*TAU/108)*r)
	draw_colored_polygon(points,Color("#1e353d") if id<3 else Color("#80552f"))
	for g in range(4):
		var line=PackedVector2Array()
		for j in range(27):
			var angle=start+(TAU/6)*j/26
			var radius=Geometry.piece_radius(r,g,angle,int(chapter.model.rotations[id]))
			line.append(c+Vector2.from_angle(angle)*radius)
		draw_polyline(line,Color("#b1b7a0"),2,false)

func memory() -> void:
	var m=chapter.model
	if m.has("memory_exchange") and chapter.motion!="enter_door":
		memory_interior(); return
	var stage=float(m.route_step)
	if chapter.motion=="step": stage-=1-chapter.phase
	var z=.72+minf(3,stage)*.093333
	var pivot=Vector2(640,300)
	var shift=sin(chapter.phase*PI)*9 if chapter.motion in ["step","misstep"] else 0.0
	var crossing=chapter.phase if chapter.motion=="enter_door" else 0.0
	z+=crossing*.75
	scene_texture(memory_scene,Rect2(pivot-Vector2(640,300)*z+Vector2(0,shift),Vector2(1280,720)*z))
	if m.has("door"):
		set_art_transform(pivot-pivot*(1+crossing*.75)-crossing*Vector2(20,0),0,Vector2.ONE*(1+crossing*.75))
		# Hand and hinge share their coordinates with the inspection targets.
		var response=m.npc_last
		var movement=chapter.phase if chapter.motion.begins_with("npc_") else 1.0
		var previous=chapter.previous_npc if chapter.motion.begins_with("npc_") else response
		var lean=lerpf(16 if previous=="invite" else 0,16 if response=="invite" else 0,movement)
		var body=Rect2(576+lean,181,128,307)
		draw_texture_rect(BODY,body,false)
		# The coat cuff wraps the door edge, instead of hanging by a wall.
		var reach=movement if response=="yield" else 1-movement if previous=="yield" else 0.0
		var contact_phase=clampf(reach/.48,0,1)
		var release=clampf((reach-.48)/.52,0,1)
		var weight=sin(release*PI)*6
		var edge=Vector2(580+weight,304)
		# Door gives under the load only after the player's palm reaches it.
		draw_texture_rect(TIMBER,Rect2(566+weight,242,14,130),false)
		draw_line(Vector2(580+weight,242),Vector2(580+weight,372),Color("#a48c65"),2,false)
		var other_hand=edge+Vector2(27*release,-5+22*release)
		draw_line(Vector2(623+lean,261),other_hand+Vector2(15,-10),Color("#606b5b"),18,false)
		draw_line(other_hand+Vector2(15,-10),other_hand,Color("#b6aa8d"),12,false)
		for finger in range(3):
			var start=other_hand+Vector2(-5+finger*3,-6)
			draw_line(start,start+Vector2(-5*(1-release),10-5*release),Color("#d1c0a1"),2,false)
		if response=="yield" or (previous=="yield" and movement<1):
			var palm=Vector2(680,521).lerp(edge+Vector2(4,15),contact_phase)
			var wrist=palm+Vector2(25+release*5,33+release*8)
			var elbow=Vector2(750,600).lerp(Vector2(739,495),contact_phase)
			# Two tapered sleeve sections bend at the elbow; the hand bears the door.
			var upper=Vector2(829,618).lerp(Vector2(833,533),contact_phase)
			var fore_normal=(wrist-elbow).normalized().orthogonal()
			var upper_normal=(elbow-upper).normalized().orthogonal()
			draw_colored_polygon(PackedVector2Array([upper+upper_normal*24,elbow+upper_normal*19,elbow-upper_normal*19,upper-upper_normal*24]),Color("#2d4148"))
			draw_colored_polygon(PackedVector2Array([elbow+fore_normal*19,wrist+fore_normal*12,wrist-fore_normal*12,elbow-fore_normal*19]),Color("#344b52"))
			draw_line(elbow+fore_normal*13,wrist+fore_normal*7,Color("#4e6669"),3,false)
			draw_line(elbow-fore_normal*7,elbow-fore_normal*7+(wrist-elbow)*.18,Color("#21353d"),3,false)
			draw_line(wrist,palm,Color("#b9ad91"),15,false)
			draw_line(wrist+Vector2(7,4),wrist+Vector2(-7,-7),Color("#667f7b"),3,false)
			for finger in range(4):
				var start=palm+Vector2(finger*3-5,3)
				draw_line(start,start+Vector2(-2,-12-finger%2*3),Color("#c7baa0"),3,false)
		set_art_transform(Vector2.ZERO)
		bell(pivot+(Vector2(693,223)-pivot)*(1+crossing*.75),.62*(1+crossing*.75),false)
		if chapter.motion=="enter_door" and crossing>.76:
			# A passing jamb masks the change to the view from inside.
			draw_rect(Rect2(1280-(crossing-.76)/.24*1280,0,1280,720),Color("#403c2c"))
	else:
		for i in range(3):
			var p=PackedVector2Array(Geometry.ROUTE_POLYGONS[i])
			var mat=chapter.route_choices()[i]
			var tint=Color("#3d5544") if mat=="grass" else Color("#766550") if mat=="wood" else Color("#4b5146")
			draw_colored_polygon(p,tint)
			var r=Rect2(p[0],Vector2.ZERO)
			for point in p: r=r.expand(point)
			if mat=="grass":
				for n in range(49):
					var at=r.position+Vector2(19+fmod(n*37,r.size.x-37),11+fmod(n*17,r.size.y-18))
					draw_line(at,at+Vector2(sin(n)*6,-7-n%5),Color("#738362"),2,false)
			else:
				for n in range(1,5):
					var y=lerpf(p[0].y,p[3].y,n/5.0)
					draw_line(Vector2(lerpf(p[0].x,p[3].x,n/5.0),y),Vector2(lerpf(p[1].x,p[2].x,n/5.0),y),INK,3,false)
				if mat=="threshold": draw_line(p[3]+Vector2(0,7),p[2]+Vector2(0,7),Color("#132323"),9,false)
			# Previous footsteps remain on the same materials throughout the route.
			if i<m.route_step:
				var center=r.get_center()
				draw_rect(Rect2(center-Vector2(16,3),Vector2(9,20)),Color("#243331"))
				draw_rect(Rect2(center+Vector2(8,-13),Vector2(9,20)),Color("#243331"))
			if chapter.route_preview==i:
				draw_polyline(PackedVector2Array([p[0],p[1],p[2],p[3],p[0]]),Color(GOLD,.65),2,false)
		if chapter.motion=="step":
			var destination=Geometry.ROUTE_POLYGONS[maxi(0,m.route_step-1)][0]+Vector2(55,43)
			var shoe=Vector2(608,620).lerp(destination,chapter.phase)
			draw_rect(Rect2(shoe,Vector2(18,29)),Color("#28312b"))

func memory_interior() -> void:
	# The familiar shop connects this memory to the player's starting place.
	scene_texture(ROOM,Rect2(Vector2.ZERO,Vector2(1280,720)))
	draw_rect(chapter.host.content_bounds.grow(5),Color(.61,.52,.27,.12))
	wood(Rect2(-19,143,277,483),Color("#3b4438"))
	draw_rect(Rect2(-7,154,251,456),Color("#112931"))
	for i in range(94):
		var grain=Vector2(9+posmod(i*43,221),178+posmod(i*79,403))
		draw_line(grain,grain+Vector2(0,3+i%10),Color("#789080",.19 if i%3==0 else .10),2,false)
	for i in range(10):
		var x=7+i*23
		draw_line(Vector2(x,168),Vector2(x-6,248+i%3*19),Color("#667d7c",.48),2,false)
	for step in range(3):
		poly([[13+step*8,576-step*27],[225-step*7,576-step*27],[237-step*5,605-step*27],[2+step*5,605-step*27]],Color("#586151"))
	# The open panel, held edge and bell remain visible from the other side.
	var door=PackedVector2Array([Vector2(-7,154),Vector2(158,201),Vector2(158,610),Vector2(-7,610)])
	draw_polygon(door,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),TIMBER)
	poly([[7,176],[143,216],[143,428],[7,397]],Color("#293c39",.77))
	draw_line(Vector2(151,201),Vector2(151,604),Color("#d4a574",.48),4,false)
	for n in range(68):
		var x=9+posmod(n*31,135)
		var y=435+posmod(n*73,151)
		draw_line(Vector2(x,y),Vector2(x+2+n%7,y),Color("#c0ab7d",.17),2,false)
	for plank in range(4):
		var x=plank*37+8
		draw_line(Vector2(x,436+x*.2),Vector2(x,589),Color("#b2a380"),2,false)
		draw_line(Vector2(x+3,449+x*.2),Vector2(x+3,580),Color("#403f32"),2,false)
	for at in [Vector2(16,186),Vector2(135,220),Vector2(16,580),Vector2(135,587)]: draw_circle(at,2,GOLD)
	draw_circle(Vector2(143,493),5,GOLD)
	bell(Vector2(213,220),.73,false)
	draw_texture_rect(BODY,Rect2(12,259,139,332),false)
	for y in [370,390,411,435,457]: draw_circle(Vector2(107,y),2,Color("#a8a98d",.7))
	draw_line(Vector2(94,347),Vector2(91,484),Color("#b7b69a",.43),2,false)
	draw_line(Vector2(85,349),Vector2(72,479),Color("#1d3938",.85),3,false)
	draw_line(Vector2(47,288),Vector2(69,285),Color("#d0ba93",.56),2,false)
	draw_line(Vector2(83,354),Vector2(131,409),Color("#606b5b"),18,false)
	draw_line(Vector2(131,409),Vector2(157,411),Color("#b8ad91"),12,false)
	for finger in range(3): draw_line(Vector2(155+finger*3,405),Vector2(155+finger*3,418),Color("#d1c0a1"),2,false)
	# Ink-dark shelving gives the reflection a readable resting place.
	draw_rect(Rect2(777,268,421,323),Color(.035,.07,.075,.75))

func backdrop() -> void:
	var bounds=chapter.host.content_bounds.grow(5)
	match mode:
		"shelf":
			draw_rect(bounds,Color("#182a2a"))
			for i in range(11):
				var x=55+i*116
				draw_rect(Rect2(x,166,80,445),Color("#233638") if i%2==0 else Color("#203230"))
				draw_line(Vector2(x+12,174),Vector2(x+12,601),Color(.55,.63,.5,.09),4,false)
			for y in [192,548,611]:
				draw_rect(Rect2(45,y,1190,12),Color("#645644"))
				draw_rect(Rect2(45,y+12,1190,9),Color(0,0,0,.22))
			panel(Rect2(78,182,350,337),Color("#34413a"),4)
		"cabinet":
			draw_rect(bounds,Color("#23221f"))
			for x in [49,965,1140]:
				draw_rect(Rect2(x,167,17,452),Color("#66533a"))
			for y in [178,322,469,605]:
				draw_line(Vector2(52,y),Vector2(1223,y),Color("#453e30"),4,false)
			poly([[0,615],[1280,615],[1131,178],[1065,178]],Color(.65,.47,.23,.07))
		"repair":
			draw_rect(bounds,Color("#13252c"))
			panel(Rect2(91,181,1110,438),Color("#234149"),12)
			for x in range(107,1190,26): draw_line(Vector2(x,195),Vector2(x,601),Color(.54,.76,.72,.09),4,false)
			for y in range(195,610,26): draw_line(Vector2(106,y),Vector2(1183,y),Color(.54,.76,.72,.09),4,false)
			for x in range(112,1190,13): draw_line(Vector2(x,611),Vector2(x,604 if x%26==8 else 608),Color(.70,.78,.66,.35),4,false)
			panel(Rect2(688,203,477,352),Color(.025,.08,.10,.44),16)
		"player":
			draw_rect(bounds,Color("#202028"))
			panel(Rect2(112,183,666,433),Color("#36343b"),18)
			for i in range(8): draw_arc(Vector2(409,390),180+i*9,0,TAU,96,Color(.62,.53,.50,.06),4,false)
			panel(Rect2(821,197,352,415),Color("#302d2e"),8)
			for y in range(213,603,8): draw_line(Vector2(835,y),Vector2(1159,y),Color(0,0,0,.10),4,false)
		"bell":
			draw_rect(bounds,Color("#142b34"))
			for x in [92,222,1064,1184]: draw_line(Vector2(x,166),Vector2(x-56,612),Color(.55,.73,.79,.09),4,false)
			poly([[292,172],[852,172],[719,615],[156,615]],Color(.51,.70,.70,.05))
		"letter","ledger","photo","notes":
			draw_rect(bounds,Color("#26332e"))
			for x in range(-200,1600,70): draw_line(Vector2(x,165),Vector2(x+200,622),Color(.55,.62,.47,.065),4,false)
			poly([[144,176],[1156,188],[1123,617],[163,607]],Color(.05,.08,.06,.28))
		"file","ending":
			draw_rect(bounds,Color("#353830"))
			for x in range(70,1260,37): draw_line(Vector2(x,174),Vector2(x,613),Color(.79,.72,.49,.06),4,false)
			poly([[38,175],[412,175],[774,621],[277,621]],Color(.93,.79,.45,.08))
		_:
			scene_texture(BENCH,Rect2(-3,-2,1286,724))
			if mode=="box":
				panel(Rect2(178,187,551,418),Color(.13,.13,.10,.42),32)
				for i in range(4): draw_arc(Vector2(451,405),202+i*6,.13,PI-.13,72,Color(.71,.57,.35,.07),4,false)
	# Consistent chrome distinguishes the scene from navigation, while each surface is unique.
	draw_rect(Rect2(bounds.position.x,bounds.position.y,bounds.size.x,155-bounds.position.y),Color("#101e25"))
	draw_rect(Rect2(bounds.position.x,630,bounds.size.x,bounds.end.y-630),Color("#0e1a20"))
	draw_line(Vector2(bounds.position.x,630),Vector2(bounds.end.x,630),Color(.77,.69,.49,.2),4,false)

func _draw() -> void:
	pixel_captions.clear(); caption_transform=Transform2D.IDENTITY
	if chapter==null: return
	var m=chapter.model
	draw_rect(chapter.host.content_bounds.grow(5),Color("#122126"))
	if mode=="room": room(); return
	if mode=="intro":
		room()
		draw_rect(chapter.host.content_bounds.grow(5),Color("#111b1c",.45))
		for i in range(20): draw_rect(Rect2(0,266+i*16,830-i*13,17),Color("#151c1c",.83))
		draw_line(Vector2(100,319),Vector2(164,319),Color("#d3a367"),2,false)
		return
	if mode=="memory": memory(); return
	backdrop()
	match mode:
		"parcel":
			var open_amount=chapter.phase if chapter.motion=="unwrap" else 1.0 if m.has("parcel") else chapter.parcel_pull if m.parcel_step==2 else 0.0
			draw_rect(Rect2(255,244,730,327),Color(0,0,0,.25))
			draw_texture_rect(WRAP,Rect2(248,231,730,327),false)
			disc(Vector2(426,391),111); photo(Rect2(590,276,172,146)); wood(Rect2(781,358,144,154))
			var left=lerpf(608,248,open_amount); var right=lerpf(608,978,open_amount)
			paper_fold([[248,231],[left,lerpf(231,184,open_amount)],[left,lerpf(558,602,open_amount)],[248,558]],.92)
			paper_fold([[right,lerpf(231,196,open_amount)],[978,231],[978,558],[right,lerpf(558,605,open_amount)]],.82)
			if open_amount<.5:
				draw_line(Vector2(266,250),Vector2(590,393),Color("#c6b18b"),2,false)
				draw_line(Vector2(962,250),Vector2(629,393),Color("#b7a07a"),2,false)
				draw_line(Vector2(264,542),Vector2(590,399),Color("#927e5d"),2,false)
				draw_line(Vector2(960,542),Vector2(629,399),Color("#927e5d"),2,false)
			if m.parcel_step<2 and not m.has("parcel"):
				var p=chapter.phase if chapter.motion in ["cord_end","cord_loop"] else chapter.parcel_pull
				if m.parcel_step==0:
					var cord=Color("#d9c7a3")
					draw_line(Vector2(610,231),Vector2(610,558),cord,3,false)
					# The cross tie leaves with the free end; it cannot reappear in step 2.
					cord.a=1-p
					draw_line(Vector2(248,342),Vector2(978,342),cord,3,false)
					draw_arc(Vector2(610,342),17+4*p,-.2,5.7,30,Color(Color("#ebe0bd"),1-p),3,false)
					draw_line(Vector2(610,342),Vector2(641+104*p,356),Color("#ebe0bd"),3,false)
				else:
					# Only the loosened loop remains. Pull it down as a single piece.
					var offset=Vector2(0,98*p)
					var cord=Color(Color("#d9c7a3"),1-p)
					draw_line(Vector2(610,231)+offset,Vector2(610,558)+offset,cord,3,false)
					draw_arc(Vector2(637,347)+offset,27,-.4,4.8,30,cord,3,false)
					draw_line(Vector2(637,372)+offset,Vector2(673,362)+offset,cord,3,false)
				text(Vector2(270,523),"小心受潮",18,Color("#55472f"))
			elif not m.has("parcel"):
				draw_line(Vector2(808,580),Vector2(993,571),Color("#d9c7a3"),3,false)
				draw_arc(Vector2(865,573),28,.1,4.7,32,Color("#d9c7a3"),3,false)
				poly([[260,231],[608,231],[608,246],[569,255]],Color("#c7af89"))
			if m.has("parcel"):
				panel(Rect2(797,530,203,67),Color("#d9c7a3"),1)
				text(Vector2(813,558),"唱完以后",17,INK)
				text(Vector2(813,582),"再多留一会儿",17,INK)
		"box":
			var f=chapter.face
			var turn=chapter.phase if chapter.motion=="turn" else 0.0
			if chapter.motion=="turn" and turn>.5: f=posmod(chapter.previous_face+int(chapter.book_moves[0]),6)
			var squeeze=1.0-absf(sin(turn*PI))*.65
			set_art_transform(Vector2(451,385),0,Vector2(squeeze,1))
			poly([[-151,-100],[149,-100],[216,-162],[-84,-162]],Color("#9e845c"))
			poly([[149,-100],[216,-162],[216,92],[149,161]],Color("#534630"))
			wood(Rect2(-151,-100,300,261),Color("#846340"))
			panel(Rect2(-119,-68,236,174),Color("#a88a5f"),12)
			for i in range(10): draw_line(Vector2(-109,-59+i*16),Vector2(105,-59+i*16),Color(.24,.18,.10,.07),4,false)
			text(Vector2(-40,25),["Do","Re","Mi","Sol","La","Do↑"][f],32,INK)
			for corner in [Vector2(-129,-80),Vector2(125,-80),Vector2(-129,135),Vector2(125,135)]:
				draw_circle(corner,3,GOLD); draw_line(corner-Vector2(2,0),corner+Vector2(2,0),INK,4,false)
			draw_circle(Vector2(-2,0),70,Color(1,.9,.7,pulse*.22))
			set_art_transform(Vector2.ZERO)
			var drawer=chapter.phase if chapter.motion=="drawer" else 1.0 if m.has("box") else 0.0
			wood(Rect2(340,517,240,23),Color("#403729"))
			if drawer>0:
				wood(Rect2(353,517,250,74*drawer),Color("#292923"))
				var y=520+34*drawer
				draw_circle(Vector2(418,y),13,GOLD,false,4)
				draw_line(Vector2(430,y),Vector2(515,y),GOLD,5); draw_line(Vector2(500,y),Vector2(500,y+15),GOLD,5)
				wood(Rect2(353,517+74*drawer,250,13),Color("#665036"))
			for i in range(7):
				draw_line(Vector2(343+i*32,509),Vector2(361+i*32,509),GOLD if i<m.knock.size() else Color("#282b24"),4,false)
				if melody_position()==i:
					draw_circle(Vector2(352+i*32,509),12,Color(GOLD,.26))
					text(Vector2(347+i*32,490),str(i+1),16,PAPER)
		"cabinet":
			wood(Rect2(247,225,665,354),Color("#67563e"))
			draw_rect(Rect2(274,246,608,310),Color("#101c20"))
			if m.has("score") or chapter.motion=="cabinet": staff(Rect2(347,305,339,127),[2,0,4,1,3])
			var opened=chapter.phase if chapter.motion=="cabinet" else 1.0 if m.has("score") else 0.0
			var w=298*(1-opened*.94)
			wood(Rect2(274,246,w,310),Color("#7e694b")); wood(Rect2(882-w,246,w,310),Color("#7e694b"))
			if opened<.7:
				draw_circle(Vector2(882-w+28,403),15,INK); draw_rect(Rect2(877-w+28,407,10,22),INK)
				if chapter.motion=="cabinet":
					draw_line(Vector2(882-w+28,403),Vector2(882-w+85,403+sin(opened*PI)*12),GOLD,4,false)
		"shelf":
			if m.has("score"): staff(Rect2(95,234,330,137),[])
			wood(Rect2(454,220,664,350),Color("#192e31"))
			for i in range(5):
				if chapter.motion=="shelf" and i>=3: continue
				var at=Vector2(491+i*114,254)
				if chapter.motion=="books" and i in chapter.book_moves:
					var other=int(chapter.book_moves[1]) if i==chapter.book_moves[0] else int(chapter.book_moves[0])
					at.x=lerpf(at.x,491+other*114,chapter.phase)
					at.y-=sin(chapter.phase*PI)*(33 if i==chapter.book_moves[0] else -15)
				book(i,int(m.books[i]),at,chapter.selected_book==i)
			if chapter.motion=="shelf":
				var k=chapter.phase
				wood(Rect2(907-95*k,253-27*k,185+120*k,263+18*k),Color("#72644d"))
				panel(Rect2(925-95*k,268-27*k,149+120*k,231+18*k),Color("#c1b192"))
				disc(Vector2(1001-60*k,385),55+28*k,Color("#a2703d"))
			wood(Rect2(454,514,664,20)); draw_circle(Vector2(1100,394),9,GOLD if m.has("shelf") else Color("#626554"))
			if m.has("score") and chapter.motion!="shelf":
				draw_circle(Vector2(470,354),6,GOLD,false,2,false)
				if m.book_ports(int(m.books[0]))[0]==0: draw_line(Vector2(476,354),Vector2(491,354),GOLD,2,false)
				for i in range(4):
					var a=m.book_ports(int(m.books[i])); var b=m.book_ports(int(m.books[i+1]))
					if a[1]==b[0]: draw_line(Vector2(579+i*114,354+int(a[1])*20),Vector2(605+i*114,354+int(a[1])*20),GOLD if i+1<m.connected_books() else Color("#788c82"),2,false)
				draw_line(Vector2(1035,454),Vector2(1098,454),GOLD if m.has("shelf") else Color("#788c82"),2,false)
			if m.has("second"): disc(Vector2(271,499),81,Color("#a2703d"))
		"repair":
			draw_circle(Vector2(420,389),170,Color("#101d21"))
			for i in range(6):
				if m.pieces[i]<0: sector(Vector2(420,389),165,i,0,true)
				else: placed_sector(Vector2(420,389),165,i,int(m.pieces[i]))
			if chapter.motion in ["test_record","record_jam"]:
				var end=TAU if chapter.motion=="test_record" else fposmod(Geometry.seam_angle(maxi(0,chapter.trial_seam))+PI/2,TAU)
				var angle=-PI/2+end*chapter.phase
				var tip=Vector2(420,389)+Vector2.from_angle(angle)*115
				draw_line(tip,tip+Vector2(33,-32),PAPER,3,false)
				draw_circle(tip,4,GOLD)
			if chapter.trial_seam>=0 and not m.has("repaired") and m.has("loosened"):
				var tip=Vector2(420,389)+Vector2.from_angle(Geometry.seam_angle(chapter.trial_seam))*137
				draw_arc(tip,10,0,TAU,20,GOLD,2,false)
			if not m.has("loosened"):
				for i in range(6):
					if not m.clean_seams[i]:
						var direction=Vector2.from_angle(Geometry.seam_angle(i))
						var trace=chapter.clean_trace[i]
						var cleared=float(trace[1])-float(trace[0])>2
						if cleared:
							if trace[0]>42: draw_line(Vector2(420,389)+direction*42,Vector2(420,389)+direction*trace[0],Color("#b5a98c"),5,false)
							if trace[1]<166: draw_line(Vector2(420,389)+direction*trace[1],Vector2(420,389)+direction*166,Color("#b5a98c"),5,false)
						else: draw_line(Vector2(420,389)+direction*42,Vector2(420,389)+direction*166,Color("#b5a98c"),5,false)
			else:
				if not m.has("repaired"): seam_loupe()
				if not m.has("repaired"): repair_preview()
				for i in range(6):
					if m.pieces.has(i): continue
					var c=chapter.tray_center(i)
					if chapter.dragging and chapter.held_piece==i: continue
					if chapter.motion=="rotate" and chapter.selected_piece==i:
						set_art_transform(chapter.tray_center(i,chapter.phase),chapter.phase*TAU/6)
						sector(Vector2.ZERO,89,i,int(m.rotations[i])); set_art_transform(Vector2.ZERO)
					else: sector(c,89,i,int(m.rotations[i]))
					if chapter.selected_piece==i: draw_polyline(Geometry.sector_outline(c,93,i,int(m.rotations[i])),Color(GOLD,.75),2,false)
				if chapter.dragging and chapter.held_piece>=0:
					var id=chapter.held_piece
					var grab=chapter.held_from-chapter.tray_center(id) if not m.pieces.has(id) else Vector2.ZERO
					sector(chapter.drag_position-grab,89,id,int(m.rotations[id]))
			if not m.has("loosened"):
				var tool=Vector2(846,469)
				if chapter.cleaning and chapter.dragging: tool=chapter.drag_position
				if chapter.motion=="glue": tool=Vector2(420,389)+Vector2.from_angle(chapter.phase*TAU)*103
				poly([[tool.x,tool.y],[tool.x+71,tool.y-22],[tool.x+99,tool.y-17],[tool.x+35,tool.y+9]],Color("#a7aaa0"))
				wood(Rect2(tool+Vector2(72,-25),Vector2(58,18)),Color("#926e43"))
		"player":
			wood(Rect2(153,220,644,337),Color("#756549")); panel(Rect2(169,235,613,306),Color("#243338"))
			var c=Vector2(406,388)
			var record_lift=sin(chapter.phase*PI) if chapter.motion=="record" else 0.0
			set_art_transform(c+Vector2(95,-128)*record_lift,time*.55 if chapter.listening else -.12*record_lift,Vector2.ONE*(1+.08*record_lift))
			if chapter.selected_record==2:
				for i in range(6): placed_sector(Vector2.ZERO,137,i,int(m.pieces[i]))
				draw_circle(Vector2.ZERO,27,Color("#b7a174")); draw_circle(Vector2.ZERO,4,INK)
			else:
				disc(Vector2.ZERO,137,GOLD)
				draw_rect(Rect2(-12,-12,24,24),INK,false,1)
				draw_line(Vector2(-12,-12),Vector2(-5,-19),INK,4,false)
			set_art_transform(Vector2.ZERO)
			draw_circle(Vector2(701,270),17,GOLD)
			set_art_transform(Vector2(701,270),.10 if chapter.listening else -.38)
			draw_line(Vector2.ZERO,Vector2(-22,164),PAPER,6.0,false); draw_line(Vector2(-22,164),Vector2(-140,188),PAPER,5.0,false)
			panel(Rect2(-158,180,27,16),Color("#847b62"),2)
			set_art_transform(Vector2.ZERO)
			if chapter.selected_record==2:
				draw_line(Vector2(508,506),Vector2(740,506),Color("#141f23"),7,false)
				for k in range(21):
					var x=508+k*11.6
					draw_line(Vector2(x,498),Vector2(x,490 if k%5==0 else 494),Color(PAPER,.5),2,false)
				var x=508+232*m.speed/100
				draw_rect(Rect2(x-5,495,10,22),PAPER)
				draw_line(Vector2(x-3,499),Vector2(x+3,499),GOLD,2,false)
			if m.has("repaired"):
				for i in range(2):
					panel(Rect2(855+i*155,235,123,147),Color("#8d8268") if i==0 else Color("#6d796e"),2)
					disc(Vector2(916+i*155,290),43,GOLD if i==0 else Color("#a87d4b"))
					text(Vector2(873+i*155,362),"第一张" if i==0 else "第二张",18,INK)
					if chapter.selected_record==i+1: draw_line(Vector2(865+i*155,387),Vector2(969+i*155,387),GOLD,4,false)
				panel(Rect2(857,468,273,72),Color("#d9c7a3"),2)
				text(Vector2(872,487),"同一段路，录了两次",16,INK)
				text(Vector2(869,509),"深",14,INK)
				text(Vector2(869,534),"浅",14,INK)
				draw_line(Vector2(895,509),Vector2(1113,509),Color(INK,.2),1,false)
				draw_line(Vector2(895,531),Vector2(1113,531),Color(INK,.2),1,false)
				if m.has("low") and m.has("high") or m.assist:
					var dark_hits=m.recording_pulses(false); var light_hits=m.recording_pulses(true)
					for k in range(3):
						var dark_x=895+(dark_hits[k]-3.0)*(57.0/.43)
						var light_x=895+(light_hits[k]-3.0)*(57.0/.43)
						draw_line(Vector2(dark_x,503),Vector2(dark_x,513),Color("#354f54"),3,false)
						draw_line(Vector2(light_x,521),Vector2(light_x,531),Color("#a0683f"),3,false)
			else:
				wood(Rect2(889,416,159,146),Color("#846340")); panel(Rect2(908,437,120,93),Color("#a88a5f"),8)
				text(Vector2(951,496),"1",38,INK)
		"bell":
			wood(Rect2(300,205,555,381),Color("#3b5353")); draw_rect(Rect2(331,234,485,303),Color("#173846"))
			bell(Vector2(555,280),2.1,m.has("tag") or (chapter.motion=="untie" and chapter.phase>.45))
			if chapter.motion=="untie":
				var fall=chapter.phase
				panel(Rect2(544+fall*204,357+fall*55,70+fall*75,21+fall*25),PAPER,1)
				poly([[517,354+fall*100],[553,358+fall*100],[579,431+fall*89],[564,437+fall*89]],Color(PAPER,1-fall))
			if m.has("tag"): panel(Rect2(748,373,332,175),PAPER,2)
		"photo":
			var r=Geometry.PHOTO_RECT
			if chapter.motion=="photo_flip":
				var squeeze=maxf(.03,absf(cos(chapter.phase*PI)))
				r.position.x+=r.size.x*(1-squeeze)*.5; r.size.x*=squeeze
			photo(r)
		"letter","ledger": panel(Rect2(214,198,830,393),PAPER,3)
		"file","ending":
			sleeve(Rect2(235,232,432,338))
			var file_p=chapter.phase if chapter.motion=="file" else 1.0 if m.has("filed") else 0.0
			var center=Vector2(484,lerpf(260,403,file_p))
			if chapter.dragging and mode=="file": center+=chapter.drag_position-chapter.held_from
			disc(center,136)
			paper_surface(Rect2(235,365,432,205),Color("#9ca58e"))
			poly([[235,365],[253,384],[253,557],[235,570]],Color("#70836e"))
			poly([[667,365],[649,384],[649,557],[667,570]],Color("#627561"))
			if m.has("filed"):
				paper_surface(Rect2(432,435,62,40),Color("#d8c7a3"))
				draw_circle(Vector2(463,455),9,Color("#986746"))
			if m.climax.choice>=0:
				paper_surface(Rect2(274,414,147,94),PAPER)
				draw_texture_rect([PHOTO,ROOM,MEMORY][m.climax.choice],Rect2(281,422,133,76),false)
			var r=Rect2(764,283,318,151)
			var reverse=chapter.tag_back if mode=="ending" else false
			var squeeze=1.0
			if chapter.motion=="tag_flip":
				squeeze=maxf(.02,absf(cos(chapter.phase*PI)))
				reverse=chapter.tag_previous_back if chapter.phase<.5 else not chapter.tag_previous_back
			r.position.x+=r.size.x*(1-squeeze)*.5; r.size.x*=squeeze
			paper_surface(r,Color("#c7c0a5") if reverse else PAPER)
			draw_circle(Vector2(r.position.x+15*squeeze,298),4*squeeze,INK)
			if squeeze>.88 and mode=="ending":
				if reverse:
					text(Vector2(797,350),"三号柜",29,Color("#e4dbc2"))
					text(Vector2(796,349),"三号柜",29,Color("#545540"))
					draw_line(Vector2(795,371),Vector2(1029,371),Color("#a49f86"),2,false)
				else:
					if m.climax.choice>=0:
						var kept: String=m.Climax.MEMORIES[m.climax.choice]
						text(Vector2(791,318),"随唱片留下的记忆",17,Color("#53594b"),270,24)
						text(Vector2(791,350),kept,23,Color("#333d37"),270,84)
					else:
						text(Vector2(791,347),"末尾空了一拍",29,Color("#333d37"),270,42)
						text(Vector2(791,390),"原样保留",29,Color("#333d37"),270,42)
	# Frame the working surface without putting a box around every interaction.
	draw_line(Vector2(87,158),Vector2(1193,158),Color(GOLD,.18),4,false)

func set_art_transform(at: Vector2,angle: float=0.0,factor: Vector2=Vector2.ONE) -> void:
	caption_transform=Transform2D(angle,factor,0.0,at)
	draw_set_transform(at,angle,factor)

func parcel_edge() -> void:
	# A damp kraft-paper corner tucked under the counter, not a wax-sealed envelope.
	var points=PackedVector2Array([Vector2(579,601),Vector2(751,600),Vector2(747,621),Vector2(730,630),Vector2(595,636),Vector2(584,626)])
	var uv=PackedVector2Array()
	for p in points: uv.append((p-Vector2(579,600))/Vector2(174,38))
	draw_colored_polygon(PackedVector2Array([Vector2(575,600),Vector2(755,600),Vector2(752,638),Vector2(592,641)]),Color(0,0,0,.26))
	draw_polygon(points,PackedColorArray([Color("#b9a98c")]),uv,WRAP)
	poly([[579,601],[640,610],[620,629],[595,636],[584,626]],Color("#9d9078"))
	poly([[751,600],[706,612],[730,630],[747,621]],Color("#887c64"))
	draw_line(Vector2(584,604),Vector2(630,613),Color("#c9b897"),1.5,false)
	draw_line(Vector2(746,604),Vector2(708,613),Color("#bca985"),1.5,false)
	for i in range(42):
		var x=596+fmod(i*31.73,135)
		var y=614+fmod(i*19.37,12)
		draw_rect(Rect2(x,y,2+i%3,1),Color("#796e5c",.2))
	poly([[594,628],[609,624],[621,627],[635,623],[649,626],[657,633],[595,636]],Color("#766f5f",.45))
	poly([[717,629],[734,622],[747,615],[747,621],[730,630]],Color("#656858",.4))
	draw_line(Vector2(669,601),Vector2(665,631),Color("#665945"),3,false)
	draw_line(Vector2(668,601),Vector2(664,631),Color("#d6c5a2"),1.5,false)
	draw_line(Vector2(584,617),Vector2(746,609),Color("#695c44"),3,false)
	draw_line(Vector2(584,616),Vector2(746,608),Color("#d4c29d"),1.5,false)
	draw_arc(Vector2(661,612),5,-2.8,.3,9,Color("#d8c7a4"),1.5,false)
	draw_arc(Vector2(672,610),5,-.4,2.8,9,Color("#d8c7a4"),1.5,false)
	draw_line(Vector2(666,613),Vector2(678,623),Color("#cfbd97"),1.5,false)
	draw_line(Vector2(665,613),Vector2(653,622),Color("#cfbd97"),1.5,false)
