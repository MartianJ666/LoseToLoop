extends RefCounted
# A transaction stores gameplay and its dependent flags together. Reading history is separate.
const MODEL_FIELDS=["flags","notes","knock","books","pieces","rotations","route_step","speed","parcel_step","book_flips","record_offset","npc_trust","npc_pressure","npc_turns","npc_last","npc_history","clean_seams"]
const LOCAL_FIELDS=["face","last_note","selected_book","selected_piece","cleaning","clean_trace","photo_back","photo_detail","tag_back","selected_record","route_preview"]
var past: Array=[]
var future: Array=[]
var current: Dictionary={}
var restoring=false
var readings: Array=[]

func snapshot(c: RefCounted) -> Dictionary:
	var m={}; var local={}
	for key in MODEL_FIELDS: m[key]=c.model.get(key)
	m.climax=c.model.climax.data(); m.overload=c.model.overload.data(); m.door=c.model.door.data()
	for key in LOCAL_FIELDS: local[key]=c.get(key)
	if c.view=="overload" and is_instance_valid(c.overload_screen):
		local.overload_route_history=c.overload_screen.route_history.duplicate(true)
	return {"model":m.duplicate(true),"local":local.duplicate(true),"view":c.return_view if c.view=="notes" else c.view,"tutorials":c.model.tutorials.duplicate(true)}

func reset(c: RefCounted) -> void:
	past.clear(); future.clear(); readings.clear(); current=snapshot(c)

func boundary(c: RefCounted) -> void:
	past.clear(); future.clear(); current=snapshot(c)

func capture(c: RefCounted) -> void:
	if restoring or c.view in ["intro","notes"] or c.busy: return
	var next=snapshot(c)
	if current.is_empty(): current=next; return
	if current.model==next.model and current.local==next.local:
		current.view=next.view; current.tutorials=next.tutorials
		return
	past.append(current); current=next; future.clear()
	if past.size()>160: past.pop_front()

func move(c: RefCounted, redo: bool) -> bool:
	if c.busy or c.host.carry.busy: return false
	capture(c)
	var source=future if redo else past
	if source.is_empty(): return false
	var target: Dictionary=source.pop_back()
	(past if redo else future).append(current)
	restoring=true
	c.stop()
	for key in MODEL_FIELDS: c.model.set(key,target.model[key].duplicate(true) if target.model[key] is Array or target.model[key] is Dictionary else target.model[key])
	c.model.climax.restore(target.model.climax); c.model.overload.restore(target.model.overload); c.model.door.restore(target.model.door)
	# Undo changes the puzzle, not the player's already learned controls.
	# Restoring an old tutorial cursor reopens completed blocking lessons.
	for key in target.tutorials:
		c.model.tutorials[key]=maxi(int(c.model.tutorials.get(key,0)),int(target.tutorials[key]))
	for key in LOCAL_FIELDS: c.set(key,target.local[key].duplicate(true) if target.local[key] is Array or target.local[key] is Dictionary else target.local[key])
	c.dragging=false; c.held_piece=-1; c.parcel_pull=0
	c.history.clear(); c.navigating_back=true
	c.show(target.view)
	if target.local.has("overload_route_history") and is_instance_valid(c.overload_screen):
		c.overload_screen.route_history=target.local.overload_route_history.duplicate(true)
	c.navigating_back=false
	c.model.save()
	current=snapshot(c); restoring=false
	return true

func read_text(source: String, value: String) -> void:
	if restoring or value.strip_edges().is_empty(): return
	# Rebuilding a screen must never create another copy of the same hint.
	for entry in readings:
		if entry.text==value and entry.view==source: return
	readings.append({"view":source,"text":value})
	if readings.size()>500: readings.pop_front()
