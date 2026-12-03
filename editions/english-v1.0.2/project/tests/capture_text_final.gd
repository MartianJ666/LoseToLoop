extends "res://tests/capture_text_supplement.gd"

func run() -> void:
	entries=JSON.parse_string(FileAccess.get_file_as_string(out+"/截图索引.json"))
	h=Main.instantiate(); h.preferences.path=out+"/capture-preferences.cfg"; h.state.save_path=out+"/capture-save.json"
	root.add_child(h); current_scene=h; h.test_mode=true
	h.preferences.reduced_motion=true; h.preferences.volume=0; h.preferences.custom_cursor=false
	h.game_cursor.set_process(false); h.game_cursor.hide(); h.show_title(); await settle()
	group="补充文字"
	set_checkpoint(10); h.show_repair("compare"); h.set_process(false)
	h.playing=true; h.listened=6; h.loop_time=1; h._process(0); h.playing=false
	await shot("敲击正确对齐的即时提示")
	group="设置补充"
	set_checkpoint(8); h.show_settings(); h.display_settings.mobile_override=true
	h.clear(h.display_settings); h.display_settings.build(); h.update_layout()
	for child in h.display_settings.get_children():
		if child is Button and child.text=="窗口": await tooltip(child,"移动端固定全屏说明")
	var done=FileAccess.open(out+"/完成标记.txt",FileAccess.WRITE); done.store_string("v0.4.6\n截图数量：%d\n1920×1080 PNG\n" % entries.size()); done.close()
	print("TEXT_FINAL_COMPLETE ",entries.size()); quit()
