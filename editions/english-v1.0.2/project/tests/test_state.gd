extends SceneTree
const Model=preload("res://scripts/state.gd")
var checks: int=0
var failures: int=0

func check(value: bool, message: String) -> void:
	checks+=1
	if not value:
		failures+=1
		push_error("FAILED: "+message)

func _initialize() -> void:
	var s=Model.new()
	s.save_path="user://test_state.json"
	check(not s.can_close(),"Cannot finish day before investigation")
	check(not s.install_core(),"Cannot install a core before finding it")
	check(not s.record_a_ready(),"Repair needs collected items")
	check(not s.try_drawer(["short","short","long"]),"Cannot open drawer just by guessing")
	check(not s.link_evidence("photo","musicbox"),"Cannot reveal memory before photo")
	s.mark("parcel")
	s.mark("needle_box")
	s.mark("sleeve")
	s.rpm=33
	s.needle=1
	check(not s.record_a_ready(),"Record remains locked until physical puzzles are solved")
	check(not s.complete_puzzle(2),"Cannot bypass floor and recorder")
	check(s.complete_puzzle(0),"Parcel opens cavity investigation")
	check(s.complete_puzzle(1),"Recorder enables floor route")
	check(s.complete_puzzle(2),"Floor discs unlock sleeve")
	check(s.record_a_ready(),"Physical clues enable valid repair")
	s.save_fragment("a",2.0)
	check(not s.has("a_repaired"),"Need to observe full fragment")
	s.save_fragment("a",6.01)
	check(s.has("a_repaired") and "pause" in s.evidence,"Repair creates persistent evidence")
	s.environment=true
	s.save_fragment("b",7.0)
	check(not s.has("knock_found"),"Second record waits for next day")
	check(not s.match_musicbox(0),"Wrong hypothesis does not unlock chapter")
	check(s.match_musicbox(1),"Shared pause links box and record")
	check(s.close_day() and s.day==2,"Deliberate close advances day")
	s.environment=false
	s.save_fragment("b",7.0)
	check(not s.has("knock_found"),"Raw rain is not yet isolated")
	s.environment=true
	s.save_fragment("b",7.0)
	check(s.has("knock_found"),"Environment fragment gives knock evidence")
	for shift in [-2,-1,0,2]:
		s.offset=shift
		s.save_fragment("compare",6.01)
		check(not s.has("aligned"),"Invalid alignment must not solve")
	s.offset=1
	s.save_fragment("compare",6.01)
	check(s.has("aligned"),"Valid pair yields a new interpretation")
	check(not s.try_drawer(["short","long","short"]),"Wrong sequence is reversible")
	check(not s.try_drawer(["short","short","long"]),"Old shortcut cannot bypass reenactment")
	check(s.complete_puzzle(3) and s.has("drawer_open"),"Reenactment yields photograph")
	check(not s.link_evidence("photo","knock"),"Unsupported association rejected")
	check(s.link_evidence("photo","musicbox"),"Two physical objects reveal memory")
	check(not s.can_remember(),"Evidence cannot bypass backroom")
	check(not s.complete_puzzle(5),"Cannot bypass sound gate")
	check(s.complete_puzzle(4),"Photo leads to sound gate")
	check(not s.can_remember(),"Lift remains required")
	check(s.complete_puzzle(5) and not s.can_remember(),"Core acquisition requires a separate installation")
	check(s.save_game(),"Uninstalled core can be saved")
	var before_install=Model.new()
	check(before_install.load_game(s.save_path) and before_install.has("puzzle_5") and not before_install.can_remember(),"Resume retains core without bypassing installation")
	check(s.install_core() and s.can_remember(),"Installed core permits memory")
	check(not s.install_core(),"Core cannot be installed twice")
	check(s.save_game(),"Save writes successfully")
	var restored=Model.new()
	check(restored.load_game(s.save_path),"Save can be read")
	check(restored.flags==s.flags and restored.evidence==s.evidence,"All clue progress survives")
	check(restored.offset==1 and restored.day==2 and restored.needle==1,"Parameters survive")
	check(not restored.add_evidence("photo"),"No duplicate evidence")
	s.finished=true
	s.muted=true
	s.save_game()
	restored.load_game(s.save_path)
	check(restored.finished and restored.muted,"Ending and silent setting persist")
	var corrupt_path="user://test_corrupt.json"
	var corrupt=FileAccess.open(corrupt_path,FileAccess.WRITE)
	corrupt.store_string('{"version":1,"flags":[],"day":2}')
	corrupt.close()
	check(not restored.load_game(corrupt_path),"Malformed save rejected without crash")
	check(restored.finished and restored.flags==s.flags,"Rejected save preserves live progress")
	corrupt=FileAccess.open(corrupt_path,FileAccess.WRITE)
	corrupt.store_string('{"version":1,"day":"broken"}')
	corrupt.close()
	check(not restored.load_game(corrupt_path),"Invalid numeric data rejected")
	corrupt=FileAccess.open(corrupt_path,FileAccess.WRITE)
	corrupt.store_string('{"version":1,"day":2,"finished":true,"flags":{"parcel":true,"memory_unlocked":true},"evidence":["photo","musicbox"]}')
	corrupt.close()
	check(restored.load_game(corrupt_path),"Legacy story save imports")
	check(not restored.finished and not restored.can_remember() and restored.has("parcel"),"Legacy clues persist without bypassing new campaign")
	var old_save=JSON.parse_string(FileAccess.get_file_as_string(s.save_path))
	old_save.version=2
	old_save.flags.erase("core_installed")
	corrupt=FileAccess.open(corrupt_path,FileAccess.WRITE); corrupt.store_string(JSON.stringify(old_save)); corrupt.close()
	check(restored.load_game(corrupt_path) and restored.finished and restored.has("core_installed"),"Completed v0.3 saves keep their ending")
	old_save.version=3
	corrupt=FileAccess.open(corrupt_path,FileAccess.WRITE); corrupt.store_string(JSON.stringify(old_save)); corrupt.close()
	check(restored.load_game(corrupt_path) and not restored.finished and not restored.can_remember(),"Current saves cannot forge ending without installation")
	old_save.flags={"core_installed":true}
	corrupt=FileAccess.open(corrupt_path,FileAccess.WRITE); corrupt.store_string(JSON.stringify(old_save)); corrupt.close()
	check(restored.load_game(corrupt_path) and not restored.has("core_installed"),"Installation without prerequisites is discarded")
	if failures==0: print("STATE_TESTS_OK: %d checks" % checks)
	quit(0 if failures==0 else 1)
