extends "res://tests/record_full_walkthrough_v102.gd"
func mark(label: String) -> void:
	action_clock=0; current_action=label
	print("TAIL_CHECK ",label)
func run() -> void:
	out="E:/LoseToLoop/.tools/full-tail-check/"
	DirAccess.make_dir_recursive_absolute(out)
	h=preload("res://scenes/main.tscn").instantiate()
	root.add_child(h); current_scene=h
	await rest(5.0)
	await click("继续游戏",1)
	chapter=h.rain
	await mark("first_chapter_complete")
	await skip_lesson()
	await click("翻看取件签背面",3)
	await click("午后的新包裹",3)
	await mark("mother_box_start")
	for i in range(3):
		await rest(3)
		await click("拆开包裹" if i==2 else "继续",.5)
	await lesson_overload()
	await drag(Vector2(680,314),Vector2(782,314))
	await drag(Vector2(548,441),Vector2(548,542))
	await drag(Vector2(403,344),Vector2(301,344))
	require(chapter.model.overload.stage=="contents","Oilpaper knot must open physically")
	await click("翻看照片背面",5)
	await click("查看母盒",1)
	await lesson_overload()
	await mark("copper_rings_start")
	await click("翻看压痕",4)
	await click("收起照片",1)
	for i in range(3):
		for j in range([3,4,4][i]): await point(Vector2(217,239+i*99),.55)
	require(chapter.model.overload.rings==[0,2,5],"The three copper ring channels must connect")
	await click("试开盒扣",2)
	await drag(Vector2(324,329),Vector2(982,338))
	require(chapter.model.overload.stage=="lake","The needle must actually be carried into the mount")
	await rest(3)
	await click("放下唱针",3)
	for i in range(5):
		await rest(3)
		await click("继续",5.0)
	await mark("second_overload_performance")
	await until(func(): return chapter.model.overload.stage=="threshold",40,"Later overload must reach a choice")
	await rest(4)
	await click("拔出唱针",4)
	await click("回到转盘前",2)
	await click("让唱片继续转",1.5)
	await mark("second_heartbeat")
	for i in range(3): await point(Vector2(640,380),1.1)
	await until(func(): return chapter.model.overload.stage=="routing",12,"Six memory films must reach routing")
	await lesson_overload()
	await mark("memory_routing_start")
	await click("试听刻录",5)
	var nodes=preload("res://scripts/ui/overload_chapter.gd").NODES
	for i in range(1,6):
		await point(nodes[i],1)
		var target=int(preload("res://scripts/overload_state.gd").NEXT[i][1])
		await click("接到唱针" if target==6 else "接到%02d"%(target+1),1.5)
	await click("试听刻录",5)
	require(chapter.model.overload.routes==[0,1,1,1,1,1],"Six memories must balance across both inner grooves")
	await click("开始重新刻录",1)
	await lesson_overload()
	await mark("engraving_start")
	await h.await_idle()
	while chapter.model.overload.stage=="etch":
		# Observe the visible ring clock, and hit the same top tick as a player.
		await move(Vector2(1032,370),.25)
		while fposmod(chapter.overload_screen.stage_clock,1.0)>.06: await process_frame
		await press(true); await rest(.08); await press(false)
		await rest(.8)
	await rest(3)
	require(chapter.model.overload.stage=="seal","Three normal timed clicks engrave the record")
	for caption in ["写下标题：过载","放入唱片","合上铜盖","系好麻绳"]: await click(caption,2.2)
	require(chapter.model.overload.stage=="waiting" and chapter.model.has("overload_recorded") and chapter.model.has("filed"),"Both mainline chapters must reach the shipped story endpoint")
	await mark("mother_box_complete")
	await rest(5)
	await finish_story()
