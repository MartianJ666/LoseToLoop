extends SceneTree
const Model=preload("res://scripts/puzzle_state.gd")
var checks: int=0
func check(value: bool, description: String) -> void:
	checks+=1
	if not value: push_error("PUZZLE TEST FAILED: "+description); quit(1)

func _initialize() -> void:
	var m=Model.new()
	m.save_path="user://qa_puzzle_rules.json"
	m.knock(0); check(not m.hollow_heard,"Solid panel")
	m.knock(4); check(m.hollow_heard and not m.solved[0],"Hearing does not open panel")
	m.tool=true; m.tool_selected=true
	m.knock(3); check(not m.solved[0],"Tool on wrong panel")
	m.knock(4); check(m.solved[0] and m.recorder,"Tool and cavity")
	m.enter(1)
	check(not m.walk(Vector2i(2,2)),"No teleporting")
	check(not m.walk(Vector2i(1,1)),"No diagonal movement")
	check(not m.lift_floor(),"Cannot dig from wrong location")
	for cell in [Vector2i(1,2),Vector2i(1,1),Vector2i(2,1),Vector2i(2,0),Vector2i(3,0)]: check(m.walk(cell),"Adjacent move")
	check(m.lift_floor(),"Matching recording and terminal tile")
	m.enter(2)
	for symbol in [1,0,2]: m.symbol_input(symbol)
	check(not m.solved[2],"Cannot guess symbols before assembling image")
	m.rotations=[2,5,1]
	for symbol in [0,1,2]: m.symbol_input(symbol)
	check(not m.solved[2],"Wrong sequence clears input")
	for symbol in [1,0,2]: m.symbol_input(symbol)
	check(m.solved[2],"Aligned image yields sequence")
	m.enter(3)
	for action in ["cup","full","bell","half"]: m.act(action)
	check(not m.solved[3] and m.drawer==0,"Wrong reenact resets apparatus")
	for action in Model.REPLAY: m.act(action)
	check(m.solved[3],"Correct physical reenactment")
	m.enter(4); m.armed=true
	m.tick(3); check(not m.sample,"Cannot record absent sound")
	m.ringing=true; m.tick(1); check(not m.sample,"Need complete sample")
	m.tick(1.1); check(m.sample,"Complete sample recorded")
	check(not m.cross_gate(),"Hands occupied while ringing")
	m.ringing=false; m.loop_on=true
	check(not m.cross_gate(),"Recording out of range")
	m.machine_pos=Vector2(438,399)
	check(m.cross_gate(),"Loop sustains gate in range")
	m.enter(5)
	check(not m.move_inside(),"Door initially closed")
	check(not m.record_source("C"),"Cannot sample remote upper floor")
	m.record_source("A"); check(m.move_inside(),"A opens entrance")
	check(not m.record_source("A"),"A source stays outside; closed door cannot be bypassed by remote sampling")
	check(not m.ascend(),"No lift without B")
	m.slot=1; m.record_source("B"); check(m.ascend(),"B powers lift")
	m.record_source("C")
	check(m.zone==1 and not m.active("B"),"Overwriting B safely lowers platform")
	m.slot=0; m.record_source("B"); m.ascend()
	check(m.open_cabinet(),"B plus C opens upper cabinet")
	m.zone=1; check(not m.leave(),"No exit through closed entrance")
	check(m.latch() and m.leave() and m.solved[5],"Mechanical latch replaces A and allows escape")
	check(m.save_game(),"Save workshop progress")
	var loaded=Model.new(); loaded.save_path=m.save_path
	check(loaded.load_game() and loaded.solved==m.solved,"Load all completed puzzles")
	print("PUZZLE_RULES_OK: %d checks" % checks)
	quit()
