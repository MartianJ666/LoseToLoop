extends SceneTree
const Model=preload("res://scripts/state.gd")
var checks: int=0
var failures: int=0

func check(value: bool, message: String) -> void:
	checks+=1
	if not value: failures+=1; push_error("FAILED: "+message)

func _initialize() -> void:
	for id in ["keys","hand","stool"]:
		var target=preload("res://scripts/ui/object_hit.gd").new()
		target.outline=PackedVector2Array(preload("res://scripts/ui/memory_fragments.gd").REGIONS[id])
		check(Geometry2D.is_point_in_polygon(target.center_point(),target.outline),"Physical focus point is inside "+id)
		target.free()
	var s=Model.new()
	s.save_path="user://test_story.json"
	check(not s.observe_memory("keys") and not s.remember_as(0) and not s.finish_chapter(),"Story cannot bypass physical campaign")
	s.mark("memory_unlocked")
	for i in range(6): s.mark("puzzle_%d" % i)
	s.install_core()
	check(not s.observe_memory("unknown"),"Unknown details cannot count as observations")
	check(s.observe_memory("hand") and not s.observe_memory("hand"),"Observations are independent of order and not duplicated")
	check(not s.memory_complete() and not s.finish_chapter(),"One detail cannot complete a recollection")
	s.mark("ledger_1"); s.observe_memory("stool"); s.save_game()
	var r=Model.new()
	check(r.load_game(s.save_path) and r.has("memory_stool") and not r.memory_complete(),"Partial recollection and optional reading survive save")
	s.observe_memory("keys")
	check(s.memory_complete() and not s.finished,"All observations enable reflection without auto-finishing")
	check(not s.remember_as(7) and not s.finish_chapter(),"A deliberate valid note is required before filing")
	check(s.remember_as(0) and s.record_name()=="等一等","Interpretation is a saved choice")
	check(s.remember_as(1) and s.record_name()=="空拍" and not s.has("memory_name_wait"),"Neutral interpretation is equally valid and replaces the old name")
	s.save_game(); r.load_game(s.save_path)
	check(r.record_name()=="空拍" and not r.finished and r.has("memory_returned"),"An unfiled note survives interruption")
	check(s.finish_chapter() and s.has("record_filed") and s.finished,"Filing closes the chapter")
	check(not s.finish_chapter() and not s.remember_as(0),"Completed note cannot be overwritten by replay")
	s.mark("third_note"); s.save_game(); r.load_game(s.save_path)
	check(r.finished and r.record_name()=="空拍" and r.has("third_note"),"Ending, neutral name and hook persist")
	var legacy=Model.new()
	for flag in ["memory_unlocked","core_installed"]: legacy.mark(flag)
	for i in range(6): legacy.mark("puzzle_%d" % i)
	legacy.finished=true; legacy.save_game(s.save_path); r.load_game(s.save_path)
	check(r.finished and not r.memory_complete(),"Already-completed saves remain completed without invented memories")
	check(preload("res://scripts/story.gd").evidence_body(r,"unknown")!="","Old unsupported clues have a safe fallback")
	if failures==0: print("STORY_RULES_OK: %d checks" % checks)
	quit(0 if failures==0 else 1)
