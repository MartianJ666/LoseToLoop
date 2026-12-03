extends SceneTree
const S=preload("res://scripts/climax_state.gd")
const Rain=preload("res://scripts/rain_state.gd")
var checks=0
var failed=false
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: push_error(why); failed=true
func _initialize() -> void:
	var s=S.new()
	check(not s.place(2,0),"Unheard evidence cannot be placed")
	check(not s.splice() and not s.combine() and not s.tap() and not s.keep(0),"No shortcut across steps")
	for i in range(5): s.listen(i)
	check(not s.place(2,0),"Unlabelled recording cannot be placed")
	check(not s.remember(2,1) and not s.named[2],"Wrong association does not name the recording")
	for i in range(5): check(s.remember(i,i),"Heard recording accepts its matching name")
	s.place(1,0); s.place(0,1); s.place(4,2)
	check(not s.splice(),"A full bell and passing car contradict the tied indoor bell")
	s.place(2,0); s.place(2,1)
	check(s.slots==[0,2,4],"Moving occupied strips swaps, never duplicates")
	s.place(2,0)
	check(s.splice(),"Three matching environments unlock shared signal")
	check(not s.combine(),"Starting phases do not already solve the second puzzle")
	s.shift_track(1,-2); s.shift_track(2,3)
	check(s.combine(),"Three coincident transients unlock overload")
	check(not s.tap() and not s.keep(2),"Overload cannot bypass heartbeat")
	s.reach_heartbeat(); s.tap(); s.tap()
	var m=Rain.new(); m.path="user://climax-test.json"; m.flags.tag=true; m.view="climax"; m.climax=s
	check(m.save(),"Partial heartbeat is written to disk")
	var loaded=Rain.new(); loaded.path=m.path
	check(loaded.load_save() and loaded.climax.taps==2 and loaded.view=="climax","Partial heartbeat resumes")
	check(loaded.climax.named==[true,true,true,true,true],"Recording names survive save and reload")
	check(not loaded.finish(),"Archive cannot bypass choosing a memory")
	loaded.climax.tap(); loaded.climax.reveal_finished(); loaded.climax.keep(1)
	check(loaded.finish() and loaded.notes.filed.contains(S.MEMORIES[1]),"Choice changes actual archived note")
	check(loaded.save(),"Resolved state serializes")
	var raw=JSON.parse_string(FileAccess.get_file_as_string(m.path))
	check(loaded.valid(raw),"Serialized resolved state is valid")
	var unnamed=raw.duplicate(true); unnamed.climax.named[2]=false
	check(not loaded.valid(unnamed),"Placed recordings must keep their names")
	var legacy=raw.duplicate(true); legacy.climax.erase("named")
	check(loaded.valid(legacy),"Older saves without names remain readable")
	for bad in [{"taps":99},{"choice":5},{"stage":"evil"},{"shifts":[0,2,3]},{"slots":[2,2,4]},{"heard":[true]}]:
		var d=raw.duplicate(true); d.climax.merge(bad,true); check(not loaded.valid(d),"Reject malformed climax: "+str(bad.keys()))
	var old=raw.duplicate(true); old.erase("climax"); old.view="ending"
	check(loaded.valid(old),"Pre-feature completed saves remain readable")
	var f=FileAccess.open(m.path,FileAccess.WRITE); f.store_string(JSON.stringify(old)); f.close()
	check(loaded.load_save() and loaded.has("filed") and loaded.view=="ending","Old completion is not revoked")
	if not failed: print("CLIMAX_STATE_OK: ",checks," checks")
	quit(1 if failed else 0)
