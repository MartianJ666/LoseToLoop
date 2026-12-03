extends RefCounted
var checks=0
var failures: Array[String]=[]
var host: Control
func check(value: bool, reason: String) -> void:
	checks+=1
	if not value: failures.append(reason); print("DEMO_EXPORT_ISSUE ",reason)
func wait(seconds: float) -> void: await host.get_tree().create_timer(seconds).timeout
func click(key: String) -> void:
	check(host.buttons.has(key),"Packed button exists: "+key)
	if not host.buttons.has(key): return
	var b=host.buttons[key]
	var at=b.get_global_transform_with_canvas()*(b.size*.5)
	await pointer(at)
func pointer(at: Vector2, touch: bool=false) -> void:
	if touch:
		var down=InputEventScreenTouch.new(); down.index=0; down.position=at; down.pressed=true; host.get_viewport().push_input(down,true)
		await wait(.05)
		var up=InputEventScreenTouch.new(); up.index=0; up.position=at; host.get_viewport().push_input(up,true)
	else:
		var move=InputEventMouseMotion.new(); move.position=at; host.get_viewport().push_input(move,true); await wait(.03)
		var down=InputEventMouseButton.new(); down.position=at; down.button_index=MOUSE_BUTTON_LEFT; down.pressed=true; host.get_viewport().push_input(down,true)
		await wait(.04)
		var up=InputEventMouseButton.new(); up.position=at; up.button_index=MOUSE_BUTTON_LEFT; host.get_viewport().push_input(up,true)
	await wait(.14)
func source(index: int, touch: bool=false) -> void:
	var at=host.world.get_global_transform_with_canvas()*host.world.point(index)
	await pointer(at,touch)
	check(host.model.focus==index,"Spatial source can be selected: "+str(index))
func output_path() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--demo-qa-output="): return arg.trim_prefix("--demo-qa-output=")
	return "user://closing-track-export-qa.json"
func run(value: Control) -> void:
	host=value
	check(OS.has_feature("closing_track_demo"),"Dedicated Demo export feature")
	check(host.get_window().title==host.t("window_title")+" / "+host.t("demo_badge"),"English Demo window title")
	check(ProjectSettings.get_setting("application/config/version")=="1.0.2","Original version metadata preserved")
	for player in host.audio.get_children():
		if player is AudioStreamPlayer: check(player.stream!=null,"Packed audio resource exists")
	host.new_game()
	for i in range(4): await click("continue")
	check(host.model.phase=="room","Packed intro reaches gameplay")
	await click("play_reference"); check(host.audio.reference.playing,"Reference plays from packed WAV")
	await source(1,true); await source(2); await source(0)
	await click("track_b"); await click("keep")
	check(host.model.kept[0]==1 and not host.model.complete(),"Wrong-context take is reversible")
	await click("undo"); check(host.model.kept[0]==-1,"Packed undo works")
	await click("redo"); check(host.model.kept[0]==1,"Packed redo works")
	for round_index in range(2):
		for spec in ([[0,0],[1,1],[2,0]] if round_index==0 else [[0,1],[1,0],[2,1]]):
			await source(spec[0]); await click("track_a" if spec[1]==0 else "track_b")
			var release=host.buttons.has("reconsider") and host.buttons.reconsider.visible and not host.buttons.has("keep")
			if release: await click("reconsider")
			await click("keep")
		check(host.model.complete(),"Packed round completes: "+str(round_index))
		if round_index==0: await click("continue_to_quiet")
	await click("leave_shop")
	for i in range(4): await click("continue")
	check(host.world.outside,"Packed ending reaches the street")
	await click("finish"); check(host.screen=="title" and host.model.finished,"Packed ending returns to title")
	host.audio.shutdown()
	var file=FileAccess.open(output_path(),FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"checks":checks,"failures":failures,"packed":true},"  ")); file.close()
	print("CLOSING_DEMO_EXPORT_OK: ",checks," checks, ",failures.size()," failures")
	host.get_tree().quit(1 if not failures.is_empty() else 0)

func film(value: Control) -> void:
	host=value
	host.settings.clues=false; host.settings.music=.85; host.settings.effects=.9; host.apply_audio()
	await wait(1.5)
	host.new_game()
	for i in range(4): await wait(1.3); await click("continue")
	await click("play_reference"); await wait(3)
	await source(0); await click("track_b"); await wait(1.7)
	await click("track_a"); await wait(1.7); await click("keep"); await wait(1.5)
	await source(1); await click("track_a"); await wait(1.6)
	await click("track_b"); await wait(1.6); await click("keep"); await wait(1.5)
	await source(2); await click("track_a"); await wait(1.6); await click("keep"); await wait(5.5)
	await click("continue_to_quiet"); await click("play_reference"); await wait(3)
	for spec in [[0,1],[1,0],[2,1]]:
		await source(spec[0]); await click("track_a" if spec[1]==0 else "track_b"); await wait(1.7); await click("keep"); await wait(1)
	await wait(4); await click("leave_shop")
	for i in range(4): await wait(1.8); await click("continue")
	await wait(2.5); await click("finish"); await wait(1)
	print("CLOSING_DEMO_FILM_OK")
	host.get_tree().quit()
