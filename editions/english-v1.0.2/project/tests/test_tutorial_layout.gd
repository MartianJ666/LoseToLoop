extends SceneTree

const Tutorial=preload("res://scripts/ui/puzzle_tutorial.gd")

func _initialize() -> void:
	var cases=[
		{"name":"clean-counter-visible","areas":[Rect2(243,211,355,355)],"avoid":[Rect2(806,250,365,65)],"size":Vector2(348,295)},
		{"name":"melody-rotate-clear-record","areas":[Rect2(285,216,400,358)],"avoid":[Rect2(740,160,480,460)],"size":Vector2(246,430)},
		{"name":"melody-tap-clear-record","areas":[Rect2(326,310,249,188)],"avoid":[Rect2(740,160,480,460)],"size":Vector2(246,420)},
		{"name":"parcel","areas":[Rect2(565,299,197,104)],"size":Vector2(348,230)},
		{"name":"photo","areas":[Rect2(190,202,474,343)],"size":Vector2(348,230)},
		{"name":"assemble","areas":[Rect2(243,211,355,355),Rect2(702,162,412,425)],"size":Vector2(220,330)},
		{"name":"assemble-clear-controls","areas":[Rect2(243,211,355,355),Rect2(702,162,412,425)],"avoid":[Rect2(243,211,355,355),Rect2(196,566,426,58)],"size":Vector2(220,300)},
		{"name":"archive-clear-copy","areas":[Rect2(348,190,270,206)],"avoid":[Rect2(746,270,430,285)],"size":Vector2(300,230)},
		{"name":"sync","areas":[Rect2(817,394,194,64)],"size":Vector2(348,230)},
		{"name":"door","areas":[Rect2(817,337,300,240)],"size":Vector2(348,230)}
		,{"name":"steps-with-review","areas":[Rect2(289,407,628,168)],"size":Vector2(448,250)}
		,{"name":"archive-with-review","areas":[Rect2(340,180,284,229),Rect2(230,341,444,234)],"avoid":[Rect2(746,270,430,285)],"size":Vector2(206,400)}
	]
	for item in cases:
		var position=Tutorial.choose_card_position(item.areas,item.size,item.get("avoid",[]))
		var card=Rect2(position,item.size)
		assert(position.x>=0 and position.y>=0,"%s card starts on-screen"%item.name)
		assert(card.end.x<=1280 and card.end.y<=620,"%s card stays clear of navigation"%item.name)
		for area in item.areas:
			assert(card.intersection(area).get_area()==0,"%s card does not cover an active puzzle area"%item.name)
		for area in item.get("avoid",[]):
			assert(card.intersection(area).get_area()==0,"%s card does not cover an adjacent control or text area"%item.name)
	for dimensions in [Vector2(1440,1080),Vector2(1920,1080),Vector2(2340,1080)]:
		var frame=preload("res://scripts/ui/screen_layout.gd").frame(dimensions,Rect2(Vector2.ZERO,dimensions))
		var bounds: Rect2=frame.bounds
		assert(bounds.size.x>=1280 and bounds.size.y>=720,"Aspect layout retains the designed canvas")
	# Every tray piece must stay above the action bar in all six rotations,
	# including intermediate animation poses. The hit shape uses this same apex.
	var chapter=preload("res://scripts/rain_chapter.gd").new()
	var geometry=preload("res://scripts/rain_geometry.gd")
	for piece in range(6):
		for rotation in range(6):
			chapter.model.rotations[piece]=rotation
			for frame in range(13):
				var turn=frame/12.0
				var center=chapter.tray_center(piece,turn)
				var angle=turn*TAU/6
				for vertex in geometry.sector_outline(Vector2.ZERO,93,piece,rotation):
					var point=center+vertex.rotated(angle)
					assert(point.y<558,"Tray artwork must not overlap its action buttons")
					assert(Rect2(702,162,412,393).has_point(point),"Tray artwork must stay in its teaching and interaction area")
	print("TUTORIAL_LAYOUT_OK: %d screen layouts and 468 tray poses"%cases.size())
	quit()
