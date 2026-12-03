extends RefCounted
# Six interactive puzzles. Transient manipulation resets on re-entry; solved rooms persist.
const FLOOR = [["glass","metal","water","wood","metal"],["metal","wood","metal","glass","water"],["start","wood","wood","metal","wood"],["water","metal","glass","wood","water"]]
const ROUTE = ["wood","wood","metal","water","wood"]
const REPLAY = ["cup","half","bell","full"]
const DISC_TARGET = [2,5,1]
var stage: int = 0
var solved: Array = [false,false,false,false,false,false]
var muted: bool = false
var save_path: String = "user://acoustic_workshop.json"
var tool: bool = false
var tool_selected: bool = false
var hollow_heard: bool = false
var recorder: bool = false
var tile: Vector2i = Vector2i(0,2)
var steps: Array = []
var visited: Array = [Vector2i(0,2)]
var rotations: Array = [0,0,0]
var symbols: Array = []
var sequence: Array = []
var drawer: int = 0
var ringing: bool = false
var armed: bool = false
var capture_time: float = 0.0
var sample: bool = false
var loop_on: bool = false
var machine_pos: Vector2 = Vector2(858,465)
var slots: Array = ["", ""]
var enabled: Array = [true,true]
var slot: int = 0
var zone: int = 0
var latched: bool = false
var core: bool = false
var feedback: String = ""

func enter(index: int) -> void:
	stage=clampi(index,0,5)
	tool=false; tool_selected=false; hollow_heard=false; recorder=false
	tile=Vector2i(0,2); steps=[]; visited=[tile]
	rotations=[0,0,0]; symbols=[]; sequence=[]; drawer=0
	ringing=false; armed=false; capture_time=0; sample=false; loop_on=false
	machine_pos=Vector2(858,465); slots=["",""]; enabled=[true,true]
	slot=0; zone=0; latched=false; core=false; feedback=""

func finish() -> void:
	solved[stage]=true

func knock(index: int) -> String:
	if tool_selected and tool:
		if index==4 and hollow_heard:
			recorder=true; finish()
			return "撬开了，里面藏着一台录音机"
		return "这里好像没缝，先敲敲听听"
	if index==4:
		hollow_heard=true
		return "咚，尾音比别处长，下沿还有道细缝"
	return "笃，声音很短，背后应该是实心的"

func walk(next: Vector2i) -> bool:
	if next.x<0 or next.x>=5 or next.y<0 or next.y>=4: return false
	if absi(next.x-tile.x)+absi(next.y-tile.y)!=1: return false
	tile=next; steps.append(FLOOR[next.y][next.x]); visited.append(next)
	return true

func lift_floor() -> bool:
	if steps==ROUTE and tile==Vector2i(3,0): finish(); return true
	return false

func discs_aligned() -> bool:
	return rotations==DISC_TARGET

func symbol_input(symbol: int) -> bool:
	if not discs_aligned(): return false
	symbols.append(symbol)
	if symbols.size()<3: return false
	var correct=symbols==[1,0,2]
	symbols=[]
	if correct: finish()
	return correct

func act(action: String) -> bool:
	sequence.append(action)
	if action=="half": drawer=1
	if action=="full": drawer=2
	if sequence.size()<4: return false
	var correct=sequence==REPLAY
	if correct: finish()
	else: sequence=[]; drawer=0
	return correct

func tick(delta: float) -> bool:
	if not (armed and ringing): return false
	capture_time+=delta
	if capture_time>=2.0:
		capture_time=2.0; armed=false; sample=true
		return true
	return false

func gate_open() -> bool:
	return ringing or (sample and loop_on and machine_pos.distance_to(Vector2(375,365))<185)

func cross_gate() -> bool:
	if ringing: return false
	if gate_open(): finish(); return true
	return false

func active(source: String) -> bool:
	return (slots[0]==source and enabled[0]) or (slots[1]==source and enabled[1])

func record_source(source: String) -> bool:
	if source not in ["A","B","C"]: return false
	if source=="A" and zone!=0: return false
	if source=="C" and zone!=2: return false
	if source!="C" and zone==2: return false
	feedback=""
	slots[slot]=source; enabled[slot]=true
	check_platform()
	return true

func check_platform() -> void:
	if zone==2 and not active("B"):
		zone=1
		feedback="支撑平台的声音停了，平台缓缓落回下层"

func move_inside() -> bool:
	if zone!=0 or not (active("A") or latched): return false
	zone=1; return true

func latch() -> bool:
	if zone!=1: return false
	latched=true; return true

func ascend() -> bool:
	if zone!=1 or not active("B"): return false
	zone=2; return true

func open_cabinet() -> bool:
	if zone!=2 or not active("B") or not active("C"): return false
	core=true; return true

func leave() -> bool:
	if zone!=1 or not (latched or active("A")): return false
	zone=0
	if core: finish()
	return true

func save_game() -> bool:
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify({"version":1,"stage":stage,"solved":solved,"muted":muted}))
	file.close()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(save_path): return false
	var data=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary or data.get("version")!=1: return false
	var values=data.get("solved")
	if not values is Array or values.size()!=6: return false
	for value in values:
		if not value is bool: return false
	if not data.get("stage") is float and not data.get("stage") is int: return false
	solved=values.duplicate(); muted=bool(data.get("muted",false))
	var unlocked=0
	while unlocked<5 and solved[unlocked]: unlocked+=1
	enter(clampi(int(data.stage),0,unlocked))
	return true
