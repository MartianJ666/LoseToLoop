extends SceneTree
const OUT="E:/LoseToLoop/playtest/closing-track-demo/"
var h: Control
var checks=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures.append(why); print("DEMO_ISSUE ",why)
func click(key: String) -> void:
	check(h.buttons.has(key),"Button exists: "+key)
	if not h.buttons.has(key): return
	var b=h.buttons[key]
	var at=b.get_global_transform_with_canvas()*(b.size*.5)
	var move=InputEventMouseMotion.new(); move.position=at; root.push_input(move,true)
	await process_frame
	var down=InputEventMouseButton.new(); down.position=at; down.button_index=MOUSE_BUTTON_LEFT; down.pressed=true; root.push_input(down,true)
	await create_timer(.04).timeout
	var up=InputEventMouseButton.new(); up.position=at; up.button_index=MOUSE_BUTTON_LEFT; up.pressed=false; root.push_input(up,true)
	await create_timer(.15).timeout
func shot(name: String) -> void:
	await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")
func scan(node: Node) -> void:
	if node is CanvasItem and not node.is_visible_in_tree(): return
	if node is Label or node is Button:
		var regex=RegEx.new(); regex.compile("[\\x{3400}-\\x{9fff}]")
		check(not regex.search(node.text),"English-only text: "+node.text)
		var font=node.get_theme_font("font"); var px=node.get_theme_font_size("font_size")
		var box=node.size
		if node is Button:
			check(font.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=box.x-20,"Button caption fits: "+node.text)
		elif not node.text.is_empty():
			var measured=font.get_multiline_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,maxf(1,box.x),px)
			check(measured.y<=box.y+3,"Label height fits: "+node.text+" "+str(measured)+" "+str(box))
	for child in node.get_children(): scan(child)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1080)
	h=load("res://scenes/jam_main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.model.path="user://closing-track-functional-test.json"; h.settings_path="user://closing-track-functional-settings.cfg"
	await create_timer(.3).timeout
	await shot("01-title"); scan(h.stage)
	h.new_game(); h.model.path="user://closing-track-functional-test.json"
	await create_timer(.2).timeout
	await shot("02-note"); scan(h.stage)
	for i in range(4): await click("continue")
	check(h.model.phase=="room" and h.model.round_index==0,"Intro reaches first round")
	await click("play_reference")
	check(h.audio.reference.playing,"Reference WAV actually plays")
	await shot("03-rain-round"); scan(h.stage)
	# Actual mouse input keeps a wrong version, then undo/redo restores it.
	await click("track_b"); await click("keep")
	check(h.model.kept[0]==1 and h.model.match_count()==0,"Wrong-context keep has specific feedback and is not a solution")
	await click("undo"); check(h.model.kept[0]==-1,"Undo removes the kept sound")
	await click("redo"); check(h.model.kept[0]==1,"Redo restores the same sound")
	await click("reconsider"); check(h.model.kept[0]==-1,"Release clears source")
	for spec in [[0,0],[1,1],[2,0]]:
		h.focus_source(spec[0],true); await create_timer(.1).timeout
		await click("track_a" if spec[1]==0 else "track_b"); await click("keep")
	check(h.model.complete(),"First round solves [0,1,0]")
	await shot("04-first-memory"); scan(h.stage)
	await click("continue_to_quiet")
	check(h.model.round_index==1 and not h.model.complete() and h.model.kept==[-1,-1,-1],"Next round resets choices and keeps the A target")
	await click("undo"); check(h.model.round_index==0 and h.model.complete(),"Undo crosses the round transition")
	await click("redo"); check(h.model.round_index==1,"Redo returns to the second round")
	h.settings.clues=true; h.rebuild(); await create_timer(.2).timeout
	await shot("05-quiet-with-clues"); scan(h.stage)
	for spec in [[0,1],[1,0],[2,1]]:
		h.focus_source(spec[0],true); await create_timer(.08).timeout
		await click("track_a" if spec[1]==0 else "track_b"); await click("keep")
	check(h.model.complete(),"Second round solves [1,0,1]")
	for target in [Vector2i(1440,1080),Vector2i(2608,1200),Vector2i(1920,1080)]:
		root.size=target; h.fit(); await create_timer(.1).timeout; scan(h.stage)
	h.show_settings(); await create_timer(.2).timeout; await shot("06-settings"); scan(h.modal)
	h.settings.music=0; h.apply_audio(); h.close_modal()
	h.audio.compare(); await create_timer(.3).timeout
	check(h.audio.bed.volume_db < -45,"Music zero silences the bed")
	check(h.audio.voices.counter_a.playing and h.audio.voices.counter_a.volume_db>-15,"Puzzle voices remain audible with BGM zero")
	h.audio.set_paused(true); check(h.audio.voices.counter_a.stream_paused,"Pause suspends the sound transport")
	h.audio.set_paused(false); check(not h.audio.voices.counter_a.stream_paused,"Resume keeps the existing transport")
	h.show_review(); await create_timer(.15).timeout; scan(h.modal); h.close_modal()
	await click("leave_shop")
	check(h.model.phase=="ending","Second complete round enters the ending")
	await shot("07-ending-record")
	for i in range(4): await click("continue")
	check(h.world.outside and h.model.ending_step==4,"Player exits before the outside lock")
	await shot("08-outside"); scan(h.stage)
	await click("finish"); check(h.model.finished and h.screen=="title","Ending returns to title")
	await click("review"); check(h.model.phase=="room" and h.model.round_index==1,"Completed review returns to playable room, not forced credits")
	var loaded=h.State.new(); loaded.path=h.model.path; check(loaded.load_save(),"Save file round-trip")
	h.audio.shutdown(); h.queue_free(); await create_timer(.2).timeout
	print("CLOSING_DEMO_QA: ",checks," checks, ",failures.size()," failures")
	FileAccess.open(OUT+"functional-report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
	quit(1 if failures else 0)
