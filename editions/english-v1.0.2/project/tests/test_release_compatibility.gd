extends SceneTree
const State=preload("res://scripts/rain_state.gd")
var count=0
var failed=false
func check(ok: bool,message: String) -> void:
	count+=1
	if not ok: push_error(message); failed=true
func _initialize() -> void:
	var old_root="Godot/app_userdata/失谐周期 · Lose To Loop"
	check(ProjectSettings.get_setting("application/config/use_custom_user_dir",false),"Release retains the shipped save location independently of the visible title")
	check(ProjectSettings.get_setting("application/config/use_custom_user_dir.mobile",true)==false,"Android keeps its original application-private save directory")
	check(OS.get_user_data_dir().replace("\\","/").ends_with(old_root),"Windows user:// resolves to the original official directory")
	check(State.new().path=="user://rain_chapter_v1.json","Official chapter path is not the rebuild preview")
	var stages=[
		{"view":"intro","flags":{},"step":1},
		{"view":"intro","flags":{"intro_seen":true},"step":3,"expected":"room"},
		{"view":"parcel","flags":{"lifted":true}},
		{"view":"box","flags":{"lifted":true,"parcel":true,"melody":true}},
		{"view":"shelf","flags":{"parcel":true,"box":true,"score":true,"shelf":true}},
		{"view":"player","flags":{"parcel":true,"shelf":true,"second":true,"loosened":true,"repaired":true,"joined":true}},
		{"view":"ending","flags":{"parcel":true,"shelf":true,"loosened":true,"repaired":true,"joined":true,"door":true,"returned":true,"tag":true,"filed":true}},
		{"view":"file","flags":{"tag":true,"filed":true},"expected":"ending"},
	]
	for i in range(stages.size()):
		var stage=stages[i]
		var d={"version":1,"flags":stage.flags,"knock":[],"books":[2,0,4,1,3] if stage.flags.has("shelf") else [0,1,2,3,4],"pieces":[0,1,2,3,4,5] if stage.flags.has("repaired") else [-1,-1,-1,-1,-1,-1],"rotations":[0,0,0,0,0,0],"route_step":3 if stage.flags.has("door") else 0,"speed":50,"assist":false,"muted":false,"view":stage.view,"prologue_step":stage.get("step",0),"notes":{},"hint_level":0}
		var path="user://release_compatibility_%d.json" % i
		var bytes=JSON.stringify(d); var file=FileAccess.open(path,FileAccess.WRITE); file.store_string(bytes); file.close()
		var s=State.new(); s.path=path
		var expected=stage.get("expected",stage.view)
		check(s.load_save() and s.view==expected and s.has("filed")==stage.flags.has("filed"),"Old checkpoint resumes safely: "+stage.view)
		check(FileAccess.get_file_as_string(path)==bytes,"Reading does not overwrite the old checkpoint")
		if stage.view=="intro" and stage.get("step",0)==1: check(s.opening_beat==3,"Old package narration resumes at the package shot")
		if stage.flags.has("shelf"): check(s.connected_books()==5,"Old solved shelf gains the new orientations")
		if stage.flags.has("joined"): check(s.record_offset==2 and s.has("joined"),"Already heard recollection remains unlocked")
		if stage.flags.has("returned"): check(s.has("memory_exchange"),"Completed old doorway does not require replay")
		check(s.save(),"Migrated checkpoint saves normally")
		var restored=State.new(); restored.path=path
		check(restored.load_save() and restored.view==expected and restored.flags==s.flags,"Schema-two round trip preserves progress")
		DirAccess.remove_absolute(path); DirAccess.remove_absolute(path+".bak")
	# Current production saves with partially completed teaching round-trip intact.
	var teaching=State.new(); teaching.path="user://release_teaching_compatibility.json"
	teaching.opening_beat=2; teaching.tutorials={"_words":1,"parcel":1,"melody":99}
	teaching.flags["lifted"]=true; teaching.parcel_step=1; teaching.view="parcel"
	check(teaching.save(),"Production teaching checkpoint saves")
	var resumed=State.new(); resumed.path=teaching.path
	check(resumed.load_save() and resumed.parcel_step==1 and resumed.tutorials==teaching.tutorials and resumed.opening_beat==2,"Production save retains partial and skipped lessons")
	var data=JSON.parse_string(FileAccess.get_file_as_string(teaching.path))
	data.erase("opening_beat"); data.erase("tutorials")
	check(resumed.valid(data),"v0.6.3 schema two checkpoint remains accepted")
	data["opening_beat"]="broken"; check(not resumed.valid(data),"Malformed opening checkpoint is rejected safely")
	data["opening_beat"]=5; check(not resumed.valid(data),"Invalid opening shot is rejected safely")
	DirAccess.remove_absolute(teaching.path); DirAccess.remove_absolute(teaching.path+".bak")
	if not failed: print("RELEASE_COMPATIBILITY_OK: ",count," checks, eight checkpoints including interrupted commits")
	quit(1 if failed else 0)
