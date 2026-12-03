extends RefCounted
static func paint(canvas: Control, stage: int, time: float) -> void:
	var backgrounds=[Color("#262922"),Color("#16292c"),Color("#162a31"),Color("#302b25"),Color("#14252b"),Color("#1a282c")]
	var bounds: Rect2=canvas.h.content_bounds
	canvas.draw_rect(bounds,backgrounds[stage])
	match stage:
		0:
			for x in range(0,1280,57):
				canvas.draw_line(Vector2(x,168),Vector2(x+25,595),Color(.65,.55,.35,.04),2)
			canvas.draw_rect(Rect2(228,232,692,300),Color("#151c18"))
			for r in range(430,30,-18): canvas.draw_circle(Vector2(668,316),r,Color(.83,.59,.25,.006))
		1:
			for y in range(162,598,53):
				canvas.draw_line(Vector2(45,y),Vector2(1240,y),Color(.6,.74,.7,.027),1)
			canvas.draw_rect(Rect2(150,178,495,405),Color("#0a191e"))
			for i in range(8): canvas.draw_arc(Vector2(1125,572),80+i*30,-2.9+sin(time*.08)*.1,-.7,52,Color(.38,.64,.65,.025),1,true)
		2:
			for r in range(205,570,27): canvas.draw_arc(Vector2(398,364),r,.45,5.86,100,Color(.62,.79,.77,.045),1,true)
			canvas.draw_circle(Vector2(398,364),211,Color("#0e2027"))
			canvas.draw_circle(Vector2(398,364),208,Color(.6,.78,.78,.2),false,1,true)
			for i in range(72):
				var angle=i*TAU/72
				canvas.draw_line(Vector2(398,364)+Vector2(204,0).rotated(angle),Vector2(398,364)+Vector2(199 if i%6 else 191,0).rotated(angle),Color(.6,.73,.69,.25),1,true)
		3:
			canvas.draw_rect(Rect2(40,451,1196,138),Color("#423c30"))
			for x in range(30,1270,14): canvas.draw_line(Vector2(x,457),Vector2(x+9,588),Color(.66,.55,.34,.034),1)
			for r in range(380,10,-20): canvas.draw_circle(Vector2(285,279),r,Color(.9,.74,.43,.007))
		4:
			for x in range(40,1270,160):
				canvas.draw_line(Vector2(x,170),Vector2(x,590),Color(.5,.64,.66,.07),2)
			canvas.draw_rect(Rect2(955,228,258,216),Color("#07171d"))
			for i in range(5): canvas.draw_arc(Vector2(375,365),185+i*31,-1.2,1.2,48,Color(.5,.8,.75,.025),1,true)
		5:
			# Quiet storage-room materials behind the working machinery.
			for y in range(174,396,34):
				canvas.draw_line(Vector2(70,y),Vector2(1202,y),Color(.42,.50,.46,.05),1,true)
			canvas.draw_rect(Rect2(652,332,117,61),Color("#38443d"))
			canvas.draw_rect(Rect2(666,344,91,38),Color("#293a35"),false,2)
			canvas.draw_line(Vector2(666,344),Vector2(757,382),Color("#586254"),2,true)
			for x in range(797,1185,66):
				canvas.draw_rect(Rect2(x,348,48,43),Color("#273b38"))
				canvas.draw_line(Vector2(x+10,348),Vector2(x+10,391),Color(.63,.58,.41,.2),2,true)
			canvas.draw_line(Vector2(110,242),Vector2(233,242),Color("#6e7566"),5,true)
			canvas.draw_line(Vector2(786,317),Vector2(981,317),Color("#68725f"),4,true)
			for x in range(72,1240,101):
				canvas.draw_line(Vector2(x,171),Vector2(x,397),Color(.59,.69,.65,.04),1)
			for x in range(444,620,14): canvas.draw_line(Vector2(x,168),Vector2(x,396),Color(.35,.53,.55,.05),1)
			canvas.draw_rect(Rect2(436,174,185,227),Color(.05,.13,.16,.35))
	# Quiet shared navigation, distinct physical workspace above it.
	canvas.draw_line(Vector2(bounds.position.x+37,bounds.position.y+65),Vector2(bounds.end.x-37,bounds.position.y+65),Color(.65,.72,.66,.14),1,true)
	canvas.draw_line(Vector2(bounds.position.x+38,bounds.end.y-58),Vector2(bounds.end.x-39,bounds.end.y-58),Color(.65,.72,.66,.11),1,true)
	for edge in range(0,50,5): canvas.draw_rect(bounds.grow(-edge),Color(0,0,0,.015),false,5)
