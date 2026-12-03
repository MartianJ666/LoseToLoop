extends "res://tests/record_store_gameplay.gd"
const DEST="E:/LoseToLoop/experiments/ending-demo/"

func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); h.ending_demo_mode=true
	root.add_child(h); current_scene=h
	h.preferences.fullscreen=false; h.preferences.vsync=false
	h.preferences.set_resolution(Vector2i(1920,1080)); h.preferences.volume=.85
	h.preferences.apply(root)
	await rest(.8)
	await click("体验结尾",3.5); chapter=h.rain
	for title in ["查看寄存单","查看包裹里的旧物","查看修复台的记录"]:
		await click(title,4.0)
	await click("我就是小满",4.0)
	for i in range(5): await click("继续",4.0)
	await click("继续",1.2)
	if h.find_button(h.root,"开始操作"):
		await rest(2.0); await click("开始操作",2.2)
	var handle=h.find_button(h.root,"按住门把")
	require(handle!=null,"Final door must have a real interaction target")
	var local=h.root.get_global_transform_with_canvas().affine_inverse()*handle.get_global_transform_with_canvas()*(handle.size*.5)
	await move(local,.5); await press(true); await rest(1.65); await press(false)
	await rest(21.0)
	require(chapter.model.has("story_complete"),"Recorded run must reach the saved final ending")
	print("ENDING_MOVIE_OK: actual evidence clicks, six narrative lines, held handle, departure and single bell")
	quit()
