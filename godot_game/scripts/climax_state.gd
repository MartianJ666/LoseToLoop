extends RefCounted
# Physical edit decisions, not elapsed animation, form the durable checkpoints.
const ORDER=[2,0,4]
const TITLES=["鞋底与杯沿","街口的铃声","门外的风","雨里的脚步","收店以后"]
const SOUNDS=["脚步停下，杯子落在木台上", "清脆的铃声，随后一声车鸣", "风穿过门缝，铃响到一半停了", "急促的脚步，雨声一直没有停", "椅子被拉开，两只杯子轻碰"]
const MEMORIES=["他扶着门，等我跨过门槛", "我进门后，他把热水放在手边", "下雨就晚一点，东西给你留着"]
const CAPTIONS=["那扇门一直没有关", "杯子放在够得着的地方", "有人替我留着这些东西"]
const PATTERN=[0,3,5]
const BASE=[0,2,5]
var stage: String="collect"
var slots: Array=[-1,-1,-1]
var heard: Array=[false,false,false,false,false]
var named: Array=[false,false,false,false,false]
var shifts: Array=[0,0,0]
var taps: int=0
var choice: int=-1
var error: String=""

func data() -> Dictionary:
	return {"stage":stage,"slots":slots.duplicate(),"heard":heard.duplicate(),"named":named.duplicate(),"shifts":shifts.duplicate(),"taps":taps,"choice":choice}

static func valid(d: Variant) -> bool:
	if not d is Dictionary: return false
	if d.get("stage") not in ["collect","align","overload","heartbeat","reveal","choose","resolved"]: return false
	for spec in [["slots",3,-1,4],["shifts",3,0,7]]:
		var a=d.get(spec[0])
		if not a is Array or a.size()!=spec[1]: return false
		for n in a:
			if not (n is int or n is float) or not is_finite(float(n)) or int(n)!=n or n<spec[2] or n>spec[3]: return false
	var used=[]
	for n in d.slots:
		if n!=-1:
			if used.has(int(n)): return false
			used.append(int(n))
	if not d.get("heard") is Array or d.heard.size()!=5: return false
	for b in d.heard:
		if not b is bool: return false
	var remembered=d.get("named",d.heard)
	if not remembered is Array or remembered.size()!=5: return false
	for i in range(5):
		if not remembered[i] is bool or (remembered[i] and not d.heard[i]): return false
	for id in d.slots:
		if id!=-1 and not remembered[int(id)]: return false
	for spec in [["taps",0,3],["choice",-1,2]]:
		var n=d.get(spec[0])
		if not (n is int or n is float) or not is_finite(float(n)) or int(n)!=n or n<spec[1] or n>spec[2]: return false
	if d.shifts[0]!=0: return false
	if d.stage!="collect":
		for i in range(3):
			if int(d.slots[i])!=ORDER[i]: return false
		for i in ORDER:
			if not d.heard[i]: return false
	if d.stage in ["overload","heartbeat","reveal","choose","resolved"]:
		for i in range(3):
			if int(d.shifts[i])!=[0,6,3][i]: return false
	if d.stage in ["reveal","choose","resolved"] and d.taps!=3: return false
	if d.stage in ["collect","align","overload"] and d.taps!=0: return false
	if d.stage=="heartbeat" and d.taps>2: return false
	if d.stage!="resolved" and d.choice!=-1: return false
	if d.stage=="resolved" and d.choice==-1: return false
	return true

func restore(d: Dictionary) -> void:
	stage=d.stage; slots=d.slots.duplicate(); shifts=d.shifts.duplicate(); heard=d.heard.duplicate()
	named=d.get("named",heard).duplicate()
	for i in range(3): slots[i]=int(slots[i]); shifts[i]=int(shifts[i])
	taps=int(d.taps); choice=int(d.choice)

func listen(id: int) -> void:
	if id>=0 and id<5: heard[id]=true

func remember(id: int, title_id: int) -> bool:
	if stage!="collect" or id<0 or id>4 or not heard[id]: return false
	if title_id!=id: error="这个名字和录音里的声音对不上，再听一遍试试"; return false
	named[id]=true; return true

func place(id: int, slot: int) -> bool:
	if stage!="collect" or id<0 or id>4 or slot<0 or slot>2: return false
	if not heard[id]: error="请先点击试听本段录音，声音文字将记录在下方"; return false
	if not named[id]: error="先给这段录音写下名字，再放到照片下面"; return false
	var old=slots.find(id)
	if old!=-1: slots[old]=slots[slot]
	slots[slot]=id; return true

func splice() -> bool:
	if stage!="collect": return false
	if slots.has(-1): error="尚有照片未分配录音，请选中录音后点击照片下方的空位"; return false
	if slots!=ORDER: error="录音与照片场景不匹配，请对照门铃完整度与脚步状态重新排列"; return false
	stage="align"; return true

func shift_track(id: int, amount: int) -> void:
	if stage=="align" and id in [1,2]: shifts[id]=posmod(int(shifts[id])+amount,8)

func pulse_positions(id: int) -> Array:
	var values=[]
	for tick in PATTERN: values.append(posmod(tick+BASE[id]+int(shifts[id]),8))
	values.sort(); return values

func combine() -> bool:
	if stage!="align": return false
	if pulse_positions(0)!=pulse_positions(1) or pulse_positions(0)!=pulse_positions(2):
		error="三组敲击尚未对齐，请移动下方两条胶片，使三处敲击声完全重合"; return false
	stage="overload"; return true

func reach_heartbeat() -> void:
	if stage=="overload": stage="heartbeat"

func tap() -> bool:
	if stage!="heartbeat": return false
	taps=mini(3,taps+1)
	if taps==3: stage="reveal"
	return true

func reveal_finished() -> void:
	if stage=="reveal": stage="choose"

func keep(id: int) -> bool:
	if stage!="choose" or id<0 or id>2: return false
	choice=id; stage="resolved"; return true
