extends SceneTree
const Rain=preload("res://scripts/rain_state.gd")
const Climax=preload("res://scripts/climax_state.gd")
const Overload=preload("res://scripts/overload_state.gd")
const Door=preload("res://scripts/door_state.gd")
var checks=0
var failures=0
var coverage={}
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func permutations(values: Array) -> Array:
	if values.is_empty(): return [[]]
	var result=[]
	for value in values:
		var rest=values.duplicate(); rest.erase(value)
		for tail in permutations(rest): result.append([value]+tail)
	return result
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m=Rain.new(); m.path="user://all_puzzles_rules.json"
	m.flags.lifted=true
	check(not m.manipulate_parcel(1) and m.parcel_step==0,"First parcel cannot skip its top cord")
	for step in range(3): check(m.manipulate_parcel(step),"First parcel step "+str(step))
	check(m.has("parcel"),"Parcel completion exposes its contents")
	m.knock=Rain.MELODY.duplicate()
	check(not m.try_box(),"Unheard melody cannot be bypassed with an input sequence")
	m.hear("first"); m.knock[6]=5
	check(not m.try_box(),"Upper Do is not silently accepted as the final lower Do")
	m.knock=Rain.MELODY.duplicate(); check(m.try_box(),"The displayed seven-note phrase unlocks the box")
	check(m.unlock(),"Key unlocks the cabinet")
	var solutions=0
	for order in permutations([0,1,2,3,4]):
		for mask in range(32):
			m.books=order
			for id in range(5): m.book_flips[id]=bool(mask&(1<<id))
			var ports=[m.book_ports(0),m.book_ports(1),m.book_ports(2),m.book_ports(3),m.book_ports(4)]
			var visible=ports[order[0]][0]==0 and ports[order[4]][1]==5
			for i in range(4): visible=visible and ports[order[i]][1]==ports[order[i+1]][0]
			check((m.connected_books()==5 and ports[order[4]][1]==5)==visible,"Book rule matches the visible endpoint connections")
			if visible: solutions+=1
	check(solutions==1,"Books have one visibly connected arrangement among 3840 possibilities")
	coverage.books=3840
	m.flags.second=true
	for seam in range(5): m.clean_seam(seam)
	check(not m.has("loosened"),"Five cleaned seams cannot release six pieces")
	m.clean_seam(5); check(m.has("loosened"),"All six cleaned seams release the record")
	var sync=0
	for speed in range(21):
		for offset in range(4):
			m.speed=speed*5; m.record_offset=offset
			var a=m.recording_pulses(false); var b=m.recording_pulses(true)
			var coincide=true
			for i in range(3): coincide=coincide and absf(a[i]-b[i])<.00001
			check(m.aligned()==coincide,"Side-recording acceptance matches its three actual audio times")
			if coincide: sync+=1
	check(sync==1,"There is exactly one matched take among 84 speed/offset settings")
	coverage.sync=84
	m.flags.joined=true
	for step in range(3):
		m.route_step=step
		for material in ["grass","wood","threshold"]:
			if material==Rain.ROUTE[step]: continue
			check(not m.walk(material) and m.route_step==step,"Wrong footstep retains current junction")
		check(m.walk(Rain.ROUTE[step]) and m.route_step==step+1,"Matching recorded footstep advances once")
	var c=Climax.new(); c.heard=[true,true,true,true,true]; c.named=c.heard.duplicate()
	var splice_count=0
	for a in range(5):
		for b in range(5):
			for d in range(5):
				if a==b or b==d or a==d: continue
				c.stage="collect"; c.slots=[a,b,d]
				var done=c.splice(); check(done==(c.slots==Climax.ORDER),"Photo matching never passes the wrong three recordings")
				if done: splice_count+=1
	check(splice_count==1,"Exactly one intended three-photo match among 60 assignments")
	coverage.photo_assignments=60
	var aligned=0
	for a in range(8):
		for b in range(8):
			c.stage="align"; c.shifts=[0,a,b]
			var visible=c.pulse_positions(0)==c.pulse_positions(1) and c.pulse_positions(0)==c.pulse_positions(2)
			check(c.combine()==visible,"Three-track acceptance follows all visible pulses")
			if visible: aligned+=1
	check(aligned==1,"Three tracks have one alignment among 64 relative offsets")
	coverage.three_tracks=64
	var rings=0
	for code in range(512):
		var values=[code%8,int(code/8)%8,int(code/64)%8]
		var endpoint=0; var open=true
		for i in range(3): open=open and values[i]==endpoint; endpoint=posmod(values[i]+Overload.RING_SPANS[i],8)
		open=open and endpoint==7
		check(Overload.rings_open(values)==open,"Ring acceptance follows the drawn inlet/outlet chain")
		if open: rings+=1
	check(rings==1,"Copper rings have one visible path among 512 layouts")
	coverage.rings=512
	var valid_routes=0
	for code in range(729):
		var value=code; var routes=[]
		for i in range(6): routes.append(value%3); value=int(value/3)
		var loads=[0,0]; var bad=[]
		for source in range(6):
			var visited={}; var n=source; var last=-1
			while n!=6 and not visited.has(n): visited[n]=true; last=n; n=Overload.NEXT[n][routes[n]]
			if n!=6: bad.append(source)
			else: loads[0 if last==4 else 1]+=1
		var result=Overload.analyse(routes)
		check(result.loads==loads and result.loops==bad,"Routing capacity counts all original sources and detects each actual cycle")
		check(result.ok==(bad.is_empty() and loads==[3,3]),"Routing only accepts six reachable balanced memories")
		if result.ok: valid_routes+=1
	check(valid_routes>1,"Routing accepts different visible solutions")
	coverage.routing=729
	var d=Door.new(); var order_count=0
	for order in permutations([0,1,2,3,4,5]):
		d.stage="order"; d.order=order
		var done=d.commit_order(); check(done==(order==[0,1,2,3,4,5]),"Life ordering only accepts chronological event IDs")
		if done: order_count+=1
	check(order_count==1,"One chronological ordering among 720 permutations")
	d.stage="outside"; d.order=[0,1,2,3,4,5]
	check(not d.commit_order() and d.stage=="outside","Old ordering action cannot reopen a finished stage")
	coverage.life_order=720
	var spacing=0
	for code in range(243):
		var value=code; d.gaps=[]; d.stage="spacing"
		for i in range(5): d.gaps.append(value%3+1); value=int(value/3)
		var done=d.commit_spacing(); check(done==(d.gaps==Door.GAPS),"Spacing acceptance exactly matches the five reference-mark groups")
		if done: spacing+=1
	check(spacing==1,"One spacing match among 243 possibilities")
	d.stage="outside"; d.gaps=Door.GAPS.duplicate()
	check(not d.commit_spacing() and d.stage=="outside","Old spacing action cannot rewind the story")
	coverage.spacing=243
	var choices=0
	for mask in range(64):
		d.stage="needle"; d.focus=[]
		for i in range(6): d.focus.append(bool(mask&(1<<i)))
		var count=d.focus.count(true); var done=d.place_needle()
		check(done==(count>=2 and count<=4),"Every allowed memory choice is accepted without a secret preferred subset")
		if done: choices+=1
	check(choices==50,"All fifty choices of two to four memories are legal")
	coverage.focus=64
	for seen in range(8):
		d.stage="parcel"; d.parcel_seen=seen
		check(d.accept_parcel()==(seen==7),"Parcel reveal requires all three visible evidence checks")
	d.stage="door"; d.needle_placed=true; d.door_hold=0
	check(not d.open_door(.7) and is_equal_approx(d.door_hold,.7),"Door retains partial hold")
	check(d.open_door(.8) and d.stage=="outside","Door opens at the advertised one-and-a-half seconds")
	for step in range(4):
		var o=Overload.new(); o.stage="seal"; o.seal_step=step
		check(not o.seal((step+1)%4) and o.seal_step==step,"Seal cannot skip a visible packaging step")
		check(o.seal(step) and o.seal_step==step+1,"Matching packaging step commits once")
	DirAccess.make_dir_recursive_absolute("E:/LoseToLoop/playtest/v0.9.5/all-puzzles/")
	var out=FileAccess.open("E:/LoseToLoop/playtest/v0.9.5/all-puzzles/rules.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"checks":checks,"failures":failures,"combinations":coverage},"  ")); out.close()
	print("ALL_PUZZLE_RULES_RESULT checks=",checks," failures=",failures," coverage=",coverage)
	quit(1 if failures else 0)
