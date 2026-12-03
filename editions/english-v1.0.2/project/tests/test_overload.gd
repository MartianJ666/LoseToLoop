extends SceneTree
const T=preload("res://scripts/overload_state.gd")
const Rain=preload("res://scripts/rain_state.gd")
var count=0

func check(ok: bool, message: String) -> void:
	count+=1
	if not ok: push_error("OVERLOAD_STATE: "+message); quit(1)

func checkpoint(s: RefCounted) -> void:
	check(T.valid(s.data()),"Valid durable checkpoint: "+s.stage)
	var copy=T.new(); copy.restore(JSON.parse_string(JSON.stringify(s.data())))
	check(copy.data()==s.data(),"JSON round trip: "+s.stage)

func _initialize() -> void:
	var s=T.new(); checkpoint(s)
	check(not s.mount() and not s.lower() and not s.test_routes(),"Future modules cannot skip gates")
	for i in range(3): s.advance_story(); checkpoint(s)
	check(not s.pull(0,Vector2(-100,0)),"Buried end remains blocked")
	check(not s.pull(1,Vector2(30,0)),"Short tug does not pop knot")
	check(not s.pull(1,Vector2(-110,0)),"Wrong pull direction stays blocked")
	for i in T.KNOT_ORDER:
		check(s.pull(i,T.KNOT_DIR[i]),"Physical knot progression"); checkpoint(s)
	check(not s.open_box(),"Photo evidence precedes mother-box lock")
	s.inspect_photo(); check(s.open_box(),"Observed photo opens ring puzzle"); checkpoint(s)
	check(not s.release_lid(),"Misaligned copper slots stay closed")
	var ring_solutions=0
	for a in range(8):
		for b in range(8):
			for c in range(8):
				if T.rings_open([a,b,c]): ring_solutions+=1
	check(ring_solutions==1 and T.rings_open([0,2,5]),"Copper path has one continuous inlet-to-latch route")
	for i in range(3): s.turn_ring(i,[0,2,5][i]-s.rings[i])
	check(s.release_lid(),"Ring path releases actual lid"); checkpoint(s)
	check(not s.mount(),"Cannot mount an uncollected needle")
	check(s.take_needle() and s.mount(),"Collect and mount black needle"); checkpoint(s)
	check(s.lower(),"Blank master begins revelation"); checkpoint(s)
	for i in range(5): s.advance_story(); checkpoint(s)
	s.surge_finished(); checkpoint(s)
	check(s.stop_turntable() and s.tried_stop,"Stopping has a persistent consequence"); checkpoint(s)
	check(s.return_to_choice() and s.continue_record(),"Stopping is recoverable, not a hidden bad ending"); checkpoint(s)
	for i in range(3): s.tap(); checkpoint(s)
	s.developed(); checkpoint(s)
	check(not s.test_routes(),"Initial loops cannot be recorded")
	var found=0; var overloaded=0; var looped=0
	for code in range(729):
		var values=[]; var n=code
		for i in range(6): values.append(n%3); n=int(n/3)
		var result=T.analyse(values)
		check(result.paths.size()==6,"Every combination keeps all six memory sources")
		if result.ok:
			found+=1
			check(result.loads==[3,3],"All successful paths keep all memories and balance both inner grooves")
		elif not result.loops.is_empty(): looped+=1
		else: overloaded+=1
	check(found>1 and overloaded>0 and looped>0,"Puzzle has multiple solutions, genuine loops and congestion")
	s.routes=[0,1,1,1,1,1]; check(s.test_routes(),"One valid non-exclusive route begins etching"); checkpoint(s)
	for i in range(3): s.press_beat(); checkpoint(s)
	check(not s.seal(2),"Closing cannot precede writing and inserting record")
	for i in range(4): check(s.seal(i),"Physical repack stage "+str(i)); checkpoint(s)
	check(s.stage=="waiting", "Later story remains open")
	var malformed=s.data(); malformed.routes[0]=99
	check(not T.valid(malformed),"Invalid selector rejected before graph traversal")
	malformed=s.data(); malformed.stage="unknown"; check(not T.valid(malformed),"Unknown stage rejected")
	malformed=s.data(); malformed.rings[0]=INF; check(not T.valid(malformed),"Non-finite save number rejected")
	malformed=s.data(); malformed.routes=[0,0,0,0,0,0]; check(not T.valid(malformed),"Impossible completed routing rejected")
	malformed=s.data(); malformed.needle_taken=false; check(not T.valid(malformed),"Completed story requires mounted needle")
	var rain=Rain.new(); rain.path="user://overload_state_test.json"
	rain.flags={"filed":true,"tag":true}; rain.overload=s
	check(rain.save(),"Mainline serializes the later chapter")
	var resumed=Rain.new(); resumed.path=rain.path
	check(resumed.load_save() and resumed.overload.data()==s.data(),"Mainline restores completed later chapter")
	var old=JSON.parse_string(FileAccess.get_file_as_string(rain.path)); old.erase("overload")
	check(rain.valid(old),"Shipped v0.6.5 and previous climax saves migrate without new field")
	var f=FileAccess.open(rain.path,FileAccess.WRITE); f.store_string(JSON.stringify(old)); f.close()
	check(resumed.load_save() and resumed.has("filed") and resumed.overload.stage=="arrival", "Old completion is retained with the new parcel available")
	print("OVERLOAD_STATE_OK: ",count," checks; solutions=",found,", loops=",looped,", congestion=",overloaded)
	quit()
