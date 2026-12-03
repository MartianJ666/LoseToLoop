extends RefCounted
# A later chapter. First-chapter completion and its chosen memory remain intact.
const STAGES=["arrival","unwrap","contents","rings","needle","lake","awakening","surge","threshold","retreat","heartbeat","develop","routing","etch","seal","waiting"]
const KNOT_ORDER=[1,2,0]
const KNOT_DIR=[Vector2(-90,0),Vector2(90,0),Vector2(0,95)]
const RING_SPANS=[2,3,2]
const NEXT=[[1,3,2],[0,4,2],[1,5,3],[0,5,4],[3,6,1],[2,6,4]]
const NAMES=["雨里的孩子","阁楼的唱片","转身的脚步","走廊的长鸣","扶门的人","修复台前的我"]
const LINES=["车消失在路口，断掉的唱针还攥在手里", "父亲的旧唱片，套上落了一层灰", "话还没说完，对方已经转身", "医院走廊里，长鸣一直没有停", "有人扶着门，等孩子跨过门槛", "我以为自己只是在修复别人的唱片"]
var stage: String="arrival"
var beat: int=0
var knot: int=0
var photo_seen: bool=false
var rings: Array=[3,6,1]
var needle_taken: bool=false
var taps: int=0
var routes: Array=[0,0,0,0,0,0]
var pressed_beats: int=0
var seal_step: int=0
var tried_stop: bool=false
var error: String=""

func data() -> Dictionary:
	return {"stage":stage,"beat":beat,"knot":knot,"photo_seen":photo_seen,"rings":rings.duplicate(),"needle_taken":needle_taken,"taps":taps,"routes":routes.duplicate(),"pressed_beats":pressed_beats,"seal_step":seal_step,"tried_stop":tried_stop}

static func integer(n: Variant, lo: int, hi: int) -> bool:
	return (n is int or n is float) and is_finite(float(n)) and int(n)==n and n>=lo and n<=hi

static func valid(d: Variant) -> bool:
	if not d is Dictionary or d.get("stage") not in STAGES: return false
	for spec in [["beat",0,4],["knot",0,3],["taps",0,3],["pressed_beats",0,3],["seal_step",0,4]]:
		if not integer(d.get(spec[0]),spec[1],spec[2]): return false
	for key in ["photo_seen","needle_taken","tried_stop"]:
		if not d.get(key) is bool: return false
	for spec in [["rings",3,7],["routes",6,2]]:
		if not d.get(spec[0]) is Array or d[spec[0]].size()!=spec[1]: return false
		for n in d[spec[0]]:
			if not integer(n,0,spec[2]): return false
	var index=STAGES.find(d.stage)
	if index>STAGES.find("unwrap") and d.knot!=3: return false
	if index>STAGES.find("contents") and not d.photo_seen: return false
	if index>STAGES.find("rings") and not rings_open(d.rings): return false
	if index>STAGES.find("needle") and not d.needle_taken: return false
	if index>=STAGES.find("develop") and d.taps!=3: return false
	if index<STAGES.find("heartbeat") and d.taps!=0: return false
	if d.stage=="heartbeat" and d.taps>2: return false
	if index>=STAGES.find("etch") and not analyse(d.routes).ok: return false
	if index>=STAGES.find("seal") and d.pressed_beats!=3: return false
	if index<STAGES.find("etch") and d.pressed_beats!=0: return false
	if d.stage=="waiting" and d.seal_step!=4: return false
	if index<STAGES.find("seal") and d.seal_step!=0: return false
	if d.stage not in ["arrival","awakening"] and d.beat!=0: return false
	if d.stage=="arrival" and d.beat>2: return false
	return true

func restore(d: Dictionary) -> void:
	stage=d.stage; beat=int(d.beat); knot=int(d.knot); photo_seen=d.photo_seen
	rings=d.rings.duplicate(); routes=d.routes.duplicate()
	for a in [rings,routes]:
		for i in range(a.size()): a[i]=int(a[i])
	needle_taken=d.needle_taken; taps=int(d.taps); pressed_beats=int(d.pressed_beats)
	seal_step=int(d.seal_step); tried_stop=d.tried_stop

func advance_story() -> bool:
	if stage not in ["arrival","awakening"]: return false
	beat+=1
	if stage=="arrival" and beat==3: stage="unwrap"; beat=0
	elif stage=="awakening" and beat==5: stage="surge"; beat=0
	return true

func pull(id: int, movement: Vector2) -> bool:
	if stage!="unwrap" or knot>=3 or id<0 or id>2: return false
	if id!=KNOT_ORDER[knot]: error="这根绳被压住了，先看哪根绳头露在最上面"; return false
	var direction: Vector2=KNOT_DIR[id].normalized()
	if movement.dot(direction)<65 or absf(movement.cross(direction))>90:
		error="请顺着绳头方向向外拉长，绳圈尚未完全解开"; return false
	knot+=1; error=""
	if knot==3: stage="contents"
	return true

func inspect_photo() -> void:
	if stage=="contents": photo_seen=true

func open_box() -> bool:
	if stage!="contents": return false
	if not photo_seen: error="请先点击翻看照片背面，对照上面的凹槽线索"; return false
	stage="rings"; return true

static func rings_open(values: Array) -> bool:
	var port=0
	for i in range(3):
		if int(values[i])!=port: return false
		port=posmod(port+RING_SPANS[i],8)
	return port==7

func turn_ring(id: int, amount: int) -> void:
	if stage=="rings" and id>=0 and id<3: rings[id]=posmod(int(rings[id])+amount,8)

func release_lid() -> bool:
	if stage!="rings": return false
	if not rings_open(rings): error="铜环凹槽尚未完全连通，请从顶部入口沿凹槽对齐到中心"; return false
	stage="needle"; return true

func take_needle() -> bool:
	if stage!="needle": return false
	needle_taken=true; return true

func mount() -> bool:
	if stage!="needle" or not needle_taken: error="请先点击拿起铜盒里的黑唱针，再安装到唱头卡口"; return false
	stage="lake"; return true

func lower() -> bool:
	if stage!="lake": return false
	stage="awakening"; return true

func surge_finished() -> void:
	if stage=="surge": stage="threshold"

func stop_turntable() -> bool:
	if stage!="threshold": return false
	tried_stop=true; stage="retreat"; return true

func continue_record() -> bool:
	if stage not in ["threshold","retreat"]: return false
	stage="heartbeat"; return true

func return_to_choice() -> bool:
	if stage!="retreat": return false
	stage="threshold"; return true

func tap() -> bool:
	if stage!="heartbeat": return false
	taps+=1
	if taps==3: stage="develop"
	return true

func developed() -> void:
	if stage=="develop": stage="routing"

# Every memory is a permanent source. Selectors redirect grooves; none mute it.
# Both inner grooves accept at most three complete memories. A loop stays audible
# as repeated pulses, and congestion is computed from all six sources together.
static func analyse(values: Array) -> Dictionary:
	var paths=[]; var loads=[0,0]; var loops=[]
	for source in range(6):
		var path=[]; var current=source
		while current!=6 and not path.has(current):
			path.append(current); current=NEXT[current][int(values[current])]
		if current!=6: loops.append(source)
		else:
			loads[0 if path.back()==4 else 1]+=1
			path.append(6)
		paths.append(path)
	return {"ok":loops.is_empty() and loads[0]<=3 and loads[1]<=3,"paths":paths,"loads":loads,"loops":loops}

func turn_route(id: int, amount: int=1) -> void:
	if stage=="routing" and id>=0 and id<6: routes[id]=posmod(int(routes[id])+amount,3)

func test_routes() -> bool:
	if stage!="routing": return false
	var result=analyse(routes)
	if not result.loops.is_empty(): error="存在原地循环路线，请点击循环路径上的接点切换方向"; return false
	if result.loads[0]>3 or result.loads[1]>3: error="单条内圈承载超过 3 条路线，请调整接点分流到另一条内圈"; return false
	stage="etch"; return true

func press_beat() -> bool:
	if stage!="etch": return false
	pressed_beats=mini(3,pressed_beats+1)
	if pressed_beats==3: stage="seal"
	return true

func seal(action: int) -> bool:
	if stage!="seal" or action!=seal_step: return false
	seal_step+=1
	if seal_step==4: stage="waiting"
	return true
