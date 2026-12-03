extends "res://tests/capture_text_variants.gd"

func run() -> void:
	entries=JSON.parse_string(FileAccess.get_file_as_string(out+"/截图索引.json"))
	h=Main.instantiate(); h.preferences.path=out+"/capture-preferences.cfg"; h.state.save_path=out+"/capture-save.json"
	root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.reduced_motion=true; h.preferences.volume=0; h.preferences.custom_cursor=false
	h.game_cursor.set_process(false); h.game_cursor.hide()
	h.show_title(); await settle()
	group="补充文字"
	set_checkpoint(0); h.say("外面的雨还没停，柜台上多了个没人来取的包裹"); await shot("首次开店提示")
	set_checkpoint(8); h.state.save_game(); h.continue_game(); await shot("继续存档提示")
	set_checkpoint(8); h.say("第二张唱片已经晾干，雨声里好像夹着几下敲击"); await shot("次日开店提示")
	set_checkpoint(5); h.show_repair("a"); h.listened=6; h.loop_time=6; h.repair_status.text="听到最后了，可以记录片段"; h.update_audition_ui(); await shot("试听完成_正确读法")
	set_checkpoint(4); h.show_repair("a"); h.listened=6; h.loop_time=6; h.repair_status.text="听完了，但杂音还在，换个读法试试"; h.update_audition_ui(); await shot("试听完成_仍有杂音")
	set_checkpoint(5); h.state.rpm=45; h.state.needle=0; h.show_repair("a"); h.listened=4.4; h.loop_time=4.4; h.update_audition_ui(); await shot("转速过快_需继续试听")
	set_checkpoint(13); h.open_puzzle(5); var l=h.puzzle_lab
	await lab_report("这里够不到那个声源","6_声源够不到")
	l.m.slots=["A","B"]; l.m.enabled=[false,true]; l.build(); await shot("6_槽1停止槽2播放")
	l.m.slots=["", "B"]; l.build(); await shot("6_清除槽1")
	l.m.zone=1; l.m.latched=true; l.m.leave(); await lab_report("回到门外了，设备和采样还在","6_未取芯返回门外")
	l.suspend(); await shot("6_后台暂停提示")
	clean_lab()
	group="鼠标悬停文字"
	set_checkpoint(19)
	for id in ["counter","workbench","archive"]:
		room(id)
		for hit in h.spots.get_children():
			await hover(hit,"物件_"+id+"_"+hit.caption)
	set_checkpoint(15); h.start_memory()
	for child in h.overlay.get_children():
		if child is Button and child.has_meta("cursor_caption"): await hover(child,"回忆_"+child.get_meta("cursor_caption"))
	for i in range(6):
		set_checkpoint([1,2,3,10,12,13][i]); h.open_puzzle(i)
		for child in h.puzzle_lab.ui.get_children():
			if child is Button and child.has_meta("cursor_caption"): await hover(child,"机关%d_" % (i+1)+child.get_meta("cursor_caption"))
		clean_lab()
	group="设置补充"
	set_checkpoint(8)
	for fullscreen in [false,true]:
		h.preferences.fullscreen=fullscreen; h.show_settings()
		for child in h.display_settings.get_children():
			if child is Button and not child.tooltip_text.is_empty():
				await tooltip(child,"%s_%s" % ["全屏" if fullscreen else "窗口",child.text])
	h.preferences.fullscreen=false; h.show_settings(); h.display_settings.open_frames(); await settle()
	for child in h.display_settings.popup_scroll.get_child(0).get_children():
		if child is Button and not child.tooltip_text.is_empty(): await tooltip(child,"高帧率提醒")
	var done=FileAccess.open(out+"/完成标记.txt",FileAccess.WRITE); done.store_string("v0.4.6\n截图数量：%d\n1920×1080 PNG\n" % entries.size()); done.close()
	print("TEXT_SUPPLEMENT_COMPLETE ",entries.size()); quit()

func hover(hit:Control,name:String) -> void:
	var point=hit.get_global_transform()*hit.center_point()
	var event=InputEventMouseMotion.new(); event.position=point; h.get_viewport().push_input(event,true)
	h.game_cursor.point=point; h.game_cursor.follower=point; h.game_cursor.caption=hit.get_meta("cursor_caption","")
	h.game_cursor.mode=hit.get_meta("cursor_kind",""); h.game_cursor.radius=13; h.game_cursor.show(); h.game_cursor.queue_redraw()
	await shot(name,"包含自定义鼠标绘制的物件名称："+h.game_cursor.caption)
	h.game_cursor.hide()

func tooltip(hit:Control,name:String) -> void:
	var event=InputEventMouseMotion.new(); event.position=hit.get_global_rect().get_center(); h.get_viewport().push_input(event,true)
	await settle(1.2)
	await shot("悬停_"+name,hit.tooltip_text)
