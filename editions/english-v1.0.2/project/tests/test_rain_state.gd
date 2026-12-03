extends SceneTree
const State=preload("res://scripts/rain_state.gd")
var count=0
var failed=false
func check(ok: bool, message: String) -> void:
	count+=1
	if not ok: push_error(message); failed=true
func _initialize() -> void:
	var s=State.new(); s.path="user://rain_unit.json"
	s.remember_event("box","Do / 1，Do")
	s.remember_event("box","先去唱机完整听完唱片","hint")
	check(s.event_log.size()==2 and s.event_log[1].kind=="hint","Player actions and viewed hints are recorded")
	var history=State.new(); history.path="user://rain_history_unit.json"
	history.remember_event("box","看过的引导","hint")
	for i in range(599): history.event_log.append({"view":"box","text":"操作 %d" % i,"kind":"action"})
	history.remember_event("box","操作 599")
	check(history.event_log.size()==600 and history.event_log[0].text=="看过的引导" and history.event_log.back().text=="操作 599","Old actions rotate out without deleting viewed hints")
	history.remember_event("box","操作 599")
	check(history.event_log.size()==600 and history.event_log[-2].text=="操作 599" and history.event_log[-1].text=="操作 599","Repeated player actions remain individually reviewable")
	var restored_history=State.new(); restored_history.path=history.path
	check(restored_history.load_save() and restored_history.event_log[0].text=="看过的引导","Long action history and hints survive save reload")
	check(not s.open_parcel() and not s.unlock() and not s.take_second() and not s.finish(),"Cannot skip chapter prerequisites")
	s.mark("lifted")
	check(not s.open_parcel(),"A single click cannot bypass the cord")
	for step in range(3): s.manipulate_parcel(step)
	s.hear("first")
	for note in State.MELODY: s.tap(note)
	check(not s.has("box"),"The box only evaluates a whole phrase on the latch")
	check(s.try_box(),"The listened phrase opens the latch")
	s.unlock()
	for i in range(5): s.swap_books(i,s.books.find(State.BOOK_ORDER[i]))
	check(not s.has("shelf"),"Correct order with wrong endpoints does not open shelf")
	s.flip_book(1); s.flip_book(4)
	s.take_second()
	check(not s.loosen(),"Glue needs physical progress")
	for i in range(6): s.clean_seam(i)
	check(not s.place_piece(0,1),"A piece cannot be forced into a differently oriented sector")
	check(not s.verify_record(),"An incomplete trial cannot complete the record")
	s.remove_piece(1)
	for i in range(6):
		while s.rotations[i]!=0: s.rotate_piece(i)
		s.place_piece(i,i)
	check(not s.has("repaired") and s.verify_record(),"Only a complete groove trial commits the repair")
	s.view="repair"; s.save()
	var resumed=State.new(); resumed.path=s.path
	check(resumed.load_save(),"New chapter must load its own serialized save")
	check(resumed.has("repaired") and resumed.view=="repair","Resume after repair")
	check(resumed.event_log==s.event_log,"Operation history survives a save reload")
	s.speed=65; s.record_offset=2
	s.hear("middle")
	check(not s.has("joined"),"Combined listening cannot skip evidence from each side")
	s.hear("low"); s.hear("high"); s.hear("middle")
	check(not s.walk("wood") and s.route_step==0,"Wrong path leaves the current checkpoint intact")
	for material in State.ROUTE: s.walk(material)
	check(not s.return_shop(),"At least one memory detail is needed")
	s.inspect_memory("hand")
	check(not s.return_shop(),"Observation alone does not skip the encounter")
	var npc=preload("res://scripts/npc_director.gd").new()
	for action in ["support","step"]:
		var world=npc.prepare(s,action); npc.apply(s,npc.fallback(world),action)
	s.return_shop(); s.untie()
	check(not s.finish(),"New chapter must finish memory climax before archiving")
	for i in range(3):
		var id=s.Climax.ORDER[i]
		s.climax.listen(id); s.climax.remember(id,id); s.climax.place(id,i)
	s.climax.splice(); s.climax.shift_track(1,-2); s.climax.shift_track(2,3); s.climax.combine()
	s.climax.reach_heartbeat()
	for i in range(3): s.climax.tap()
	s.climax.reveal_finished(); s.climax.keep(0); s.finish()
	check(s.has("filed"),"Physical filing completes chapter")
	s.save()
	var corrupt=FileAccess.open(s.path,FileAccess.WRITE); corrupt.store_string("broken"); corrupt.close()
	check(resumed.load_save() and resumed.has("filed"),"Corrupt primary save recovers verified backup")
	check(resumed.save(),"Recovered progress can be saved")
	corrupt=FileAccess.open(s.path,FileAccess.WRITE); corrupt.store_string("broken again"); corrupt.close()
	check(resumed.load_save() and resumed.has("filed"),"Saving after recovery must preserve a valid backup")
	if not failed: print("RAIN_STATE_OK ",count)
	quit(1 if failed else 0)
