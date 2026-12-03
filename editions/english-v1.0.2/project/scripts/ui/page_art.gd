extends Control
var kind: String=""
var clock: float=0
var chosen: Array=[]
var keys: Array=[]
var reduced_motion: bool=false
var has_fine_needle: bool=false
var core_progress: float=0
var file_progress: float=0
var note_name: String=""
var pointer=Vector2.ZERO
const MEMORY=preload("res://assets/art/memory.png")

func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not reduced_motion: clock+=delta
	var target=Vector2.ZERO if reduced_motion or OS.has_feature("mobile") else ((get_local_mouse_position()-Vector2(640,360))/Vector2(640,360)).clamp(Vector2(-1,-1),Vector2(1,1))*Vector2(3,2)
	pointer=pointer.lerp(target,1-exp(-delta*6))
	queue_redraw()

func paper(rect: Rect2, tint: Color, angle: float=0) -> void:
	var center=rect.get_center()
	draw_set_transform(center,angle)
	var local=Rect2(-rect.size*.5,rect.size)
	draw_rect(Rect2(local.position+Vector2(6,9),local.size),Color(0,0,0,.2))
	draw_rect(local,tint)
	for i in range(25):
		var y=local.position.y+fmod(i*27.7,local.size.y)
		draw_line(Vector2(local.position.x+6,y),Vector2(local.end.x-6,y+1),Color(1,1,1,.023),1)
	draw_set_transform(Vector2.ZERO)

func record(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center+Vector2(5,8),radius,Color(0,0,0,.25))
	draw_circle(center,radius,Color("#080f13"))
	for ring in range(20,int(radius)-3,4): draw_circle(center,ring,Color(.25,.32,.33,.22),false,1,true)
	draw_arc(center,radius*.85,-2.8+sin(clock*.15)*.05,-1.9+sin(clock*.15)*.05,36,Color(.7,.8,.77,.18),3,true)
	draw_circle(center,radius*.28,color)
	draw_circle(center,3,Color("#101b20"))

func photograph(rect: Rect2, angle: float) -> void:
	var center=rect.get_center()+pointer
	draw_set_transform(center,angle)
	var local=Rect2(-rect.size*.5,rect.size)
	draw_rect(Rect2(local.position+Vector2(8,11),local.size),Color(0,0,0,.3))
	draw_rect(local,Color("#c2b89f"))
	var image_rect=Rect2(local.position+Vector2(15,15),Vector2(local.size.x-30,local.size.y-62))
	draw_texture_rect(MEMORY,image_rect,false,Color("#dfd5ba"))
	var box_label=image_rect.position+image_rect.size*Vector2(.12,.83)
	draw_string(preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf"),box_label,Localization.tr_text("M，J"),HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#595344"))
	draw_line(local.position+Vector2(32,local.size.y-25),local.position+Vector2(168,local.size.y-25),Color(.33,.34,.27,.4),1)
	draw_set_transform(Vector2.ZERO)

func gear(center: Vector2, radius: float, phase: float, color: Color) -> void:
	var edge=PackedVector2Array()
	for i in range(72):
		var angle=TAU*i/72+phase
		var r=radius if i%6 in [0,1,4,5] else radius*.87
		edge.append(center+Vector2(cos(angle),sin(angle))*r)
	draw_colored_polygon(edge,color)
	draw_circle(center,radius*.67,Color("#233834"))
	draw_circle(center,radius*.44,color)
	draw_circle(center,radius*.25,Color("#132420"))
	draw_arc(center,radius*.53,0,TAU,64,Color(.94,.91,.69,.3),1,true)
	for i in range(3):
		var angle=phase+i*TAU/3
		var ray=Vector2(cos(angle),sin(angle))
		draw_line(center+ray*radius*.34,center+ray*radius*.73,color,radius*.15,true)
	draw_circle(center,3,Color("#c2c6b0"))

func musicbox() -> void:
	var shift=pointer
	draw_set_transform(shift)
	draw_colored_polygon(PackedVector2Array([Vector2(157,253),Vector2(210,204),Vector2(658,204),Vector2(708,253),Vector2(708,481),Vector2(157,481)]),Color("#746b52"))
	draw_rect(Rect2(174,253,517,211),Color("#b0a381"))
	draw_rect(Rect2(193,272,479,173),Color("#1b302b"))
	for x in range(205,657,8): draw_line(Vector2(x,276),Vector2(x,439),Color(1,1,.8,.018),1)
	var rotation=clock*.09*core_progress
	gear(Vector2(282,364),68,rotation,Color("#928565"))
	gear(Vector2(390,325),46,-rotation,Color("#abb194"))
	var core=Vector2(498,362)
	draw_circle(core,65,Color("#0c201b"))
	draw_circle(core,63,Color(.66,.76,.65,.25),false,1,true)
	for i in range(4):
		var angle=PI/4+i*PI/2
		draw_circle(core+Vector2(cos(angle),sin(angle))*79,3,Color("#beb295"))
	if core_progress>0:
		var falling=core+Vector2(0,-112*(1-core_progress))
		draw_circle(core+Vector2(4,5),62,Color(0,0,0,.3*core_progress))
		gear(falling,58,rotation,Color("#b6a274"))
		gear(Vector2(589,341),34,-rotation,Color("#aeb799"))
	for i in range(15):
		var x=221+i*10
		draw_line(Vector2(x,409),Vector2(x,425-i%4*3),Color("#b8bdab"),3,true)
	draw_line(Vector2(218,428),Vector2(369,428),Color("#697d71"),5,true)
	draw_rect(Rect2(174,481,517,20),Color("#615d47"))
	draw_string(preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf"),Vector2(205,239),"M  /  J",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#dfd4b6"))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if kind=="musicbox": musicbox()
	elif kind in ["photo","memory_lead"]:
		photograph(Rect2(148,199,584,333),-.026)
	elif kind=="ledger":
		paper(Rect2(171,192,927,368),Color("#b8b69b"),0)
		draw_line(Vector2(248,195),Vector2(248,558),Color(.58,.37,.30,.2),1)
		for y in range(274,541,42): draw_line(Vector2(187,y),Vector2(1078,y),Color(.26,.36,.28,.16),1)
		draw_arc(Vector2(997,477),38,0,TAU,64,Color(.58,.27,.23,.32),2,true)
		draw_arc(Vector2(997,477),31,0,TAU,64,Color(.58,.27,.23,.25),1,true)
	elif kind=="needles":
		draw_rect(Rect2(158,212,550,304),Color("#4b5854"))
		draw_rect(Rect2(169,224,528,279),Color("#172d2d"))
		for i in range(2):
			var x=277+i*246
			draw_circle(Vector2(x,347),78,Color(.46,.62,.6,.06))
			draw_line(Vector2(x,268),Vector2(x,346),Color("#9faaa2"),12 if i==0 else 6,true)
			draw_line(Vector2(x,346),Vector2(x-26,398),Color("#a5bcb9"),7 if i==0 else 2,true)
			draw_string(preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf"),Vector2(x-22,460),Localization.tr_text("粗针" if i==0 else "细针"),HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#b9c5b8"))
			if i==1 and not has_fine_needle: draw_rect(Rect2(x-80,238,161,189),Color(.06,.12,.12,.95))
	elif kind in ["ending","archive_record"]:
		if kind=="archive_record":
			paper(Rect2(191,208,415,343),Color("#6b7565"),-.02)
			record(Vector2(494-file_progress*99,349)+pointer,144,Color("#b5a075"))
			# The paper lip crosses the disc as it is put back into its sleeve.
			draw_rect(Rect2(192,479-file_progress*115,411,73+file_progress*115),Color("#6b7565"))
			draw_line(Vector2(193,479-file_progress*115),Vector2(601,479-file_progress*115),Color(.77,.78,.61,.4),1,true)
			if not note_name.is_empty():
				draw_string(preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf"),Vector2(218,526),"01 / "+Localization.tr_text(note_name),HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#dcd0ae"))
				draw_line(Vector2(218,536),Vector2(407,536),Color(.81,.76,.57,.3),1,true)
			return
		record(Vector2(364,348)+pointer,149,Color("#9a8b64"))
		photograph(Rect2(427,323,259,162),.07)
		draw_line(Vector2(745,200),Vector2(745,505),Color(.63,.72,.61,.25),1,true)
	elif kind=="next_record":
		paper(Rect2(154,189,538,389),Color("#6d7b74"),-.023)
		record(Vector2(429,337),133,Color("#738c8d"))
		paper(Rect2(185,368,486,197),Color("#baaf90"),-.023)
		for i in range(7): draw_line(Vector2(213,410+i*16),Vector2(640,413+i*16),Color(.22,.31,.27,.09),1,true)
		draw_line(Vector2(680,183),Vector2(723,595),Color(.83,.71,.48,.24),1,true)
	elif kind in ["letter","sleeve","customer","drawer","hint"]:
		# Tall archival margins, a paper tab, and off-centre warm light.
		draw_colored_polygon(PackedVector2Array([Vector2(62,141),Vector2(281,72),Vector2(650,720),Vector2(377,720)]),Color(.53,.38,.19,.04))
		for x in range(80,1220,7): draw_line(Vector2(x,671),Vector2(x+24,676),Color(.7,.59,.39,.035),1)
		paper(Rect2(86,49,135,18),Color("#9e8b69"),-.04)
	elif kind=="repair":
		for ring in range(155,440,33): draw_arc(Vector2(298,365),ring,.6,5.8,80,Color(.4,.66,.67,.035),1,true)
		draw_line(Vector2(572,209),Vector2(572,552),Color(.66,.74,.69,.2),1)
	elif kind=="journal":
		for i in range(keys.size()):
			var pos=Vector2(117+(i%3)*350,174+floori(i/3.0)*172)
			paper(Rect2(pos,Vector2(334,151)),Color("#34413f") if keys[i] in chosen else Color("#232f31"),0)
			draw_circle(pos+Vector2(166,7),3,Color("#c4b28d"))
			var motif=pos+Vector2(302,37)
			if i%3==0:
				for r in [12,17,22]: draw_circle(motif,r,Color(.67,.75,.7,.1),false,1,true)
			elif i%3==1: draw_rect(Rect2(motif-Vector2(18,13),Vector2(32,28)),Color(.67,.75,.7,.1),false,1)
			else:
				for n in range(8): draw_line(motif+Vector2(n*4-16,-sin(n*1.8)*13),motif+Vector2(n*4-16,sin(n*1.8)*13),Color(.67,.75,.7,.14),2)
		if chosen.size()==2:
			var a=keys.find(chosen[0]); var b=keys.find(chosen[1])
			if a>=0 and b>=0:
				var p=Vector2(283+(a%3)*350,180+floori(a/3.0)*172)
				var q=Vector2(283+(b%3)*350,180+floori(b/3.0)*172)
				draw_line(p,q,Color(.9,.71,.43,.42),1.5,true)
				draw_circle(p.lerp(q,fmod(clock*.22,1)),3,Color("#d6ba84"))
	elif kind=="parcel":
		paper(Rect2(151,191,516,367),Color("#484234"),-.025)
		for i in range(5):
			var center=Vector2(259+i*66,333+i*14)
			record(center,108,Color("#a98d62") if i==0 else Color("#6e9094") if i==1 else Color("#495653"))
	elif kind in ["close_day","memory"]:
		for i in range(4):
			var x=200+i*310+sin(clock*.12)*12
			draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+32,0),Vector2(x+191,720),Vector2(x+61,720)]),Color(.75,.7,.55,.025))
	else:
		for r in range(50,260,17): draw_arc(Vector2(1150,85),r,1.7,4.5,45,Color(.5,.65,.62,.03),1,true)
