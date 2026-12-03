extends RefCounted
# Authored responses and legal actions belong to the game. A decision provider
# selects an intention; it never writes dialogue, inventory or chapter flags.
const INTENTIONS={"hold":"Keep holding the door and give the visitor space","guard":"Hold the doorway and avoid sudden approach","invite":"Make room and invite the visitor to step inside","yield":"Let the visitor take the weight of the door"}

func context(model: RefCounted,action: String) -> Dictionary:
	return {"scene":"A recollection at a rainy record shop doorway","player_action":action,"trust":model.npc_trust,"pressure":model.npc_pressure,"last_response":model.npc_last,"history":model.npc_history.duplicate(),"observed_hand":model.has("memory_hand"),"role":"A patient shopkeeper holding a heavy door for a child. Convey the relationship through movement, not exposition."}

func legal_choices(state: Dictionary) -> Dictionary:
	var choices={"hold":INTENTIONS.hold,"guard":INTENTIONS.guard}
	if state.trust>=3 and state.pressure<3: choices["invite"]=INTENTIONS.invite
	if state.player_action=="support" and state.observed_hand: choices["yield"]=INTENTIONS.yield
	return choices

func fallback(state: Dictionary) -> Dictionary:
	var choices=legal_choices(state)
	var weights={"hold":.45,"guard":.12}
	if state.pressure>=3: weights.guard=1.1; weights.hold=.15
	if choices.has("invite"): weights["invite"]=.95
	if choices.has("yield"): weights["yield"]=1.4
	var sum_weight=0.0
	for id in weights: sum_weight+=weights[id]
	var probabilities={}; var selected="hold"; var highest=-1.0
	for id in weights:
		probabilities[id]=weights[id]/sum_weight
		if weights[id]>highest: selected=id; highest=weights[id]
	return {"choice":selected,"confidence":1.0,"probabilities":probabilities,"provider":"offline"}

func request_body(state: Dictionary) -> Dictionary:
	return {"model":"jev-latest","state":JSON.stringify(state),"questions":{"door_response":{"type":"choice","instructions":"Choose the next believable physical response. Avoid inviting a pressured approach. Only yield when the visitor offers to carry the door. All choices are reversible.","criteria":legal_choices(state)}}}

func validate_answer(data: Variant,state: Dictionary) -> Dictionary:
	if not data is Dictionary: return fallback(state)
	var answer=data.get("answers",{}).get("door_response",{}) if data.get("answers",{}) is Dictionary else {}
	if not answer is Dictionary or answer.get("type")!="choice": return fallback(state)
	var choices=legal_choices(state); var choice=answer.get("choice","")
	var confidence=answer.get("confidence",0)
	if not (confidence is int or confidence is float) or not is_finite(float(confidence)) or confidence<.65 or confidence>1: return fallback(state)
	var probabilities=answer.get("probabilities")
	if not choices.has(choice) or not probabilities is Dictionary or probabilities.size()!=choices.size(): return fallback(state)
	var total=0.0
	for id in probabilities:
		var p=probabilities[id]
		if not choices.has(id) or not (p is int or p is float) or not is_finite(float(p)) or p<0 or p>1: return fallback(state)
		total+=float(p)
	if absf(total-1.0)>.02: return fallback(state)
	return {"choice":choice,"confidence":confidence,"probabilities":probabilities.duplicate(),"provider":"jev"}

func prepare(model: RefCounted,action: String) -> Dictionary:
	if action not in ["wait","back","support","step"]: return {}
	model.npc_turns=mini(9999,model.npc_turns+1)
	model.npc_history.append(action)
	if model.npc_history.size()>20: model.npc_history.pop_front()
	match action:
		"wait": model.npc_trust=mini(8,model.npc_trust+1); model.npc_pressure=maxi(0,model.npc_pressure-1)
		"back": model.npc_pressure=0; model.npc_trust=mini(8,model.npc_trust+1)
		"support":
			if model.has("memory_hand"): model.npc_trust=mini(8,model.npc_trust+3); model.npc_pressure=0
		"step":
			if model.npc_last in ["invite","yield"] and model.npc_trust>=3 and model.has("memory_hand"):
				model.mark("memory_exchange","我接住了门，或等到对方让出位置，走进店里时风铃只响了半声")
			else: model.npc_pressure=mini(8,model.npc_pressure+2); model.npc_trust=maxi(0,model.npc_trust-1)
	return context(model,action)

func apply(model: RefCounted,decision: Dictionary,action: String) -> String:
	model.npc_last=decision.choice; model.save()
	if model.has("memory_exchange"): return "对方始终护着门边，你顺利跨过了门槛进入店内"
	if action=="step" and model.npc_pressure>=2: return "你动作太急促，对方下意识收紧了门缝防备"
	return {"hold":"对方扶着门静静观察，未做出更多让步","guard":"对方握紧门边，保持防备距离","invite":"对方主动侧身，为你让出了进门的空位","yield":"对方稍微松手，你可以顺势接住门走进去"}[model.npc_last]

func choose(owner: Node,state: Dictionary) -> Dictionary:
	# Optional developer-only service. No API keys or online dependency in builds.
	var endpoint=OS.get_environment("LTL_DECISION_URL")
	if endpoint.is_empty(): return fallback(state)
	var request=HTTPRequest.new(); request.timeout=1.8; request.body_size_limit=32768
	owner.add_child(request)
	var headers=PackedStringArray(["Content-Type: application/json"])
	var token=OS.get_environment("LTL_DECISION_TOKEN")
	if not token.is_empty(): headers.append("Authorization: Bearer "+token)
	var status=request.request(endpoint,headers,HTTPClient.METHOD_POST,JSON.stringify(request_body(state)))
	if status!=OK: request.queue_free(); return fallback(state)
	var response=await request.request_completed
	request.queue_free()
	if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200: return fallback(state)
	var parser=JSON.new()
	if parser.parse(response[3].get_string_from_utf8())!=OK: return fallback(state)
	return validate_answer(parser.data,state)
