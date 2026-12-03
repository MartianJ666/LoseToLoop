extends RefCounted

const STAGES=["return","order","spacing","needle","parcel","recognition","door","outside","end"]
const MOMENTS=["走廊里的孩子","唱片行角落的少年","把唱片放在门口","雨夜走进唱片行","刻下空白母盘","过载后回到门前"]
const ORDER=[3,0,5,1,4,2]
const GAPS=[1,2,1,3,2]
const RETURN_COUNT=4
const RECOGNITION_COUNT=6
const OUTSIDE_COUNT=6
var stage="return"
var beat=0
var order: Array=ORDER.duplicate()
var selected=-1
var gaps: Array=[1,1,1,1,1]
var focus: Array=[false,false,false,false,false,false]
var needle_placed=false
var door_hold=0.0
var parcel_seen=0

func data() -> Dictionary:
	return {"stage":stage,"beat":beat,"order":order.duplicate(),"selected":selected,"gaps":gaps.duplicate(),"focus":focus.duplicate(),"needle_placed":needle_placed,"door_hold":door_hold,"parcel_seen":parcel_seen}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or d.get("stage") not in STAGES: return false
	if not integral(d.get("beat"),0,6): return false
	if d.has("parcel_seen") and not integral(d.parcel_seen,0,7): return false
	if not integral(d.get("selected"),-1,5): return false
	if not d.get("order") is Array or d.order.size()!=6: return false
	for n in d.order:
		if not integral(n,0,5): return false
	var sorted=[]
	for n in d.order: sorted.append(int(n))
	sorted.sort()
	if sorted!=[0,1,2,3,4,5]: return false
	if not d.get("gaps") is Array or d.gaps.size()!=5: return false
	for n in d.gaps:
		if not integral(n,1,3): return false
	if not d.get("focus") is Array or d.focus.size()!=6: return false
	for value in d.focus:
		if not value is bool: return false
	if not d.get("needle_placed") is bool: return false
	if not (d.get("door_hold") is float or d.get("door_hold") is int) or not is_finite(float(d.door_hold)) or d.door_hold<0 or d.door_hold>2: return false
	return true

static func integral(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and int(value)==value and value>=low and value<=high

func restore(d: Dictionary) -> void:
	stage=d.stage; beat=int(d.beat); order=d.order.duplicate(); selected=int(d.selected)
	gaps=d.gaps.duplicate(); focus=d.focus.duplicate(); needle_placed=d.needle_placed; door_hold=float(d.door_hold)
	parcel_seen=int(d.get("parcel_seen",0))
	if stage in ["return","recognition","outside"]:
		beat=clampi(beat,0,(RETURN_COUNT if stage=="return" else RECOGNITION_COUNT if stage=="recognition" else OUTSIDE_COUNT)-1)
	for values in [order,gaps]:
		for i in range(values.size()): values[i]=int(values[i])

func next_line() -> void:
	if stage=="return":
		beat+=1
		if beat>=RETURN_COUNT: stage="order"; beat=0
	elif stage=="outside":
		beat+=1
		if beat>=OUTSIDE_COUNT: stage="end"; beat=0
	elif stage=="recognition":
		beat+=1
		if beat>=RECOGNITION_COUNT: stage="door"; beat=0

func select_order(slot: int) -> void:
	if stage!="order" or slot<0 or slot>=6: return
	if selected<0: selected=slot; return
	var value=order[selected]; order[selected]=order[slot]; order[slot]=value; selected=-1

func ordered() -> bool:
	return order==[0,1,2,3,4,5]

func commit_order() -> bool:
	if stage!="order" or not ordered(): return false
	stage="spacing"; return true

func adjust_gap(id: int) -> void:
	if stage=="spacing" and id>=0 and id<5: gaps[id]=posmod(gaps[id],3)+1

func spaced() -> bool:
	return gaps==GAPS

func commit_spacing() -> bool:
	if stage!="spacing" or not spaced(): return false
	stage="needle"; return true

func toggle_focus(id: int) -> void:
	if stage=="needle" and id>=0 and id<6: focus[id]=not focus[id]

func place_needle() -> bool:
	if stage!="needle" or focus.count(true)<2 or focus.count(true)>4: return false
	needle_placed=true; stage="parcel"; beat=0; return true

func inspect_parcel(id: int) -> void:
	if stage=="parcel" and id>=0 and id<3: parcel_seen|=1<<id

func accept_parcel() -> bool:
	if stage!="parcel" or parcel_seen!=7: return false
	stage="recognition"; beat=0; return true

func open_door(delta: float) -> bool:
	if stage!="door" or not needle_placed: return false
	door_hold=minf(1.5,door_hold+delta)
	if door_hold>=1.5: stage="outside"; beat=0; return true
	return false
