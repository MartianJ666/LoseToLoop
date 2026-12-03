extends SceneTree
const State=preload("res://scripts/rain_state.gd")
const Director=preload("res://scripts/npc_director.gd")
var count=0
var failed=false
func check(ok: bool,message: String) -> void:
	count+=1
	if not ok: push_error(message); failed=true
func permutations(values: Array) -> Array:
	if values.is_empty(): return [[]]
	var result=[]
	for value in values:
		var rest=values.duplicate(); rest.erase(value)
		for tail in permutations(rest): result.append([value]+tail)
	return result
func _initialize() -> void:
	var s=State.new(); s.path="user://emergent_unit.json"
	s.mark("lifted")
	check(not s.manipulate_parcel(2) and s.parcel_step==0,"Cannot skip the loop or wet paper")
	s.manipulate_parcel(0); s.view="parcel"; s.save()
	var restored=State.new(); restored.path=s.path
	check(restored.load_save() and restored.parcel_step==1,"Cord can resume from partial opening")
	var legacy=JSON.parse_string(FileAccess.get_file_as_string(s.path))
	legacy.version=1
	for key in ["parcel_step","book_flips","record_offset","npc_trust","npc_pressure","npc_turns","npc_last","npc_history","clean_seams"]: legacy.erase(key)
	legacy.flags={"parcel":true,"shelf":true,"joined":true,"returned":true,"loosened":true}
	var legacy_file=FileAccess.open("user://legacy_migration.json",FileAccess.WRITE); legacy_file.store_string(JSON.stringify(legacy)); legacy_file.close()
	var migrated=State.new(); migrated.path="user://legacy_migration.json"
	check(migrated.load_save() and migrated.parcel_step==3 and migrated.has("memory_exchange") and not migrated.clean_seams.has(false),"Version-one completed evidence migrates without replaying new prerequisites")
	for step in [1,2]: s.manipulate_parcel(step)
	s.hear("first")
	for note in [0,0,0,0,0,0,0]: s.tap(note)
	check(s.knock.size()==7 and not s.has("box"),"Wrong partial input is not a correctness oracle")
	check(not s.try_box() and s.knock.size()==7,"Wrong full phrase is preserved for editing")
	s.undo_note(true)
	for note in State.MELODY: s.tap(note)
	check(s.try_box(),"Original six pitches and seven-note phrase remain playable")
	# Exhaust all permutations and orientations: one physical connection, no
	# dependence on a hardcoded permutation check or hidden extra solutions.
	var solutions=0
	for order in permutations([0,1,2,3,4]):
		for mask in range(32):
			s.books=order
			for i in range(5): s.book_flips[i]=bool(mask&(1<<i))
			if s.connected_books()==5 and s.book_ports(int(order[4]))[1]==5: solutions+=1
	check(solutions==1,"Book connection has exactly one solution among 3840 configurations")
	var record=State.new(); record.pieces=[2,3,4,5,0,1]; record.rotations=[4,4,4,4,4,4]
	check(record.groove_connected(),"A continuous ring rotated as a whole is accepted")
	record.pieces=[2,1,0,3,4,5]; record.rotations=[2,0,4,0,0,0]
	check(not record.groove_connected(),"A forced-looking material blend with broken physical grooves is rejected")
	record.rotations[0]=0
	check(not record.groove_connected(),"One displaced groove breaks the whole ring")
	for strategy in [["support","step"],["wait","wait","wait","step"],["step","back","wait","wait","step"]]:
		var actor=State.new(); actor.path="user://npc_strategy.json"; actor.flags["door"]=true; actor.flags["memory_hand"]=true
		var npc=Director.new()
		for action in strategy:
			var world=npc.prepare(actor,action); npc.apply(actor,npc.fallback(world),action)
		check(actor.has("memory_exchange"),"Recoverable, alternate NPC strategy: "+str(strategy))
	var npc=Director.new(); var world=npc.context(s,"wait")
	var forged={"answers":{"door_response":{"type":"choice","choice":"finish_chapter","confidence":1,"probabilities":{"finish_chapter":1}}}}
	check(npc.validate_answer(forged,world).provider=="offline","Model cannot invent a state-changing action")
	for invalid in [null,{"answers":[]},{"answers":{"door_response":null}},{"answers":{"door_response":{"type":"choice","choice":"hold","confidence":.1,"probabilities":{"hold":1}}}}]:
		check(npc.validate_answer(invalid,world).provider=="offline","Malformed/uncertain decision falls back")
	var good={"answers":{"door_response":{"type":"choice","choice":"hold","confidence":.9,"probabilities":{"hold":.8,"guard":.2}}}}
	check(npc.validate_answer(good,world).provider=="jev","Official typed answer accepted with matching legal actions")
	s.flags["repaired"]=true; s.flags["low"]=true; s.flags["high"]=true
	s.speed=65; s.record_offset=0; s.hear("middle")
	check(not s.has("joined"),"Correct interval alone is insufficient")
	s.speed=0; s.record_offset=2; s.hear("middle")
	check(not s.has("joined"),"Correct phase alone is insufficient")
	s.speed=65; s.hear("middle")
	check(s.has("joined"),"Two independently adjusted rules unlock the recollection")
	if not failed: print("EMERGENT_RULES_OK: ",count," checks, 3840 shelf states, 3 NPC strategies")
	quit(1 if failed else 0)
