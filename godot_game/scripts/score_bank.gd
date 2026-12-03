extends RefCounted
## Load only the current bank and the next phrase. WAV PCM stays off the Vorbis path.
const Score=preload("res://scripts/score_arrangement.gd")
var banks: Dictionary={}
var pending: Dictionary={}
var failed: Dictionary={}
var next_id=""

func request(id: String) -> void:
	if banks.has(id) or pending.has(id) or failed.has(id): return
	if not Score.SEGMENTS.has(id): return
	var paths=[]
	for role in Score.roles(id):
		var path=Score.path(id,role)
		if not ResourceLoader.exists(path): failed[id]=true; return
		paths.append(path)
	for path in paths:
		var error=ResourceLoader.load_threaded_request(path,"AudioStreamWAV")
		if error!=OK and ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			failed[id]=true
	pending[id]=paths

func poll(id: String) -> void:
	if not pending.has(id): return
	for path in pending[id]:
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	finish(id)

func finish(id: String) -> void:
	if not pending.has(id): return
	var bank={}
	var roles=Score.roles(id)
	for i in range(pending[id].size()):
		var path: String=pending[id][i]
		var status=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			failed[id]=true; continue
		var stream=ResourceLoader.load_threaded_get(path) as AudioStreamWAV
		if stream==null: failed[id]=true; continue
		stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
		bank[roles[i]]=stream
	pending.erase(id)
	if not failed.has(id) and bank.size()==roles.size(): banks[id]=bank

func ensure(id: String) -> bool:
	request(id); finish(id)
	return banks.has(id)

func prefetch(id: String) -> void:
	next_id=id; request(id); poll(id)

func trim(active: Dictionary) -> void:
	for id in pending.keys(): poll(id)
	for id in banks.keys():
		if not active.has(id) and id!=next_id: banks.erase(id)

func release() -> void:
	# Godot retains outstanding threaded results until consumed.
	for id in pending.keys(): finish(id)
	banks.clear(); next_id=""

func resident_bytes() -> int:
	var total=0
	for bank in banks.values():
		for stream in bank.values(): total+=stream.data.size()
	return total
