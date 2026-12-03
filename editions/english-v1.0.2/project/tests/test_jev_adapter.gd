extends SceneTree
const Director=preload("res://scripts/npc_director.gd")
const State=preload("res://scripts/rain_state.gd")
var failed=false
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var director=Director.new(); var state=director.context(State.new(),"wait")
	var endpoint=OS.get_environment("LTL_TEST_DECISION_BASE")
	for route in ["ok","invalid","malformed","status","timeout"]:
		OS.set_environment("LTL_DECISION_URL",endpoint+"/"+route)
		var result=await director.choose(root,state)
		if result.provider!=("jev" if route=="ok" else "offline") or result.choice!="hold":
			push_error("Decision adapter failed: "+route+" "+str(result)); failed=true
	OS.set_environment("LTL_DECISION_URL","")
	if not failed: print("JEV_ADAPTER_OK: protocol, malformed data, invalid action, server failure, timeout")
	quit(1 if failed else 0)
