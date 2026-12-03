extends SceneTree
const State=preload("res://scripts/jam/state.gd")
var checks=0
func verify(ok: bool,why: String) -> void:
	checks+=1
	assert(ok,why)
func _initialize() -> void:
	var m=State.new(); m.path="user://demo-rule-test.json"; m.phase="room"
	for round_index in range(2):
		m.round_index=round_index
		var solutions=[]
		for a in range(2):
			for b in range(2):
				for c in range(2):
					m.kept=[a,b,c]
					var good=m.complete()
					if good: solutions.append(m.kept.duplicate())
					verify(good==(m.kept==([0,1,0] if round_index==0 else [1,0,1])),"Every combination uses both features")
		verify(solutions.size()==1,"Unique solution")
	m.round_index=0; m.kept=[-1,-1,-1]; m.selected=[0,0,0]
	verify(not m.choose(-1,0) and not m.choose(3,0),"Invalid source ignored")
	verify(not m.choose(0,7),"Invalid take ignored")
	verify(not m.advance(),"Cannot advance an incomplete round")
	verify(m.keep(0) and m.kept[0]==0,"Keep is recorded")
	verify(m.undo() and m.kept[0]==-1,"Undo")
	verify(m.redo() and m.kept[0]==0,"Redo")
	m.undo(); m.choose(1,1); verify(m.redo_stack.is_empty(),"New choice discards old redo")
	m.kept=[0,1,0]; verify(m.advance() and m.round_index==1,"Advance first round")
	verify(m.undo() and m.round_index==0 and m.complete(),"Undo stage transition")
	verify(m.redo() and m.round_index==1 and not m.complete(),"Redo stage transition")
	m.kept=[1,0,1]; m.selected=[1,0,1]; m.save()
	var restored=State.new(); restored.path=m.path
	verify(restored.load_save() and restored.complete(),"Save restores the same rule state")
	verify(m.advance() and m.phase=="ending","Ending is reachable")
	for i in range(5): verify(m.advance(),"Ending beat advances exactly once")
	verify(m.phase=="finished" and m.finished,"Ending finishes")
	verify(not m.advance(),"Finished state cannot be completed twice")
	m.restore({"phase":"unknown","selected":{},"kept":[99,null,"bad"]})
	verify(m.phase=="intro" and m.selected==[0,0,0] and m.kept==[1,-1,-1],"Malformed collections are sanitized")
	print("CLOSING_RULES_OK: ",checks," checks")
	quit()
