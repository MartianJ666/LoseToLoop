extends SceneTree
const State=preload("res://scripts/rain_state.gd")
const Geometry=preload("res://scripts/rain_geometry.gd")
const Briefs=preload("res://scripts/ui/puzzle_briefs.gd")
var checks=0
var failures=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m=State.new(); m.path="user://repair_geometry_qa.json"
	m.flags={"second":true,"loosened":true}
	check(not m.place_piece(0,0) and m.pieces.count(-1)==6,"Rotated piece is rejected instead of being visually forced to fit")
	check(m.exchange_piece(0,0)==-2 and m.pieces.count(-1)==6,"Rejected exchange leaves the board unchanged")
	check(m.place_piece(0,2),"The actual rotated wedge fits its matching sector")
	var before=m.pieces.duplicate()
	check(m.exchange_piece(0,1)==-2 and m.pieces==before,"A bad drag cannot remove a placed piece")
	m.remove_piece(2)
	# The tray geometry and the placed geometry must preserve every engraved point.
	for id in range(6):
		for turn in range(6):
			var slot=Geometry.piece_slot(id,turn)
			for g in range(4):
				for sample in range(9):
					var source_angle=Geometry.seam_angle(id)+TAU/6*sample/8.0
					var moved_angle=Geometry.seam_angle(slot)+TAU/6*sample/8.0
					var tray=Geometry.groove_radius(165,g,source_angle)
					var board=Geometry.piece_radius(165,g,moved_angle,turn)
					check(absf(tray-board)<.001,"Rigid piece retains its grooves after placement")
	# Every orientation combination is tried. Any visibly closed ring is legal,
	# with no hard-coded permutation or answer-specific material layout.
	var legal=0; var closed=0; var broken=0
	for code in range(46656):
		m.pieces=[-1,-1,-1,-1,-1,-1]; var value=code; var overlaps=false
		for id in range(6):
			var turn=value%6; value=int(value/6); m.rotations[id]=turn
			var slot=Geometry.piece_slot(id,turn)
			if m.pieces[slot]>=0: overlaps=true
			m.pieces[slot]=id
		if overlaps: continue
		legal+=1
		var visible=true
		for seam in range(6):
			var a=int(m.pieces[posmod(seam-1,6)]); var b=int(m.pieces[seam])
			var angle=Geometry.seam_angle(seam)
			for g in range(4):
				if absf(Geometry.piece_radius(165,g,angle,m.rotations[a])-Geometry.piece_radius(165,g,angle,m.rotations[b]))>.25: visible=false
		check(m.groove_connected()==visible,"Acceptance agrees with all visible groove endpoints")
		if visible: closed+=1; check(m.first_record_gap()==-1,"Closed ring has no false failure seam")
		else: broken+=1; check(m.first_record_gap()>=0,"Broken ring identifies a real seam")
	check(closed>=6 and broken>0,"All six rigid whole-record rotations work, but incorrect connections do not")
	m.pieces=[2,1,0,3,4,5]; m.rotations=[2,0,4,0,0,0]
	check(not m.verify_record() and not m.has("repaired"),"Former forced-fit alternative cannot pass with visibly mismatched grooves")
	m.flags.repaired=true; m.save()
	var data=JSON.parse_string(FileAccess.get_file_as_string(m.path)); data.erase("record_layout_version")
	data.rotations=[1,0,2,0,0,0]
	var f=FileAccess.open(m.path,FileAccess.WRITE); f.store_string(JSON.stringify(data)); f.close()
	var old_bytes=FileAccess.get_file_as_string(m.path)
	var restored=State.new(); restored.path=m.path
	check(restored.load_save() and restored.has("repaired") and restored.groove_connected(),"Completed legacy save keeps progress with coherent visible geometry")
	check(FileAccess.get_file_as_string(m.path)==old_bytes,"Reading legacy save does not overwrite its original bytes")
	data.flags.erase("repaired")
	data.pieces=[0,-1,-1,-1,-1,-1]; data.rotations=[1,0,0,0,0,0]
	f=FileAccess.open(m.path,FileAccess.WRITE); f.store_string(JSON.stringify(data)); f.close()
	check(restored.load_save() and restored.pieces[0]==-1 and restored.rotations[0]==2,"Incompatible unfinished legacy piece returns to tray while retaining its physical rotation")
	data.record_layout_version=2; data.pieces=[0,-1,-1,-1,-1,-1]; data.rotations=[0,1,0,0,0,0]
	f=FileAccess.open(m.path,FileAccess.WRITE); f.store_string(JSON.stringify(data)); f.close()
	check(restored.load_save() and restored.pieces[0]==0 and restored.rotations[1]==2,"Earlier rigid-layout save keeps its 120-degree orientation after migration to 60-degree steps")
	m.flags.erase("repaired"); m.pieces=[-1,-1,-1,-1,-1,-1]; m.rotations=[0,0,0,0,0,0]
	var reachable={}
	for i in range(6): reachable[Geometry.piece_slot(0,m.rotations[0])]=true; m.rotate_piece(0)
	check(reachable.size()==6 and m.rotations[0]==0,"Every piece can reach all six sectors, with one full turn returning to its original angle")
	for key in [["climax","collect"],["climax","align"],["climax","choose"],["overload","rings"],["overload","routing"],["overload","etch"],["door","order"],["door","spacing"],["door","needle"],["door","door"]]:
		check(Briefs.lines(key[0],key[1]).size()==3,"Later puzzle has goal, operation and comparison guidance: "+str(key))
	DirAccess.remove_absolute(m.path); DirAccess.remove_absolute(m.path+".bak")
	print("REPAIR_GEOMETRY_RESULT checks=",checks," failures=",failures," rigid_layouts=",legal," closed=",closed," broken=",broken)
	quit(1 if failures else 0)
